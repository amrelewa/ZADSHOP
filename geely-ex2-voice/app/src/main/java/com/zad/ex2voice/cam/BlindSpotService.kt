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

    private fun read(id: Int): Any? = try {
        bridge.get(id, CarProps.AREA_GLOBAL).let { if (it.ok) it.value else null }
    } catch (_: Throwable) { null }

    private val poll = object : Runnable {
        override fun run() {
            turnSignal = read(CarProps.TURN_SIGNAL_STATE)
            rightBlind = read(CarProps.RIGHT_BLIND_AREA_KEY)
            avmKey = read(CarProps.MCU_KEY_CODE_AVM)
            gear = read(CarProps.GEAR_SELECTION)
            val sig = (turnSignal as? Number)?.toInt() ?: 0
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
        if (p.getString("method", "off") != "off" || p.getString("methodL", "off") != "off") BlindSpotService.start(context)
    }
}
