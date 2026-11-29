package com.zad.ex2voice.ui

import android.app.Activity
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import com.zad.ex2voice.car.CarProps
import com.zad.ex2voice.car.VehicleRepository
import java.util.Locale

/**
 * Phase 1 — READ-ONLY dashboard.
 * Left/right columns of live tiles, avatar placeholder + mic button in the middle,
 * and a Diagnostics panel that shows the raw value / area / config of every property
 * so the IDs and areas in CarProps can be verified on the real car.
 */
class MainActivity : Activity() {

    private lateinit var repo: VehicleRepository
    private val tiles = HashMap<String, Tile>()
    private lateinit var statusView: TextView
    private lateinit var diagView: TextView
    private lateinit var diagScroll: ScrollView
    private lateinit var dashboard: View

    private val onUpdate = VehicleRepository.Listener { render() }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(buildUi())
        repo = VehicleRepository(this)
        repo.addListener(onUpdate)
        repo.start()
        render()
    }

    override fun onDestroy() {
        repo.removeListener(onUpdate)
        repo.stop()
        super.onDestroy()
    }

    // Shows any hardware key (e.g. the steering-wheel voice button) so we can learn its code.
    private var lastKey: String = ""

    override fun dispatchKeyEvent(event: android.view.KeyEvent): Boolean {
        if (event.action == android.view.KeyEvent.ACTION_DOWN) {
            lastKey = "KEY ${android.view.KeyEvent.keyCodeToString(event.keyCode)} (${event.keyCode}) scan=${event.scanCode}"
            android.util.Log.i("EX2Key", lastKey)
            render()
        }
        return super.dispatchKeyEvent(event)
    }

    // ------------------------------------------------------------------ render

    private fun render() {
        statusView.text = (if (repo.connected) "● " else "○ ") + repo.status +
            (if (lastKey.isNotEmpty()) "   |   $lastKey" else "") +
            (if (repo.lastVoiceKey.isNotEmpty()) "   |   ${repo.lastVoiceKey}" else "")
        statusView.setTextColor(if (repo.connected) GOOD else WARN)

        setTile("battery", batteryText())
        val miles = repo.get("driveMileage")
        val odo = (repo.value("odo") as? Number)?.takeIf { it.toFloat() > 0f } ?: repo.value("bmsOdo")
        val trip = miles[2]?.takeIf { it.error == null }?.value
        setTile("range", fmtInt(repo.value("range"), "%d km (std)") +
            "\nODO ${fmtFloat(odo, "%.0f")} · trip ${fmtFloat(trip, "%.1f")}")
        setTile("outsideTemp", fmtFloat(repo.value("outsideTemp"), "%.1f °C"))
        // HVAC_POWER_ON (0x2140102E) reads 0 whether the A/C is on or off on this car,
        // so derive "on" from fan speed > 0 or compressor on.
        val fanNow = (repo.value("fan") as? Number)?.toInt() ?: 0
        val acNow = repo.value("acOn").let { it == true || (it as? Number)?.toInt() == 1 }
        setTile("hvacPower", if (repo.value("fan") == null && repo.value("acOn") == null) "–"
            else if (fanNow > 0 || acNow) "ON" else "OFF")
        setTile("acOn", onOff(repo.value("acOn")))
        setTile("fan", fmtInt(repo.value("fan"), "%d / ${CarProps.FAN_MAX}"))
        setTile("recirc", onOff(repo.value("recirc")))

        val temps = repo.get("tempSet")
        // Polled values only (events carry a transient °C value right after a change).
        fun t(vararg areas: Int) = areas.asSequence()
            .mapNotNull { temps[it]?.takeIf { r -> r.error == null && r.source == "poll" }?.value }.firstOrNull()
        val l = t(CarProps.AREA_TEMP_LEFT, CarProps.AREA_SEAT_ROW1_LEFT)
        val r = t(CarProps.AREA_TEMP_RIGHT, CarProps.AREA_SEAT_ROW1_RIGHT)
        setTile("tempSet", "${stableTemp(l)}   (raw ${fmtFloat(l, "%.0f")})")

        val win = repo.get("windowPos")
        fun w(a: Int) = win[a]?.takeIf { it.error == null }?.value?.toString() ?: "–"
        setTile(
            "windowPos",
            "FL ${w(CarProps.AREA_WIN_FL)}  FR ${w(CarProps.AREA_WIN_FR)}\n" +
                "RL ${w(CarProps.AREA_WIN_RL)}  RR ${w(CarProps.AREA_WIN_RR)}"
        )

        // Verified: per door 1 = locked, 0 = unlocked.
        val doorNames = mapOf(0x1 to "قدّام شمال", 0x4 to "قدّام يمين", 0x10 to "ورا شمال", 0x40 to "ورا يمين")
        val perDoor = repo.get("doorLock").values.filter { it.error == null && it.value is Number }
        val doorText = when {
            perDoor.isEmpty() -> "–"
            perDoor.all { (it.value as Number).toInt() == 1 } -> "مقفولة 🔒"
            perDoor.none { (it.value as Number).toInt() == 1 } -> "مفتوحة 🔓"
            else -> "مفتوح: " + perDoor.filter { (it.value as Number).toInt() != 1 }
                .joinToString("، ") { doorNames[it.areaId] ?: CarProps.hex(it.areaId) }
        }
        setTile("doorLock", doorText)

        val speedMs = (repo.value("speed") as? Number)?.toFloat()
        val speedText = speedMs?.let { String.format(Locale.US, "%.0f km/h", it * 3.6f) } ?: "–"
        setTile(
            "parked",
            "${gearName(repo.value("gear"))} · $speedText\nbrake pedal: ${repo.value("brakePedal") ?: "–"}" +
                (if (isParked()) "\nPARKED ✓" else "")
        )

        if (diagScroll.visibility == View.VISIBLE) diagView.text = repo.diagnostics()
        roView.text = if (repo.writesEnabled) "CONTROL ON" else "READ-ONLY"
        roView.setTextColor(if (repo.writesEnabled) GOOD else WARN)
        if (ctrlScroll.visibility == View.VISIBLE) {
            logView.text = repo.writeLog().ifEmpty { "(لسه مفيش أوامر)" }
            enableBtn.text = if (repo.writesEnabled) "✅ التحكم مفعّل — دوس للإيقاف" else "🔒 تفعيل التحكم"
            fanNowView.text = "المروحة: ${repo.value("fan") ?: "–"}"
            tempNowView.text = "الحرارة: ${repo.currentTempC()?.let { String.format(Locale.US, "%.1f°", it) } ?: "–"}"
        }
    }

    /** EV_BATTERY_LEVEL returned 150000.0 on the car — not a %. Show % only if a capacity makes sense. */
    private fun batteryText(): String {
        for (key in listOf("socPct", "socBms")) {
            val v = (repo.value(key) as? Number)?.toFloat()
            if (v != null && v > 0f && v <= 100f) return String.format(Locale.US, "%.0f %%  [%s]", v, key)
        }
        val level = (repo.value("battery") as? Number)?.toFloat() ?: return "–"
        val cap = (repo.value("batteryCapacity") as? Number)?.toFloat()
        if (level in 0f..100f) return String.format(Locale.US, "%.0f %%", level)
        // On this car both EV_BATTERY_LEVEL and capacity return a constant 150000 — not real.
        if (cap != null && cap > 0f && level < cap) {
            return String.format(Locale.US, "%.0f %%\nraw %.0f / %.0f", level * 100f / cap, level, cap)
        }
        return String.format(Locale.US, "? (raw %.0f)", level)
    }

    private fun gearName(v: Any?): String = when ((v as? Number)?.toInt()) {
        null -> "gear –"
        CarProps.GEAR_NEUTRAL -> "N"
        CarProps.GEAR_REVERSE -> "R"
        CarProps.GEAR_PARK -> "P (4)"
        CarProps.GEAR_DRIVE -> "D"
        else -> "gear $v"
    }

    /** Parked = gear P AND speed ~0. Used later to gate trunk / unlock. */
    private fun isParked(): Boolean {
        val gear = (repo.value("gear") as? Number)?.toInt() ?: return false
        val speed = (repo.value("speed") as? Number)?.toFloat() ?: return false
        return gear == CarProps.GEAR_PARK && kotlin.math.abs(speed) < 0.3f
    }

    private var lastRaw: Float? = null
    private var shownTemp: String = "–"

    /** Shows the temp only once the same raw value is seen twice in a row. */
    private fun stableTemp(v: Any?): String {
        val raw = (v as? Number)?.toFloat() ?: return shownTemp
        if (raw == lastRaw && raw in 0f..30f) {
            val c = CarProps.tempRawToC(raw)
            shownTemp = if (c % 1f == 0f) String.format(Locale.US, "%.0f°", c) else String.format(Locale.US, "%.1f°", c)
        }
        lastRaw = raw
        return shownTemp
    }

    private fun setTile(key: String, text: String) {
        tiles[key]?.value?.text = text
    }

    private fun fmtFloat(v: Any?, pattern: String): String =
        (v as? Number)?.let { String.format(Locale.US, pattern, it.toFloat()) } ?: "–"

    private fun fmtInt(v: Any?, pattern: String): String =
        (v as? Number)?.let { String.format(Locale.US, pattern, it.toInt()) } ?: "–"

    /** Vendor HVAC props are INT32 (1/0) on this car; standard ones are Boolean. Show raw too. */
    private fun onOff(v: Any?): String = when (v) {
        null -> "–"
        is Boolean -> if (v) "ON" else "OFF"
        is Number -> (if (v.toInt() != 0) "ON" else "OFF") + "  (${v})"
        else -> v.toString()
    }

    // ---------------------------------------------------------------------- UI

    private class Tile(val root: LinearLayout, val value: TextView)

    private lateinit var roView: TextView
    private lateinit var ctrlScroll: ScrollView
    private lateinit var logView: TextView
    private lateinit var enableBtn: Button
    private lateinit var fanNowView: TextView
    private lateinit var tempNowView: TextView

    private fun showPanel(which: View?) {
        diagScroll.visibility = if (which === diagScroll) View.VISIBLE else View.GONE
        ctrlScroll.visibility = if (which === ctrlScroll) View.VISIBLE else View.GONE
        dashboard.visibility = if (which == null) View.VISIBLE else View.INVISIBLE
        render()
    }

    private fun btn(label: String, onClick: () -> Unit) = Button(this).apply {
        text = label
        isAllCaps = false
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
        setOnClickListener { onClick() }
    }

    private fun row(title: String, vararg views: View): LinearLayout = LinearLayout(this).apply {
        orientation = LinearLayout.HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
        setPadding(0, dp(4), 0, dp(4))
        addView(TextView(this@MainActivity).apply {
            text = title
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
        }, LinearLayout.LayoutParams(dp(170), WRAP_CONTENT))
        views.forEach { addView(it, LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply { marginEnd = dp(8) }) }
    }

    private fun buildControls(): View {
        val col = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(12), dp(16), dp(12))
        }
        enableBtn = btn("🔒 تفعيل التحكم") {
            repo.writesEnabled = !repo.writesEnabled
            render()
        }
        col.addView(enableBtn)
        col.addView(TextView(this).apply {
            text = "كل أمر بيتبعت وبعدين التطبيق يقرا القيمة يتأكد إنها اتغيّرت. الأبواب والشنطة مش هنا."
            setTextColor(MUTED)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            setPadding(0, dp(4), 0, dp(10))
        })
        fanNowView = TextView(this).apply { setTextColor(MUTED) }
        tempNowView = TextView(this).apply { setTextColor(MUTED) }

        col.addView(row("التكييف", btn("تشغيل") { repo.setPower(true) }, btn("إيقاف") { repo.setPower(false) }))
        col.addView(row("الكمبروسر A/C", btn("ON") { repo.setAc(true) }, btn("OFF") { repo.setAc(false) }))
        col.addView(row("المروحة",
            btn("−") { repo.setFan(((repo.value("fan") as? Number)?.toInt() ?: 1) - 1) },
            btn("+") { repo.setFan(((repo.value("fan") as? Number)?.toInt() ?: 0) + 1) },
            fanNowView))
        col.addView(row("الحرارة",
            btn("−") { repo.setTemp((repo.currentTempC() ?: 22f) - 1f) },
            btn("+") { repo.setTemp((repo.currentTempC() ?: 22f) + 1f) },
            btn("22°") { repo.setTemp(22f) },
            tempNowView))
        col.addView(row("تدوير الهوا", btn("ON") { repo.setRecirc(true) }, btn("OFF") { repo.setRecirc(false) }))
        val windows = listOf(
            Triple(CarProps.AREA_WIN_FL, "قدّام شمال", "FL"), Triple(CarProps.AREA_WIN_FR, "قدّام يمين", "FR"),
            Triple(CarProps.AREA_WIN_RL, "ورا شمال", "RL"), Triple(CarProps.AREA_WIN_RR, "ورا يمين", "RR"),
        )
        for ((area, name, _) in windows) {
            col.addView(row("إزاز $name",
                btn("افتح") { repo.setWindow(area, name, 100) },
                btn("اقفل") { repo.setWindow(area, name, 0) }))
        }
        col.addView(TextView(this).apply {
            text = "السجل"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            setPadding(0, dp(14), 0, dp(4))
        })
        logView = TextView(this).apply {
            typeface = Typeface.MONOSPACE
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            setTextIsSelectable(true)
        }
        col.addView(logView)
        return col
    }

    private fun buildUi(): View {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(BG)
            setPadding(dp(16), dp(12), dp(16), dp(12))
        }

        // Top bar: status + diagnostics toggle
        val top = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        statusView = TextView(this).apply {
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            setTextColor(WARN)
        }
        top.addView(statusView, LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f))
        roView = TextView(this).apply {
            text = "READ-ONLY"
            setTextColor(WARN)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            setPadding(dp(8), 0, dp(12), 0)
        }
        top.addView(roView)
        val ctrlBtn = Button(this).apply { text = "Controls" }
        top.addView(ctrlBtn)
        val diagBtn = Button(this).apply { text = "Diagnostics" }
        top.addView(diagBtn)
        root.addView(top, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))

        // Body
        val body = FrameLayout(this)
        root.addView(body, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f))

        val dash = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        dashboard = dash
        body.addView(dash, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))

        val left = column()
        addTile(left, "battery", "البطارية", "Battery")
        addTile(left, "range", "المسافة المتبقية", "Range")
        addTile(left, "outsideTemp", "الحرارة برّه", "Outside")
        addTile(left, "doorLock", "قفل الأبواب", "Door lock")
        addTile(left, "parked", "الركن", "Parking")
        dash.addView(left, LinearLayout.LayoutParams(0, MATCH_PARENT, 1f))

        dash.addView(buildCenter(), LinearLayout.LayoutParams(0, MATCH_PARENT, 1.3f))

        val right = column()
        addTile(right, "hvacPower", "التكييف", "HVAC power")
        addTile(right, "acOn", "الكمبروسر", "A/C")
        addTile(right, "tempSet", "الحرارة المضبوطة", "Set temp L | R")
        addTile(right, "fan", "سرعة المروحة", "Fan")
        addTile(right, "recirc", "تدوير الهوا", "Recirc")
        addTile(right, "windowPos", "الإزاز", "Windows")
        dash.addView(right, LinearLayout.LayoutParams(0, MATCH_PARENT, 1f))

        // Diagnostics overlay
        diagView = TextView(this).apply {
            typeface = Typeface.MONOSPACE
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            setTextIsSelectable(true)
            setPadding(dp(12), dp(12), dp(12), dp(12))
        }
        diagScroll = ScrollView(this).apply {
            setBackgroundColor(0xF0101418.toInt())
            visibility = View.GONE
            addView(diagView)
        }
        body.addView(diagScroll, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))

        ctrlScroll = ScrollView(this).apply {
            setBackgroundColor(0xF0101418.toInt())
            visibility = View.GONE
            addView(buildControls())
        }
        body.addView(ctrlScroll, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))

        diagBtn.setOnClickListener { showPanel(if (diagScroll.visibility == View.VISIBLE) null else diagScroll) }
        ctrlBtn.setOnClickListener { showPanel(if (ctrlScroll.visibility == View.VISIBLE) null else ctrlScroll) }
        return root
    }

    private fun buildCenter(): View {
        val c = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
        }
        // Placeholder where the 3D avatar (Filament / SceneView) will go in a later phase.
        val avatar = TextView(this).apply {
            text = "🧍\nAvatar\n(phase 5)"
            gravity = Gravity.CENTER
            setTextColor(MUTED)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(CARD)
                setStroke(dp(2), ACCENT)
            }
        }
        c.addView(avatar, LinearLayout.LayoutParams(dp(260), dp(260)).apply { bottomMargin = dp(24) })

        val mic = Button(this).apply {
            text = "🎤"
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 30f)
            isEnabled = false     // voice comes in a later phase
            alpha = 0.5f
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(ACCENT)
            }
        }
        c.addView(mic, LinearLayout.LayoutParams(dp(96), dp(96)))
        return c
    }

    private fun column() = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        setPadding(dp(6), dp(6), dp(6), dp(6))
    }

    private fun addTile(parent: LinearLayout, key: String, ar: String, en: String) {
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(14), dp(10), dp(14), dp(10))
            background = GradientDrawable().apply {
                cornerRadius = dp(14).toFloat()
                setColor(CARD)
            }
        }
        val label = TextView(this).apply {
            text = "$ar · $en"
            setTextColor(MUTED)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
        }
        val value = TextView(this).apply {
            text = "–"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f)
            typeface = Typeface.DEFAULT_BOLD
        }
        box.addView(label)
        box.addView(value)
        parent.addView(box, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f).apply { bottomMargin = dp(8) })
        tiles[key] = Tile(box, value)
    }

    private fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()

    companion object {
        private val BG = 0xFF0B0F14.toInt()
        private val CARD = 0xFF18202A.toInt()
        private val MUTED = 0xFF8FA1B3.toInt()
        private val ACCENT = 0xFF2F80ED.toInt()
        private val GOOD = 0xFF4CD964.toInt()
        private val WARN = 0xFFFFB020.toInt()
    }
}
