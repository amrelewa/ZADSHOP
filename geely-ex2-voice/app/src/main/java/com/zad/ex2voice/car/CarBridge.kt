package com.zad.ex2voice.car

import android.content.ComponentName
import android.content.Context
import android.content.ServiceConnection
import android.os.IBinder
import android.util.Log
import java.lang.reflect.InvocationHandler
import java.lang.reflect.InvocationTargetException
import java.lang.reflect.Method
import java.lang.reflect.Proxy

/**
 * Thin reflection wrapper over android.car.Car / CarPropertyManager.
 *
 * Why reflection: the public SDK has no android.car stub for API 28, and the Car API
 * changed between Android 9 (registerListener / CarPropertyEventListener) and
 * Android 10 (registerCallback / CarPropertyEventCallback). Reflection lets one APK
 * run against whatever car-lib the head unit ships (loaded via <uses-library android.car>).
 *
 * Every call is wrapped in try/catch and returns a [ReadResult] instead of throwing.
 * Only IDs in [CarProps.ALLOWED_IDS] are accepted.
 */
class CarBridge(private val context: Context) {

    data class ReadResult(val value: Any?, val error: String?) {
        val ok get() = error == null
    }

    data class PropConfig(
        val id: Int,
        val areaIds: IntArray,
        val min: Map<Int, Any?>,
        val max: Map<Int, Any?>,
        val raw: String,
    )

    fun interface ChangeListener {
        fun onChange(propId: Int, areaId: Int, value: Any?)
    }

    private val cl: ClassLoader = context.classLoader
    private var car: Any? = null
    @Volatile private var manager: Any? = null
    private val registered = mutableListOf<Any>()   // proxies we registered
    private var registerStyle: String? = null       // "callback" (Q+) or "listener" (P)

    val isConnected: Boolean get() = manager != null

    /** Connect asynchronously. [onResult] is called on the main thread. */
    fun connect(onResult: (ok: Boolean, message: String) -> Unit) {
        try {
            val carClass = Class.forName("android.car.Car", true, cl)
            val conn = object : ServiceConnection {
                override fun onServiceConnected(name: ComponentName?, service: IBinder?) {
                    try {
                        val propertyService = runCatching {
                            carClass.getField("PROPERTY_SERVICE").get(null) as String
                        }.getOrDefault("property")
                        manager = carClass.getMethod("getCarManager", String::class.java)
                            .invoke(car, propertyService)
                        if (manager == null) onResult(false, "getCarManager(property) returned null")
                        else onResult(true, "Connected to car service (${manager!!.javaClass.name})")
                    } catch (t: Throwable) {
                        onResult(false, "getCarManager failed: ${describe(t)}")
                    }
                }

                override fun onServiceDisconnected(name: ComponentName?) {
                    manager = null
                    onResult(false, "Car service disconnected")
                }
            }
            car = carClass.getMethod("createCar", Context::class.java, ServiceConnection::class.java)
                .invoke(null, context, conn)
            if (car == null) {
                onResult(false, "Car.createCar returned null")
                return
            }
            try {
                carClass.getMethod("connect").invoke(car)
            } catch (t: Throwable) {
                // Already connected (some builds connect inside createCar) — not fatal.
                Log.w(TAG, "connect(): ${describe(t)}")
            }
        } catch (t: Throwable) {
            onResult(false, "Car API not available: ${describe(t)}")
        }
    }

    // ------------------------------------------------- steering-wheel voice key

    private var projMgr: Any? = null
    private var projListener: Any? = null

    /**
     * Asks CarProjectionManager to deliver the steering-wheel voice button to us
     * (short + long press). Android 9 spells the method "regsiterProjectionListener".
     */
    fun registerVoiceKey(onPress: (longPress: Boolean) -> Unit): String {
        val c = car ?: return "not connected"
        return try {
            val carClass = c.javaClass
            val svc = runCatching { Class.forName("android.car.Car", true, cl).getField("PROJECTION_SERVICE").get(null) as String }
                .getOrDefault("projection")
            val pm = carClass.getMethod("getCarManager", String::class.java).invoke(c, svc)
                ?: return "projection manager = null"
            val pmClass = pm.javaClass
            val iface = Class.forName("android.car.CarProjectionManager\$CarProjectionListener", true, cl)
            val filter = runCatching {
                (pmClass.getField("PROJECTION_VOICE_SEARCH").getInt(null)) or
                    (pmClass.getField("PROJECTION_LONG_PRESS_VOICE_SEARCH").getInt(null))
            }.getOrDefault(0x3)
            lateinit var self: Any
            val handler = InvocationHandler { _, method, args ->
                when (method.name) {
                    "onVoiceAssistantRequest" -> { onPress(args?.getOrNull(0) == true); null }
                    "hashCode" -> System.identityHashCode(self)
                    "equals" -> self === args?.getOrNull(0)
                    "toString" -> "EX2VoiceKeyListener"
                    else -> null
                }
            }
            self = Proxy.newProxyInstance(cl, arrayOf(iface), handler)
            val reg = pmClass.methods.firstOrNull {
                (it.name == "regsiterProjectionListener" || it.name == "registerProjectionListener") && it.parameterTypes.size == 2
            } ?: return "no register method"
            reg.invoke(pm, self, filter)
            projMgr = pm
            projListener = self
            "voice key: ${reg.name} OK (filter=$filter)"
        } catch (t: Throwable) {
            "voice key: ${describe(t)}"
        }
    }

    fun disconnect() {
        try {
            val pm = projMgr
            if (pm != null) {
                pm.javaClass.methods.firstOrNull {
                    (it.name == "unregsiterProjectionListener" || it.name == "unregisterProjectionListener") && it.parameterTypes.isEmpty()
                }?.invoke(pm)
            }
        } catch (t: Throwable) {
            Log.w(TAG, "unregister projection: ${describe(t)}")
        }
        unregisterAll()
        try {
            car?.let { it.javaClass.getMethod("disconnect").invoke(it) }
        } catch (t: Throwable) {
            Log.w(TAG, "disconnect: ${describe(t)}")
        }
        manager = null
        car = null
    }

    // ------------------------------------------------------------------ reads

    fun get(propId: Int, areaId: Int): ReadResult {
        requireAllowed(propId)
        val m = manager ?: return ReadResult(null, "not connected")
        val mc = m.javaClass
        val errors = mutableListOf<String>()

        // 1) Android 10+: getProperty(int, int) -> CarPropertyValue
        findMethod(mc, "getProperty", Int::class.javaPrimitiveType!!, Int::class.javaPrimitiveType!!)?.let { meth ->
            try {
                return ReadResult(unwrapValue(meth.invoke(m, propId, areaId)), null)
            } catch (t: Throwable) { errors += "getProperty(id,area): ${describe(t)}" }
        }

        // 2) Android 9: getProperty(Class, int, int) — class must match exactly
        findMethod(mc, "getProperty", Class::class.java, Int::class.javaPrimitiveType!!, Int::class.javaPrimitiveType!!)?.let { meth ->
            try {
                return ReadResult(unwrapValue(meth.invoke(m, CarProps.valueClass(propId), propId, areaId)), null)
            } catch (t: Throwable) { errors += "getProperty(cls,id,area): ${describe(t)}" }
        }

        // 3) Typed getters
        val typed = when (CarProps.valueClass(propId)) {
            java.lang.Float::class.java -> "getFloatProperty"
            java.lang.Integer::class.java -> "getIntProperty"
            java.lang.Boolean::class.java -> "getBooleanProperty"
            else -> null
        }
        if (typed != null) {
            findMethod(mc, typed, Int::class.javaPrimitiveType!!, Int::class.javaPrimitiveType!!)?.let { meth ->
                try {
                    return ReadResult(meth.invoke(m, propId, areaId), null)
                } catch (t: Throwable) { errors += "$typed: ${describe(t)}" }
            }
        }

        return ReadResult(null, errors.joinToString(" | ").ifEmpty { "no getter found" })
    }

    // ------------------------------------------------------------------ writes

    /** Writes one value. Only [CarProps.WRITE_IDS]. value must be Boolean, Int or Float. */
    fun set(propId: Int, areaId: Int, value: Any): ReadResult {
        require(propId in CarProps.WRITE_IDS) { "Property ${CarProps.hex(propId)} is not writable" }
        val m = manager ?: return ReadResult(null, "not connected")
        val mc = m.javaClass
        val ip = Int::class.javaPrimitiveType!!
        val (typed, prim, boxed) = when (value) {
            is Boolean -> Triple("setBooleanProperty", Boolean::class.javaPrimitiveType!!, java.lang.Boolean::class.java)
            is Int -> Triple("setIntProperty", ip, java.lang.Integer::class.java)
            is Float -> Triple("setFloatProperty", Float::class.javaPrimitiveType!!, java.lang.Float::class.java)
            else -> return ReadResult(null, "unsupported type ${value.javaClass.simpleName}")
        }
        val errors = mutableListOf<String>()
        findMethod(mc, typed, ip, ip, prim)?.let { meth ->
            try {
                meth.invoke(m, propId, areaId, value)
                return ReadResult(value, null)
            } catch (t: Throwable) { errors += "$typed: ${describe(t)}" }
        }
        findMethod(mc, "setProperty", Class::class.java, ip, ip, Any::class.java)?.let { meth ->
            try {
                meth.invoke(m, boxed, propId, areaId, value)
                return ReadResult(value, null)
            } catch (t: Throwable) { errors += "setProperty: ${describe(t)}" }
        }
        return ReadResult(null, errors.joinToString(" | ").ifEmpty { "no setter found" })
    }

    /** Reads property configs (metadata only — no values) for our whitelisted IDs. */
    fun configs(): Map<Int, PropConfig> {
        val m = manager ?: return emptyMap()
        val out = HashMap<Int, PropConfig>()
        try {
            val list = m.javaClass.getMethod("getPropertyList").invoke(m) as? List<*> ?: return out
            for (cfg in list) {
                if (cfg == null) continue
                try {
                    val cc = cfg.javaClass
                    val id = cc.getMethod("getPropertyId").invoke(cfg) as Int
                    if (id !in CarProps.ALLOWED_IDS) continue   // ignore everything else
                    val areas = (cc.getMethod("getAreaIds").invoke(cfg) as? IntArray) ?: IntArray(0)
                    val min = HashMap<Int, Any?>()
                    val max = HashMap<Int, Any?>()
                    val minM = findMethod(cc, "getMinValue", Int::class.javaPrimitiveType!!)
                    val maxM = findMethod(cc, "getMaxValue", Int::class.javaPrimitiveType!!)
                    for (a in areas) {
                        min[a] = runCatching { minM?.invoke(cfg, a) }.getOrNull()
                        max[a] = runCatching { maxM?.invoke(cfg, a) }.getOrNull()
                    }
                    out[id] = PropConfig(id, areas, min, max, cfg.toString())
                } catch (t: Throwable) {
                    Log.w(TAG, "config parse: ${describe(t)}")
                }
            }
        } catch (t: Throwable) {
            Log.w(TAG, "getPropertyList: ${describe(t)}")
        }
        return out
    }

    // -------------------------------------------------------------- listeners

    /** Registers a change listener for one property. Returns a status string. */
    fun register(propId: Int, rate: Float, listener: ChangeListener): String {
        requireAllowed(propId)
        val m = manager ?: return "not connected"
        val mc = m.javaClass
        val attempts = listOf(
            Triple("callback", "android.car.hardware.property.CarPropertyManager\$CarPropertyEventCallback", "registerCallback"),
            Triple("listener", "android.car.hardware.property.CarPropertyManager\$CarPropertyEventListener", "registerListener"),
        )
        val errors = mutableListOf<String>()
        for ((style, ifaceName, regName) in attempts) {
            if (registerStyle != null && registerStyle != style) continue
            val iface = runCatching { Class.forName(ifaceName, true, cl) }.getOrNull() ?: continue
            val reg = findMethod(mc, regName, iface, Int::class.javaPrimitiveType!!, Float::class.javaPrimitiveType!!) ?: continue
            val proxy = makeProxy(iface, listener)
            try {
                val ok = reg.invoke(m, proxy, propId, rate)
                registerStyle = style
                synchronized(registered) { registered += proxy }
                return "$regName -> $ok"
            } catch (t: Throwable) {
                errors += "$regName: ${describe(t)}"
            }
        }
        return errors.joinToString(" | ").ifEmpty { "no register method found" }
    }

    private fun unregisterAll() {
        val m = manager ?: return
        val name = if (registerStyle == "callback") "unregisterCallback" else "unregisterListener"
        val proxies = synchronized(registered) { registered.toList().also { registered.clear() } }
        for (p in proxies) {
            try {
                m.javaClass.methods.firstOrNull { it.name == name && it.parameterTypes.size == 1 }
                    ?.invoke(m, p)
            } catch (t: Throwable) {
                Log.w(TAG, "$name: ${describe(t)}")
            }
        }
    }

    private fun makeProxy(iface: Class<*>, listener: ChangeListener): Any {
        lateinit var self: Any
        val handler = InvocationHandler { _, method: Method, args: Array<out Any?>? ->
            when (method.name) {
                "onChangeEvent" -> {
                    val v = args?.getOrNull(0)
                    if (v != null) {
                        try {
                            val vc = v.javaClass
                            val id = vc.getMethod("getPropertyId").invoke(v) as Int
                            val area = vc.getMethod("getAreaId").invoke(v) as Int
                            val value = vc.getMethod("getValue").invoke(v)
                            if (id in CarProps.ALLOWED_IDS) listener.onChange(id, area, value)
                        } catch (t: Throwable) {
                            Log.w(TAG, "onChangeEvent: ${describe(t)}")
                        }
                    }
                    null
                }
                "onErrorEvent" -> {
                    Log.w(TAG, "onErrorEvent ${args?.toList()}")
                    null
                }
                // Managers keep listeners in maps/sets, so these must behave.
                "hashCode" -> System.identityHashCode(self)
                "equals" -> self === args?.getOrNull(0)
                "toString" -> "CarBridgeListener@" + Integer.toHexString(System.identityHashCode(self))
                else -> null
            }
        }
        self = Proxy.newProxyInstance(cl, arrayOf(iface), handler)
        return self
    }

    // ---------------------------------------------------------------- helpers

    private fun requireAllowed(propId: Int) {
        require(propId in CarProps.ALLOWED_IDS) { "Property ${CarProps.hex(propId)} is not whitelisted" }
    }

    private val methodCache = HashMap<String, Method?>()

    private fun findMethod(c: Class<*>, name: String, vararg params: Class<*>): Method? {
        val key = c.name + "#" + name + params.joinToString(",") { it.name }
        synchronized(methodCache) {
            if (methodCache.containsKey(key)) return methodCache[key]
            val m = try { c.getMethod(name, *params) } catch (_: NoSuchMethodException) { null }
            methodCache[key] = m
            return m
        }
    }

    private fun unwrapValue(cpv: Any?): Any? {
        if (cpv == null) return null
        return cpv.javaClass.getMethod("getValue").invoke(cpv)
    }

    companion object {
        const val TAG = "EX2Car"

        fun describe(t: Throwable): String {
            val root = if (t is InvocationTargetException && t.targetException != null) t.targetException else t
            return root.javaClass.simpleName + (root.message?.let { ": $it" } ?: "")
        }

        fun format(value: Any?): String = when (value) {
            null -> "null"
            is IntArray -> value.joinToString(",", "[", "]")
            is FloatArray -> value.joinToString(",", "[", "]")
            is Array<*> -> value.joinToString(",", "[", "]")
            else -> value.toString()
        }
    }
}
