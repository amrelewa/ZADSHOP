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
        sb.append("read-only: ").append(CarProps.READ_ONLY).append("\n\n")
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

    // ----------------------------------------------------------------- io thread

    private fun onConnected() {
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
