package com.zad.ex2voice.cam

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.SurfaceTexture
import android.graphics.drawable.GradientDrawable
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.Looper
import android.util.Log
import android.view.Gravity
import android.view.Surface
import android.view.TextureView
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.TextView
import com.zad.ex2voice.car.CarBridge
import com.zad.ex2voice.car.CarProps

/**
 * Runs in the background (started at boot and by the app) so it works whatever is on screen:
 * when the right turn signal is on, show the right-side camera.
 *
 * Methods (chosen in the app's camera setup screen, saved in prefs "ex2cam"):
 *  - "camera": our own floating window with a Camera2 preview of the chosen camera id
 *  - "car":    ask the car for its own right blind-area view (RIGHT_BLIND_AREA_KEY = 1 / 0)
 *  - "app":    open the car's 360-camera app (package chosen in setup)
 *  - "off"
 */
class BlindSpotService : Service() {

    private val main = Handler(Looper.getMainLooper())
    private val io = HandlerThread("blindspot").apply { start() }
    private val ioH = Handler(io.looper)
    private lateinit var bridge: CarBridge
    private val prefs by lazy { getSharedPreferences(PREFS, MODE_PRIVATE) }

    @Volatile var turnSignal: Any? = null; private set
    @Volatile var rightBlind: Any? = null; private set
    @Volatile var avmKey: Any? = null; private set
    @Volatile var gear: Any? = null; private set
    @Volatile var status = "starting"; private set

    /** Side currently shown: 0 none, TURN_RIGHT or TURN_LEFT. */
    private var showing = 0
    private var lastSide = 0
    private var lastSideAt = 0L

    // ------------------------------------------------------------------ lifecycle

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        goForeground()
        bridge = CarBridge(applicationContext)
        bridge.connect { ok, msg ->
            status = if (ok) "car connected" else "car: $msg"
            if (ok) ioH.post(poll)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int = START_STICKY

    override fun onDestroy() {
        instance = null
        ioH.removeCallbacksAndMessages(null)
        main.post { hideOverlay() }
        try { bridge.disconnect() } catch (_: Throwable) {}
        io.quitSafely()
        super.onDestroy()
    }

    private fun goForeground() {
        try {
            val nm = getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(NotificationChannel("blindspot", "Blind-spot camera", NotificationManager.IMPORTANCE_MIN))
            val n = Notification.Builder(this, "blindspot")
                .setSmallIcon(android.R.drawable.ic_menu_camera)
                .setContentTitle("EX2 blind-spot camera")
                .build()
            startForeground(77, n)
        } catch (t: Throwable) { Log.w(TAG, "foreground: $t") }
    }

    // ------------------------------------------------------------------ turn signal

    private fun readArea(id: Int, area: Int): Int? = try {
        bridge.get(id, area).let { if (it.ok) (it.value as? Number)?.toInt() ?: (it.value as? Boolean)?.let { b -> if (b) 1 else 0 } else null }
    } catch (_: Throwable) { null }

    /** Live raw values shown in the setup screen so we can learn this car's encoding. */
    @Volatile var signals = ""; private set
    @Volatile var radar = ""; private set
    @Volatile var frontDistance: Int? = null; private set

    /** Which side the driver is signalling, from this car's own BODY_* / BCM signals. */
    private fun readSide(): Int {
        val l = readArea(CarProps.BODY_TURN_LEFT_STATE, 0)
        val r = readArea(CarProps.BODY_TURN_RIGHT_STATE, 0)
        val lSw = readArea(CarProps.BODY_TURN_LEFT_SWITCH, 0)
        val rSw = readArea(CarProps.BODY_TURN_RIGHT_SWITCH, 0)
        val lever = readArea(CarProps.BCM_TURN_LEVER_STATUS, 0)
        val hazard = readArea(CarProps.BCM_HAZARD_STS, 0)
        val std = (turnSignal as? Number)?.toInt()
        signals = "L state=$l sw=$lSw · R state=$r sw=$rSw · lever=$lever · hazard=$hazard · std=$std"
        // Verified on the car: BODY_TURN_*_SIGNAL_STATE is 1 = lamp off, 2 = lamp on (it blinks 1↔2);
        // the 2 s hold in the poll loop keeps the view up between blinks.
        val left = l == SIGNAL_ON
        val right = r == SIGNAL_ON
        // Hazard lights blink both sides: not a lane change.
        if (left && right) { hazardUntil = System.currentTimeMillis() + 1500; return 0 }
        if (System.currentTimeMillis() < hazardUntil) return 0
        return when { right -> CarProps.TURN_RIGHT; left -> CarProps.TURN_LEFT; else -> 0 }
    }

    private var hazardUntil = 0L
    private val SIGNAL_ON = 2

    private var radarTick = 0
    private fun readRadar() {
        if (radarTick++ % 2 != 0) return   // every 300 ms is plenty
        val near5 = readArea(CarProps.PDC_NEAREST_DISTANCE, 0x5)
        val near6 = readArea(CarProps.PDC_NEAREST_DISTANCE, 0x6)
        val per = CarProps.RADAR_AREAS.map { a -> readArea(CarProps.RADAR_OBSTACLE_DISTANCE, a) }
        val active = readArea(CarProps.RADAR_FRONT_ACTIVE, 0)
        val avmFrom = readArea(CarProps.AVM_DISPLAY_SWITCH_FROM, 0)
        val avmMode = readArea(CarProps.AVM_SHOW_MODE, 0)
        radar = "nearest 5=$near5 6=$near6 · sensors=${per.joinToString(",") { it?.toString() ?: "-" }} · frontActive=$active · avmFrom=$avmFrom avmMode=$avmMode"
        frontDistance = if (radarFrontArea == 5) near5 else near6
    }

    private fun read(id: Int): Any? = try {
        bridge.get(id, CarProps.AREA_GLOBAL).let { if (it.ok) it.value else null }
    } catch (_: Throwable) { null }

    private val poll = object : Runnable {
        override fun run() {
            turnSignal = read(CarProps.TURN_SIGNAL_STATE)
            rightBlind = read(CarProps.RIGHT_BLIND_AREA_KEY)
            avmKey = read(CarProps.MCU_KEY_CODE_AVM)
            gear = read(CarProps.GEAR_SELECTION)
            speedKmh = ((read(CarProps.PERF_VEHICLE_SPEED) as? Number)?.toFloat() ?: 0f) * 3.6f
            checkTraffic((gear as? Number)?.toInt() == CarProps.GEAR_DRIVE)
            val sig = readSide()
            readRadar()
            checkRadar()
            val reverse = (gear as? Number)?.toInt() == CarProps.GEAR_REVERSE
            val now = System.currentTimeMillis()
            if ((sig == CarProps.TURN_RIGHT || sig == CarProps.TURN_LEFT) && !reverse) { lastSide = sig; lastSideAt = now }
            // The indicator blinks: keep the view up until it has been off for 2 s.
            val want = if (!reverse && now - lastSideAt < 2000) lastSide else 0
            if (want != showing) {
                val old = showing
                showing = want
                main.post {
                    if (old != 0) hide(methodFor(old), old)
                    if (want != 0) show(methodFor(want), want)
                }
            }
            ioH.postDelayed(this, 150)
        }
    }

    /** Method for the right signal ("method") and the left signal ("methodL"). */
    var method: String
        get() = prefs.getString("method", "off") ?: "off"
        set(v) { prefs.edit().putString("method", v).apply() }
    var methodLeft: String
        get() = prefs.getString("methodL", "off") ?: "off"
        set(v) { prefs.edit().putString("methodL", v).apply() }
    var cameraId: String
        get() = prefs.getString("cameraId", "") ?: ""
        set(v) { prefs.edit().putString("cameraId", v).apply() }
    var cameraIdLeft: String
        get() = prefs.getString("cameraIdL", "") ?: ""
        set(v) { prefs.edit().putString("cameraIdL", v).apply() }

    private fun methodFor(side: Int) = if (side == CarProps.TURN_LEFT) methodLeft else method

    // ------------------------------------------------------------------ traffic jam → 360 cameras

    @Volatile var speedKmh = 0f; private set
    @Volatile var trafficStatus = ""; private set
    /** "off", "app" (360 app), "avmkey" (press the car's 360 button), "camera" (our window, cameraIdJam). */
    var jamMethod: String
        get() = prefs.getString("jamMethod", "off") ?: "off"
        set(v) { prefs.edit().putString("jamMethod", v).apply() }
    var cameraIdJam: String
        get() = prefs.getString("cameraIdJam", "") ?: ""
        set(v) { prefs.edit().putString("cameraIdJam", v).apply() }

    private val samples = ArrayDeque<Pair<Long, Float>>()   // (time, km/h) over the last 90 s
    private var inJam = false
    private var jamShownAt = 0L
    private var fastSince = 0L

    /**
     * Stop-and-go detection: in Drive, over the last 90 s the car never went above 20 km/h,
     * averaged under 10 km/h, came to a stop at least twice and still moved in between.
     * Ends after 15 s above 30 km/h.
     */
    private fun checkTraffic(inDrive: Boolean) {
        val now = System.currentTimeMillis()
        samples.addLast(now to speedKmh)
        while (samples.isNotEmpty() && now - samples.first().first > 90_000) samples.removeFirst()
        if (!inDrive) { samples.clear(); if (inJam) endJam(); trafficStatus = "not in D"; return }
        val span = now - (samples.firstOrNull()?.first ?: now)
        val max = samples.maxOfOrNull { it.second } ?: 0f
        val avg = samples.map { it.second }.average().toFloat()
        var stops = 0; var wasStopped = false
        for ((_, v) in samples) { val st = v < 1f; if (st && !wasStopped) stops++; wasStopped = st }
        trafficStatus = String.format(java.util.Locale.US, "%.0f km/h · 90s max %.0f avg %.0f stops %d%s",
            speedKmh, max, avg, stops, if (inJam) " · JAM" else "")
        if (!inJam) {
            val jam = span > 80_000 && max < 20f && avg in 1f..10f && stops >= 2
            if (jam && now - jamShownAt > 5 * 60_000L && jamMethod != "off") {
                inJam = true; jamShownAt = now
                main.post { showJam() }
            }
        } else {
            if (speedKmh > 30f) { if (fastSince == 0L) fastSince = now } else fastSince = 0L
            if (fastSince != 0L && now - fastSince > 15_000) endJam()
        }
    }

    // ------------------------------------------------------------------ radar: something close in front

    var radarMethod: String
        get() = prefs.getString("radarMethod", "off") ?: "off"
        set(v) { prefs.edit().putString("radarMethod", v).apply() }
    /** Raw distance value below which we open the cameras (units learnt from the live value). */
    var radarThreshold: Int
        get() = prefs.getInt("radarThreshold", 60)
        set(v) { prefs.edit().putInt("radarThreshold", v.coerceIn(1, 1000)).apply() }
    var radarFrontArea: Int
        get() = prefs.getInt("radarFrontArea", 5)
        set(v) { prefs.edit().putInt("radarFrontArea", v).apply() }

    private var radarShownAt = 0L
    private var radarOpen = false

    private fun checkRadar() {
        if (radarMethod == "off") return
        val d = frontDistance
        val inDrive = (gear as? Number)?.toInt() == CarProps.GEAR_DRIVE
        val now = System.currentTimeMillis()
        // 0 usually means "nothing detected"; only react to a real reading under the threshold, at low speed.
        val close = inDrive && speedKmh < 15f && d != null && d in 1 until radarThreshold
        if (close && !radarOpen && now - radarShownAt > 60_000L) {
            radarOpen = true; radarShownAt = now
            main.post { showFor(radarMethod) }
        } else if (radarOpen && (d == null || d == 0 || d > radarThreshold * 2 || speedKmh > 20f)) {
            radarOpen = false
            if (radarMethod == "camera" && showing == 0 && !inJam) main.post { hideOverlay() }
        }
    }

    private fun showFor(m: String) {
        when (m) {
            "app" -> launch(appPackage)
            "avmkey" -> ioH.post { pressAvmKey() }
            "camera" -> showOverlay(cameraIdJam, "360", false)
        }
    }

    private fun endJam() {
        inJam = false; fastSince = 0L
        if (jamMethod == "camera" && showing == 0) main.post { hideOverlay() }
    }

    fun showJam() {
        when (jamMethod) {
            "app" -> launch(appPackage)
            "avmkey" -> ioH.post { pressAvmKey() }
            "camera" -> showOverlay(cameraIdJam, "360", false)
        }
    }

    /** Simulates a press of the car's 360 button (only if chosen in the setup screen). */
    fun pressAvmKey(): String = try {
        val r = bridge.set(CarProps.MCU_KEY_CODE_AVM, CarProps.AREA_GLOBAL, 1)
        Thread.sleep(300)
        bridge.set(CarProps.MCU_KEY_CODE_AVM, CarProps.AREA_GLOBAL, 0)
        if (r.ok) "360 key sent" else "error: ${r.error}"
    } catch (t: Throwable) { "error: ${CarBridge.describe(t)}" }
    var appPackage: String
        get() = prefs.getString("app", "") ?: ""
        set(v) { prefs.edit().putString("app", v).apply() }

    private fun show(method: String, side: Int) {
        val left = side == CarProps.TURN_LEFT
        when (method) {
            "camera" -> showOverlay(if (left) cameraIdLeft else cameraId, if (left) "◀ L" else "R ▶", left)
            "car" -> if (!left) ioH.post { writeBlind(1) }   // the car only exposes a right-side view
            "app" -> launch(appPackage)
        }
    }

    private fun hide(method: String, side: Int) {
        when (method) {
            "camera" -> hideOverlay()
            "car" -> if (side != CarProps.TURN_LEFT) ioH.post { writeBlind(0) }
            "app" -> {}   // the car's camera app closes itself / driver closes it
        }
    }

    fun writeBlind(v: Int): String = try {
        val r = bridge.set(CarProps.RIGHT_BLIND_AREA_KEY, CarProps.AREA_GLOBAL, v)
        if (r.ok) "sent $v" else "error: ${r.error}"
    } catch (t: Throwable) { "error: ${CarBridge.describe(t)}" }

    fun launch(pkg: String): Boolean = try {
        val i = packageManager.getLaunchIntentForPackage(pkg)?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (i != null) { startActivity(i); true } else false
    } catch (_: Throwable) { false }

    // ------------------------------------------------------------------ overlay camera

    private var overlay: View? = null
    private var device: CameraDevice? = null
    private var session: CameraCaptureSession? = null
    private val camThread by lazy { HandlerThread("cam").apply { start() } }
    private val camH by lazy { Handler(camThread.looper) }

    /** Floating camera window on the right half of the screen, over any app. */
    @SuppressLint("MissingPermission")
    fun showOverlay(id: String, label: String, leftSide: Boolean = false) {
        if (id.isEmpty()) return
        hideOverlay()
        val wm = getSystemService(WINDOW_SERVICE) as WindowManager
        val box = FrameLayout(this).apply {
            background = GradientDrawable().apply { setColor(Color.BLACK); cornerRadius = 24f; setStroke(4, 0xFFFFB020.toInt()) }
            setPadding(6, 6, 6, 6)
            setOnClickListener { hideOverlay() }   // tap to close
        }
        val tv = TextureView(this)
        box.addView(tv, FrameLayout.LayoutParams(-1, -1))
        box.addView(TextView(this).apply {
            text = label; setTextColor(0xFFFFB020.toInt()); textSize = 22f; setPadding(18, 10, 18, 10)
        }, FrameLayout.LayoutParams(-2, -2, Gravity.TOP or Gravity.START))
        val dm = resources.displayMetrics
        val lp = WindowManager.LayoutParams(
            (dm.widthPixels * 0.42f).toInt(), (dm.heightPixels * 0.62f).toInt(),
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        ).apply { gravity = (if (leftSide) Gravity.START else Gravity.END) or Gravity.CENTER_VERTICAL; x = 24 }
        try { wm.addView(box, lp); overlay = box } catch (t: Throwable) {
            status = "overlay: ${t.javaClass.simpleName} ${t.message}"; return
        }
        tv.surfaceTextureListener = object : TextureView.SurfaceTextureListener {
            override fun onSurfaceTextureAvailable(st: SurfaceTexture, w: Int, h: Int) = openCamera(id, st, w, h)
            override fun onSurfaceTextureSizeChanged(st: SurfaceTexture, w: Int, h: Int) {}
            override fun onSurfaceTextureDestroyed(st: SurfaceTexture): Boolean = true
            override fun onSurfaceTextureUpdated(st: SurfaceTexture) {}
        }
    }

    @SuppressLint("MissingPermission")
    private fun openCamera(id: String, st: SurfaceTexture, w: Int, h: Int) {
        val cm = getSystemService(CAMERA_SERVICE) as CameraManager
        try {
            val map = cm.getCameraCharacteristics(id).get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
            val size = map?.getOutputSizes(SurfaceTexture::class.java)?.maxByOrNull { it.width * it.height }
            if (size != null) st.setDefaultBufferSize(size.width, size.height) else st.setDefaultBufferSize(w, h)
            cm.openCamera(id, object : CameraDevice.StateCallback() {
                override fun onOpened(d: CameraDevice) {
                    device = d
                    val surface = Surface(st)
                    try {
                        d.createCaptureSession(listOf(surface), object : CameraCaptureSession.StateCallback() {
                            override fun onConfigured(s: CameraCaptureSession) {
                                session = s
                                try {
                                    val req = d.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW).apply { addTarget(surface) }
                                    s.setRepeatingRequest(req.build(), null, camH)
                                    status = "camera $id streaming"
                                } catch (t: Throwable) { status = "camera $id: ${t.message}" }
                            }
                            override fun onConfigureFailed(s: CameraCaptureSession) { status = "camera $id: session failed" }
                        }, camH)
                    } catch (t: Throwable) { status = "camera $id: ${t.message}" }
                }
                override fun onDisconnected(d: CameraDevice) { d.close(); device = null }
                override fun onError(d: CameraDevice, error: Int) { status = "camera $id error $error"; d.close(); device = null }
            }, camH)
        } catch (t: Throwable) { status = "camera $id: ${t.javaClass.simpleName} ${t.message}" }
    }

    fun hideOverlay() {
        try { session?.close() } catch (_: Throwable) {}
        try { device?.close() } catch (_: Throwable) {}
        session = null; device = null
        overlay?.let { v -> try { (getSystemService(WINDOW_SERVICE) as WindowManager).removeView(v) } catch (_: Throwable) {} }
        overlay = null
    }

    // ------------------------------------------------------------------ discovery (for the setup screen)

    fun cameras(): List<Pair<String, String>> = try {
        val cm = getSystemService(CAMERA_SERVICE) as CameraManager
        cm.cameraIdList.map { id ->
            val c = cm.getCameraCharacteristics(id)
            val facing = when (c.get(CameraCharacteristics.LENS_FACING)) {
                CameraCharacteristics.LENS_FACING_FRONT -> "front"
                CameraCharacteristics.LENS_FACING_BACK -> "back"
                else -> "external"
            }
            val size = c.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
                ?.getOutputSizes(SurfaceTexture::class.java)?.maxByOrNull { it.width * it.height }
            id to "$facing ${size ?: ""}"
        }
    } catch (t: Throwable) { listOf("-" to "camera list error: ${t.javaClass.simpleName} ${t.message}") }

    fun cameraApps(): List<Pair<String, String>> = try {
        val words = listOf("avm", "360", "camera", "pano", "blind", "dvr", "evs", "rvc", "surround", "parking", "apa")
        packageManager.getInstalledPackages(PackageManager.GET_ACTIVITIES).mapNotNull { p ->
            val name = p.packageName.lowercase()
            val acts = p.activities?.map { it.name } ?: emptyList()
            if (words.any { w -> w in name } || acts.any { a -> words.any { w -> w in a.lowercase() } })
                p.packageName to (packageManager.getLaunchIntentForPackage(p.packageName)?.let { "launchable" } ?: "no launcher")
            else null
        }
    } catch (_: Throwable) { emptyList() }

    companion object {
        private const val TAG = "EX2Blind"
        const val PREFS = "ex2cam"
        @Volatile var instance: BlindSpotService? = null

        fun start(ctx: Context) {
            try { ctx.startForegroundService(Intent(ctx, BlindSpotService::class.java)) }
            catch (t: Throwable) { try { ctx.startService(Intent(ctx, BlindSpotService::class.java)) } catch (_: Throwable) {} }
        }
    }
}

/** Starts the blind-spot service when the head unit boots. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val p = context.getSharedPreferences(BlindSpotService.PREFS, Context.MODE_PRIVATE)
        if (listOf("method", "methodL", "jamMethod", "radarMethod").any { p.getString(it, "off") != "off" }) BlindSpotService.start(context)
    }
}
