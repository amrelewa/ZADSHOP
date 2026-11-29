package com.zad.ex2voice.car

import android.content.Context
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.util.Log
import java.util.Collections
import java.util.concurrent.ConcurrentHashMap

/**
 * Keeps the latest value of every property in [CarProps.READ_SPECS].
 *
 * Updates come from two sources:
 *  - change callbacks registered with the car service (live), and
 *  - a polling pass every [POLL_MS] as a safety net, because vendor properties
 *    don't always fire callbacks.
 *
 * All binder calls run on a background thread; [Listener] is called on the main thread.
 */
class VehicleRepository(context: Context) {

    data class Reading(
        val propId: Int,
        val areaId: Int,
        val value: Any?,
        val error: String?,
        val source: String,        // "poll" or "event"
        val timeMs: Long,
    )

    /** Per-property diagnostics: which area worked, the config the car reported, register status. */
    data class Diag(
        val workingAreas: MutableSet<Int> = Collections.newSetFromMap(ConcurrentHashMap()),
        val failedAreas: MutableMap<Int, String> = ConcurrentHashMap(),
        @Volatile var config: CarBridge.PropConfig? = null,
        @Volatile var registerStatus: String = "-",
    )

    fun interface Listener {
        fun onUpdate()
    }

    private val bridge = CarBridge(context.applicationContext)
    private val io = HandlerThread("car-io").apply { start() }
    private val ioHandler = Handler(io.looper)
    private val main = Handler(Looper.getMainLooper())

    /** key -> (areaId -> reading) */
    private val readings = HashMap<String, LinkedHashMap<Int, Reading>>()
    private val diags = HashMap<String, Diag>()
    private val listeners = mutableListOf<Listener>()
    private var configs: Map<Int, CarBridge.PropConfig> = emptyMap()

    @Volatile var status: String = "Connecting…"
        private set
    @Volatile var connected = false
        private set

    /** Status of the steering-wheel voice key registration, and the last press. */
    @Volatile var voiceKeyStatus: String = "-"
        private set
    @Volatile var lastVoiceKey: String = ""
        private set
    /** Called on the main thread when the steering-wheel voice key is pressed. */
    @Volatile var onVoiceKey: ((Boolean) -> Unit)? = null

    fun addListener(l: Listener) { listeners += l }
    fun removeListener(l: Listener) { listeners -= l }

    fun start() {
        bridge.connect { ok, msg ->
            status = msg
            connected = ok
            notifyMain()
            if (ok) ioHandler.post { onConnected() }
        }
    }

    fun stop() {
        ioHandler.removeCallbacksAndMessages(null)
        ioHandler.post { bridge.disconnect() }
        io.quitSafely()
    }

    /** Latest readings for a key, by area. Call from main thread. */
    fun get(key: String): Map<Int, Reading> = synchronized(readings) {
        HashMap(readings[key] ?: emptyMap<Int, Reading>())
    }

    /** First successful value for a key (any area). */
    fun value(key: String): Any? = get(key).values.firstOrNull { it.error == null }?.value

    fun diagnostics(): String {
        val sb = StringBuilder()
        sb.append("status: ").append(status).append('\n')
        sb.append("writes enabled: ").append(writesEnabled).append('\n')
        sb.append(voiceKeyStatus).append("  ").append(lastVoiceKey).append("\n\n")
        for (spec in CarProps.READ_SPECS) {
            val d = synchronized(diags) { diags[spec.key] }
            sb.append(spec.key).append("  ").append(CarProps.hex(spec.id)).append("  ").append(spec.label).append('\n')
            sb.append("   requested areas: ")
                .append(spec.areas?.joinToString(",") { CarProps.hex(it) } ?: "(from config)").append('\n')
            d?.config?.let { c ->
                sb.append("   config areas: ").append(c.areaIds.joinToString(",") { CarProps.hex(it) })
                if (c.min.values.any { it != null }) {
                    sb.append("  min=").append(c.min.values.joinToString("/"))
                        .append(" max=").append(c.max.values.joinToString("/"))
                }
                sb.append('\n')
            } ?: sb.append("   config: (not reported by car)\n")
            for ((area, r) in get(spec.key)) {
                sb.append("   area ").append(CarProps.hex(area)).append(" = ")
                if (r.error == null) sb.append(CarBridge.format(r.value)).append("  [").append(r.source).append(']')
                else sb.append("ERR ").append(r.error.take(110))
                sb.append('\n')
            }
            if (d != null) {
                if (d.workingAreas.isNotEmpty()) sb.append("   working areas: ")
                    .append(d.workingAreas.joinToString(",") { CarProps.hex(it) }).append('\n')
                sb.append("   listener: ").append(d.registerStatus).append('\n')
            }
            sb.append('\n')
        }
        return sb.toString()
    }

    // ------------------------------------------------------------ writes (phase 2)

    /** Off on every start; the user turns it on in the Controls panel. */
    @Volatile var writesEnabled = false

    private val log = java.util.ArrayDeque<String>()

    fun writeLog(): String = synchronized(log) { log.joinToString("\n") }

    private fun logLine(s: String) {
        val ts = java.text.SimpleDateFormat("HH:mm:ss", java.util.Locale.US).format(java.util.Date())
        synchronized(log) {
            log.addFirst("$ts  $s")
            while (log.size > 60) log.removeLast()
        }
        Log.i(CarBridge.TAG, "WRITE $s")
        notifyMain()
    }

    class Attempt(
        val desc: String, val propId: Int, val area: Int, val value: Any,
        val extraAreas: IntArray = IntArray(0),
    )

    /** Called on the main thread after each command: (label, success). */
    @Volatile var onCommandResult: ((String, Boolean) -> Unit)? = null

    private fun report(label: String, ok: Boolean) {
        main.post { onCommandResult?.invoke(label, ok) }
    }

    /**
     * Tries each attempt in order: set → re-read [verifyId]/[verifyArea] until [ok] or timeout.
     * Stops at the first attempt that the car actually applied. Everything is logged.
     */
    private fun command(
        label: String, attempts: List<Attempt>, verifyId: Int, verifyArea: Int,
        timeoutMs: Long = 5000, ok: ((Any?) -> Boolean)?,
    ) {
        if (!writesEnabled) { logLine("✋ $label: التحكم مش مفعّل"); report(label, false); return }
        ioHandler.post {
            logLine("→ $label")
            for (a in attempts) {
                val r = try { bridge.set(a.propId, a.area, a.value) } catch (t: Throwable) {
                    CarBridge.ReadResult(null, CarBridge.describe(t))
                }
                if (!r.ok) { logLine("   ✗ ${a.desc}: ${r.error?.take(100)}"); continue }
                for (extra in a.extraAreas) {
                    val r2 = try { bridge.set(a.propId, extra, a.value) } catch (t: Throwable) {
                        CarBridge.ReadResult(null, CarBridge.describe(t))
                    }
                    if (!r2.ok) logLine("   ✗ ${a.desc} area ${CarProps.hex(extra)}: ${r2.error?.take(80)}")
                }
                if (ok == null) {
                    // Nothing to read back (e.g. trunk): report as sent.
                    logLine("   ✓ ${a.desc}  (اتبعت — مفيش قراية للتأكيد)")
                    report(label, true)
                    pollAll()
                    return@post
                }
                val deadline = now() + timeoutMs
                var last: Any? = null
                var success = false
                while (now() < deadline) {
                    try { Thread.sleep(400) } catch (_: InterruptedException) { break }
                    val g = safeGet(verifyId, verifyArea)
                    if (g.ok) { last = g.value; if (ok(g.value)) { success = true; break } }
                }
                if (success) {
                    logLine("   ✓ ${a.desc}  (= ${CarBridge.format(last)})")
                    report(label, true)
                    pollAll()
                    return@post
                }
                logLine("   … ${a.desc}: اتبعت والقيمة ما اتغيّرتش (${CarBridge.format(last)})")
            }
            logLine("   ✗ $label: ولا طريقة نفعت")
            report(label, false)
            pollAll()
        }
    }

    private fun isOn(v: Any?) = v == true || (v as? Number)?.toInt() == 1

    fun setAc(on: Boolean) = command(
        if (on) "تشغيل الكمبروسر A/C" else "إيقاف الكمبروسر A/C",
        listOf(
            Attempt("HVAC_AC_ON bool", CarProps.HVAC_AC_ON, CarProps.AREA_HVAC_ALL, on),
            Attempt("HVAC_AC_ON int", CarProps.HVAC_AC_ON, CarProps.AREA_HVAC_ALL, if (on) 1 else 0),
        ),
        CarProps.HVAC_AC_ON, CarProps.AREA_HVAC_ALL,
    ) { isOn(it) == on }

    fun setRecirc(on: Boolean) = command(
        if (on) "تشغيل تدوير الهوا" else "إيقاف تدوير الهوا",
        listOf(
            Attempt("HVAC_RECIRC_ON bool", CarProps.HVAC_RECIRC_ON, CarProps.AREA_HVAC_ALL, on),
            Attempt("HVAC_RECIRC_ON int", CarProps.HVAC_RECIRC_ON, CarProps.AREA_HVAC_ALL, if (on) 1 else 0),
        ),
        CarProps.HVAC_RECIRC_ON, CarProps.AREA_HVAC_ALL,
    ) { isOn(it) == on }

    /** Verified via fan speed (HVAC_POWER_ON never changes when read). Falls back to TBOX request. */
    fun setPower(on: Boolean) = command(
        if (on) "تشغيل التكييف" else "إيقاف التكييف",
        listOf(
            Attempt("HVAC_POWER_ON int", CarProps.HVAC_POWER_ON, CarProps.AREA_HVAC_ALL, if (on) 1 else 0),
            Attempt("HVAC_POWER_ON bool", CarProps.HVAC_POWER_ON, CarProps.AREA_HVAC_ALL, on),
            Attempt("TBOX_AC_POWER_REQ", CarProps.TBOX_AC_POWER_REQ, CarProps.AREA_GLOBAL, if (on) 1 else 0),
        ),
        CarProps.ZONED_FAN_SPEED_SETPOINT, CarProps.AREA_HVAC_ALL, 6000,
    ) { val f = (it as? Number)?.toInt() ?: 0; if (on) f > 0 else f == 0 }

    fun setFan(n: Int) {
        val v = n.coerceIn(CarProps.FAN_MIN, CarProps.FAN_MAX)
        command(
            "المروحة → $v",
            listOf(Attempt("FAN int", CarProps.ZONED_FAN_SPEED_SETPOINT, CarProps.AREA_HVAC_ALL, v)),
            CarProps.ZONED_FAN_SPEED_SETPOINT, CarProps.AREA_HVAC_ALL,
        ) { (it as? Number)?.toInt() == v }
    }

    /** Car stores a step index (°C = 17 + raw/2). Tries °C first, then the raw index; area 0x1 then 0x31. */
    fun setTemp(c: Float) {
        val t = (Math.round(c * 2f) / 2f).coerceIn(CarProps.TEMP_C_MIN, CarProps.TEMP_C_MAX)
        val raw = CarProps.tempCToRaw(t)
        val id = CarProps.ZONED_TEMP_SETPOINT
        command(
            "الحرارة → $t°",
            listOf(
                Attempt("TEMP °C @0x1", id, CarProps.AREA_SEAT_ROW1_LEFT, t),
                Attempt("TEMP °C @0x31", id, CarProps.AREA_TEMP_LEFT, t),
                Attempt("TEMP raw @0x1", id, CarProps.AREA_SEAT_ROW1_LEFT, raw),
                Attempt("TEMP raw @0x31", id, CarProps.AREA_TEMP_LEFT, raw),
            ),
            id, CarProps.AREA_SEAT_ROW1_LEFT, 6000,
        ) { v -> (v as? Number)?.toFloat()?.let { kotlin.math.abs(it - raw) < 0.01f } == true }
    }

    /** Current set temp in °C from the polled step index, or null. */
    fun currentTempC(): Float? {
        val r = get("tempSet")[CarProps.AREA_SEAT_ROW1_LEFT]?.takeIf { it.error == null && it.source == "poll" }
        val raw = (r?.value as? Number)?.toFloat() ?: return null
        return if (raw in 0f..30f) CarProps.tempRawToC(raw) else null
    }

    /** Parked = gear P (4, verified) AND speed ~0. Gate for doors / trunk. */
    fun isParked(): Boolean {
        val gear = (value("gear") as? Number)?.toInt() ?: return false
        val speed = (value("speed") as? Number)?.toFloat() ?: return false
        return gear == CarProps.GEAR_PARK && kotlin.math.abs(speed) < 0.3f
    }

    private val doorAreas = intArrayOf(0x1, 0x4, 0x10, 0x40)

    /** Lock / unlock all doors — parked only. Verified read: per door 1 = locked. */
    fun setDoorsLocked(lock: Boolean): Boolean {
        val label = if (lock) "قفل العربية" else "فتح العربية"
        if (!isParked()) { logLine("✋ $label: العربية مش راكنة (P والسرعة 0)"); report(label, false); return false }
        command(
            label,
            listOf(
                Attempt("DOOR_LOCK int", CarProps.DOOR_LOCK, doorAreas[0], if (lock) 1 else 0, doorAreas.copyOfRange(1, 4)),
                Attempt("DOOR_LOCK bool", CarProps.DOOR_LOCK, doorAreas[0], lock, doorAreas.copyOfRange(1, 4)),
                Attempt("TBOX_ALL_DOOR_LOCK", CarProps.TBOX_ALL_DOOR_LOCK, CarProps.AREA_GLOBAL, if (lock) 1 else 0),
            ),
            CarProps.DOOR_LOCK, doorAreas[0], 5000,
        ) { v -> ((v as? Number)?.toInt() == 1 || v == true) == lock }
        return true
    }

    /** Open the trunk — parked only. No readable trunk state yet, so it is reported as "sent". */
    fun openTrunk(): Boolean {
        val label = "فتح الشنطة"
        if (!isParked()) { logLine("✋ $label: العربية مش راكنة (P والسرعة 0)"); report(label, false); return false }
        command(label, listOf(Attempt("LOCK_TRUNK", CarProps.LOCK_TRUNK, CarProps.AREA_GLOBAL, 1)),
            CarProps.LOCK_TRUNK, CarProps.AREA_GLOBAL, 0, null)
        return true
    }

    /** 0 = closed, 100 = fully open (verified for WINDOW_POS). */
    fun setWindow(area: Int, name: String, pos: Int) = command(
        "إزاز $name → $pos",
        listOf(
            Attempt("WINDOW_MOVE", CarProps.WINDOW_MOVE, area, pos),
            Attempt("WINDOW_POS", CarProps.WINDOW_POS, area, pos),
        ),
        CarProps.WINDOW_POS, area, 10000,
    ) { v -> (v as? Number)?.toInt()?.let { kotlin.math.abs(it - pos) <= 5 } == true }

    // ----------------------------------------------------------------- io thread

    private fun onConnected() {
        voiceKeyStatus = try {
            bridge.registerVoiceKey { long ->
                val ts = java.text.SimpleDateFormat("HH:mm:ss", java.util.Locale.US).format(java.util.Date())
                lastVoiceKey = "VOICE KEY ${if (long) "long" else "short"} @ $ts"
                main.post { onVoiceKey?.invoke(long) }
                notifyMain()
            }
        } catch (t: Throwable) { "voice key: ${CarBridge.describe(t)}" }
        configs = bridge.configs()
        for (spec in CarProps.READ_SPECS) {
            diag(spec.key).config = configs[spec.id]
        }
        pollAll()
        for (spec in CarProps.READ_SPECS) {
            val st = try {
                bridge.register(spec.id, 1f) { id, area, value -> onEvent(id, area, value) }
            } catch (t: Throwable) {
                CarBridge.describe(t)
            }
            diag(spec.key).registerStatus = st
        }
        notifyMain()
        ioHandler.postDelayed(pollTask, POLL_MS)
    }

    private val pollTask = object : Runnable {
        override fun run() {
            if (connected) pollAll()
            ioHandler.postDelayed(this, POLL_MS)
        }
    }

    private fun pollAll() {
        for (spec in CarProps.READ_SPECS) readSpec(spec)
        notifyMain()
    }

    private fun readSpec(spec: PropSpec) {
        val d = diag(spec.key)
        val cfgAreas = configs[spec.id]?.areaIds?.toList() ?: emptyList()
        val requested = spec.areas?.toList() ?: cfgAreas.ifEmpty { listOf(CarProps.AREA_GLOBAL) }

        for (area in requested) {
            val r = safeGet(spec.id, area)
            if (r.ok) {
                d.workingAreas += area
                d.failedAreas.remove(area)
                put(spec.key, Reading(spec.id, area, r.value, null, "poll", now()))
                continue
            }
            d.failedAreas[area] = r.error ?: "?"
            // Requested area failed: try the areas the car itself reports, then global.
            val alternatives = (cfgAreas + CarProps.AREA_GLOBAL).distinct().filter { it !in requested }
            var recovered = false
            for (alt in alternatives) {
                val r2 = safeGet(spec.id, alt)
                if (!r2.ok) d.failedAreas[alt] = r2.error ?: "?"
                if (r2.ok) {
                    d.workingAreas += alt
                    put(spec.key, Reading(spec.id, alt, r2.value, null, "poll", now()))
                    recovered = true
                    break
                }
            }
            if (!recovered) {
                val prev = synchronized(readings) { readings[spec.key]?.get(area) }
                if (prev == null || prev.error != null) put(spec.key, Reading(spec.id, area, null, r.error, "poll", now()))
            }
        }
    }

    private fun safeGet(id: Int, area: Int): CarBridge.ReadResult = try {
        bridge.get(id, area)
    } catch (t: Throwable) {
        CarBridge.ReadResult(null, CarBridge.describe(t))
    }

    private fun onEvent(id: Int, area: Int, value: Any?) {
        val spec = CarProps.READ_SPECS.firstOrNull { it.id == id } ?: return
        put(spec.key, Reading(id, area, value, null, "event", now()))
        notifyMain()
    }

    private fun put(key: String, r: Reading) {
        synchronized(readings) {
            readings.getOrPut(key) { LinkedHashMap() }[r.areaId] = r
        }
    }

    private fun diag(key: String): Diag = synchronized(diags) { diags.getOrPut(key) { Diag() } }

    private fun notifyMain() {
        main.post {
            for (l in listeners.toList()) {
                try { l.onUpdate() } catch (t: Throwable) { Log.w(CarBridge.TAG, "listener: $t") }
            }
        }
    }

    private fun now() = System.currentTimeMillis()

    companion object {
        const val POLL_MS = 3000L
    }
}
