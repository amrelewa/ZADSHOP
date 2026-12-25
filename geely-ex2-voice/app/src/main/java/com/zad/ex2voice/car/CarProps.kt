package com.zad.ex2voice.car

/**
 * ALL vehicle property IDs and area IDs live here. Edit this file to adjust.
 *
 * Safety model: [CarBridge] refuses any property ID that is not in [ALLOWED_IDS].
 * Nothing outside this list is ever read or written. That covers the "never touch
 * FACTORY_RESET / UPGRADE / OTA / ATE_ / ENGINE_FORBID / ANTITHEFT / MCU_BLE_*" rule:
 * those IDs are simply not in the list, and CarBridge never enumerates property values.
 */
object CarProps {

    /**
     * Phase 2: writes exist for climate + windows only, and only when the user taps
     * "تفعيل التحكم" in the Controls panel (off again on every app start).
     * Only IDs in [WRITE_IDS] can ever be written.
     */

    // ---------------- Areas ----------------
    const val AREA_GLOBAL = 0
    // Verified on the car (config areas): 0x75 / 0x31 / 0x44 are HEX, not decimal.
    const val AREA_HVAC_ALL = 0x75        // all seats — HVAC power / fan / AC / auto / recirc
    const val AREA_TEMP_LEFT = 0x31       // driver zone (config area)
    const val AREA_TEMP_RIGHT = 0x44      // passenger zone (config area)
    // The car reports temp change events on the single-seat areas:
    const val AREA_SEAT_ROW1_LEFT = 0x1
    const val AREA_SEAT_ROW1_RIGHT = 0x4

    const val AREA_WIN_FL = 0x10
    const val AREA_WIN_FR = 0x40
    const val AREA_WIN_RL = 0x100
    const val AREA_WIN_RR = 0x400
    val WINDOW_AREAS = intArrayOf(AREA_WIN_FL, AREA_WIN_FR, AREA_WIN_RL, AREA_WIN_RR)

    // ---------------- READ (live display) ----------------
    const val EV_BATTERY_LEVEL = 0x11600309          // float — car returned 150000.0, so NOT a %; likely Wh
    const val INFO_EV_BATTERY_CAPACITY = 0x11600106  // float Wh (standard) — to compute %
    const val RANGE_REMAINING = 0x11400308           // int km
    const val ENV_OUTSIDE_TEMPERATURE = 0x11600703   // float °C — stays 25 on this car (likely a default)
    const val AC_AMBIENT_TEMP = 0x2140a377           // candidate real outside temp (A/C ambient sensor)
    const val AC_AMBIENT_TEMP_INVALID = 0x2140a376   // validity flag for the above
    const val HVAC_IN_OUT_TEMP = 0x2140101d          // candidate in-car / outside temp
    const val DOOR_LOCK_STATE = 0x214020BC           // always false on this car — ignored
    const val DOOR_LOCK = 0x264020AA                 // VERIFIED per door: 1 = locked, 0 = unlocked (areas 0x1,0x4,0x10,0x40)
    const val WINDOW_POS = 0x234020AB                // int 0..100 per window

    // ---------------- Battery % / range CANDIDATES (names from the car's own property dump) ----------------
    // Read-only. Names checked: none contain MCU / OTA / FOTA / CLEAR / ATE_ / ANTITHEFT / FACTORY_RESET.
    const val ED_EV_BATTERY_PERCENTAGE = 0x2140a6ed  // VERIFIED: battery % (81 = car screen 81%)
    const val BMSH_TBOX_SOC_HOP2 = 0x2140a83b
    const val VCU_BATTERY_ELECTRIC_DTE = 0x2140a86e
    const val EV_REMAINING = 0x21408022
    const val PURE_ELECTRIC_MILEAGE = 0x2140a164
    const val AP_TOTAL_MIL_REMAINING = 0x2140301b
    const val IPK_CHARGING_ENDURANCE_MILEAGE = 0x2140a6ae
    const val IPK_GRAPH_RANGE_OPTION = 0x2140a6a9
    const val DRIVE_MILEAGE = 0x2740a679             // VERIFIED: area 2 = current trip; area 1 = resettable subtotal (not ODO)
    const val BMSH_BAT_SOE = 0x2140a82b              // state of energy %? (candidate for live battery %)
    const val VCU_V2X_SOC_DTE = 0x2140b00a           // candidate
    const val BMSH_TOTAL_ODOMETER = 0x2140a88c       // candidate ODO
    const val BMSH_PACK_VOLT = 0x2140a837            // pack voltage (for kW display)
    const val BMSH_BAT_CURRENT = 0x2140a836          // pack current (for kW display)
    const val PERF_ODOMETER = 0x11600204
    const val HW_KEY_INPUT = 0x21414505              // this car's HW_KEY_INPUT (from the property dump): [action, keycode, display]
    const val MCU_KEY_CODE_VOICE_CTRL = 0x2140a635   // steering-wheel voice button (read-only listen)
    // steering-wheel media buttons (read-only listen; used to control the in-app browser player)
    const val MCU_KEY_CODE_PLAY_PREVIOUS = 0x2140a642
    const val MCU_KEY_CODE_PLAY_NEXT = 0x2140a643
    const val MCU_KEY_CODE_PLAY_PAUSE = 0x2140a644             // standard Android odometer (km) — car shows 1384

    // ---------------- Blind-spot camera (right turn signal) ----------------
    const val TURN_SIGNAL_STATE = 0x11400408           // standard VHAL: 0 none, 1 right, 2 left
    const val RIGHT_BLIND_AREA_KEY = 0x2140a204        // RIGHT_BLIND_AREA_KEY_SIGNLE (car dump) — right blind-area view switch?
    const val MCU_KEY_CODE_AVM = 0x2140a648            // 360-camera button (read-only listen)
    const val TURN_RIGHT = 1
    // From the car's property dump (user-provided). Read-only.
    const val BODY_TURN_LEFT_STATE = 0x2140209c
    const val BODY_TURN_RIGHT_STATE = 0x2140209d
    const val BODY_TURN_LEFT_SWITCH = 0x214020a5
    const val BODY_TURN_RIGHT_SWITCH = 0x214020a6
    const val BCM_TURN_LEVER_STATUS = 0x2140a205
    const val BCM_HAZARD_STS = 0x2140a632
    // Parking radar (read-only)
    const val PDC_NEAREST_DISTANCE = 0x2140a669          // areas 0x5 / 0x6 (front / rear?)
    const val RADAR_OBSTACLE_DISTANCE = 0x22408010       // per sensor, areas 0x1..0x200
    val RADAR_AREAS = intArrayOf(0x1, 0x2, 0x4, 0x10, 0x20, 0x40, 0x100, 0x200)
    const val RADAR_FRONT_ACTIVE = 0x2140208a
    // 360 view state (read-only for now — to learn what the car writes when it opens the 360 view)
    const val AVM_DISPLAY_SWITCH_FROM = 0x2140a654
    const val AVM_SHOW_MODE = 0x2140a668
    const val TURN_LEFT = 2

    // ---------------- Tires (read-only, from the car's property dump) ----------------
    const val TIRE_PRESSURE = 0x17600309               // standard float kPa, areas FL 0x1, FR 0x2, RL 0x4, RR 0x8
    val TIRE_AREAS = intArrayOf(0x1, 0x2, 0x4, 0x8)
    val TPMS_PRESSURE = intArrayOf(0x2140a456, 0x2140a457, 0x2140a458, 0x2140a459)   // TPMSPRESSURE_FL/FR/RL/RR
    val TPMS_TEMP = intArrayOf(0x2140a460, 0x2140a461, 0x2140a462, 0x2140a463)       // TPMSTEMP_*
    val TPMS_WARN = intArrayOf(0x2140a464, 0x2140a465, 0x2140a466, 0x2140a467)       // TPMSWARN_PRESSURE_*
    val TPMS_LEAK = intArrayOf(0x2140a472, 0x2140a473, 0x2140a474, 0x2140a475)       // TPMSSENSOR_FASTLEAKW_*
    const val TIRE_PRESS_WARN = 0x2140a573             // IPKWARN_TIRE_PRESS_WARN
    val TIRE_KEYS = listOf("FL", "FR", "RL", "RR")

    // ---------------- READ + WRITE later (climate) ----------------
    const val HVAC_POWER_ON = 0x2140102E
    const val HVAC_AC_ON = 0x21401023
    const val ZONED_TEMP_SETPOINT = 0x15600503       // float 16..32, areas 0x1F / 0x2C
    const val ZONED_FAN_SPEED_SETPOINT = 0x15400500  // int 1..7, area 0x4B
    const val HVAC_AUTO_ON = 0x21401027
    const val HVAC_RECIRC_ON = 0x21401026

    // ---------------- Parked gating (read) ----------------
    const val BRAKE_PEDAL = 0x2140800C               // verified: 1 while the brake pedal is pressed (NOT parking brake)
    const val PERF_VEHICLE_SPEED = 0x11600207        // standard Android, float m/s — used for the parked gate
    const val GEAR_SELECTION = 0x2140800F            // verified: N=1, P=4?, D=8 (B also reported 4 — confirm)
    const val GEAR_NEUTRAL = 1
    const val GEAR_REVERSE = 2
    const val GEAR_PARK = 4
    const val GEAR_DRIVE = 8

    // ---------------- WRITE later (not used in phase 1) ----------------
    const val WINDOW_MOVE = 0x13400BC1
    const val LOCK_TRUNK = 0x2140A240
    const val TBOX_AC_POWER_REQ = 0x2140A337
    const val TBOX_AC_TEMP_REQ = 0x2140A338
    const val TBOX_ALL_DOOR_LOCK = 0x2140A325

    const val TEMP_MIN = 16f
    const val TEMP_MAX = 32f
    const val FAN_MIN = 1
    const val FAN_MAX = 8      // verified on car: reaches 8 (config says 7)
    // Temp setpoint, VERIFIED on car: the stored value is a step index, °C = 17 + raw / 2
    // (0 → 17°, 2 → 18°, 4 → 19°, 6 → 20°, … 30 → 32°). Right after a change the car briefly
    // reports the °C value itself (18, 19, 20…) — so only a stable polled value is shown.
    const val TEMP_C_MIN = 17f
    const val TEMP_C_MAX = 32f
    fun tempRawToC(raw: Float): Float = TEMP_C_MIN + raw / 2f
    fun tempCToRaw(c: Float): Float = (c - TEMP_C_MIN) * 2f

    /**
     * What phase 1 reads. `areas = null` means "use the areas the car reports in the
     * property config, or 0 if none". If a listed area fails, CarBridge also tries the
     * config's areas and shows which one worked in the Diagnostics panel.
     */
    val READ_SPECS: List<PropSpec> = listOf(
        PropSpec("battery", EV_BATTERY_LEVEL, intArrayOf(AREA_GLOBAL), "EV battery level (raw)"),
        PropSpec("batteryCapacity", INFO_EV_BATTERY_CAPACITY, intArrayOf(AREA_GLOBAL), "EV battery capacity"),
        PropSpec("range", RANGE_REMAINING, intArrayOf(AREA_GLOBAL), "Range km"),
        PropSpec("outsideTemp", ENV_OUTSIDE_TEMPERATURE, intArrayOf(AREA_GLOBAL), "Outside temp (standard)"),
        PropSpec("ambient", AC_AMBIENT_TEMP, intArrayOf(AREA_GLOBAL), "? AC_AMBIENT_TEMP"),
        PropSpec("ambientInvalid", AC_AMBIENT_TEMP_INVALID, intArrayOf(AREA_GLOBAL), "? AC_AMBIENT_TEMP_INVALID"),
        PropSpec("inOutTemp", HVAC_IN_OUT_TEMP, intArrayOf(AREA_GLOBAL), "? HVAC_IN_OUT_TEMP"),
        PropSpec("doorLockState", DOOR_LOCK_STATE, intArrayOf(AREA_GLOBAL), "Door lock state"),
        PropSpec("doorLock", DOOR_LOCK, null, "Door lock (per door)"),
        PropSpec("windowPos", WINDOW_POS, WINDOW_AREAS, "Window position"),
        PropSpec("hvacPower", HVAC_POWER_ON, intArrayOf(AREA_HVAC_ALL), "HVAC power"),
        PropSpec("acOn", HVAC_AC_ON, intArrayOf(AREA_HVAC_ALL), "A/C compressor"),
        PropSpec("tempSet", ZONED_TEMP_SETPOINT, intArrayOf(AREA_TEMP_LEFT, AREA_TEMP_RIGHT, AREA_SEAT_ROW1_LEFT, AREA_SEAT_ROW1_RIGHT), "Set temp"),
        PropSpec("fan", ZONED_FAN_SPEED_SETPOINT, intArrayOf(AREA_HVAC_ALL), "Fan speed"),
        PropSpec("recirc", HVAC_RECIRC_ON, intArrayOf(AREA_HVAC_ALL), "Recirculation"),
        PropSpec("socPct", ED_EV_BATTERY_PERCENTAGE, intArrayOf(AREA_GLOBAL), "? ED_EV_BATTERY_PERCENTAGE"),
        PropSpec("socBms", BMSH_TBOX_SOC_HOP2, intArrayOf(AREA_GLOBAL), "? BMSH_TBOX_SOC_HOP2"),
        PropSpec("dte", VCU_BATTERY_ELECTRIC_DTE, intArrayOf(AREA_GLOBAL), "? VCU_BATTERY_ELECTRIC_DTE"),
        PropSpec("evRemaining", EV_REMAINING, intArrayOf(AREA_GLOBAL), "? EV_REMAINING"),
        PropSpec("pureElecMileage", PURE_ELECTRIC_MILEAGE, intArrayOf(AREA_GLOBAL), "? PURE_ELECTRIC_MILEAGE"),
        PropSpec("apTotalRemaining", AP_TOTAL_MIL_REMAINING, intArrayOf(AREA_GLOBAL), "? AP_TOTAL_MIL_REMAINING"),
        PropSpec("chgEndurance", IPK_CHARGING_ENDURANCE_MILEAGE, intArrayOf(AREA_GLOBAL), "? IPK_CHARGING_ENDURANCE_MILEAGE"),
        PropSpec("rangeOption", IPK_GRAPH_RANGE_OPTION, intArrayOf(AREA_GLOBAL), "? IPK_GRAPH_RANGE_OPTION (std/dyn?)"),
        PropSpec("driveMileage", DRIVE_MILEAGE, intArrayOf(1, 2), "DRIVE_MILEAGE (1=subtotal, 2=trip)"),
        PropSpec("odo", PERF_ODOMETER, intArrayOf(AREA_GLOBAL), "? PERF_ODOMETER"),
        PropSpec("hwKey", HW_KEY_INPUT, intArrayOf(AREA_GLOBAL), "HW_KEY_INPUT (steering keys)"),
        PropSpec("voiceKey", MCU_KEY_CODE_VOICE_CTRL, intArrayOf(AREA_GLOBAL), "MCU_KEY_CODE_VOICE_CTRL (voice button)"),
        PropSpec("keyPrev", MCU_KEY_CODE_PLAY_PREVIOUS, intArrayOf(AREA_GLOBAL), "MCU_KEY_CODE_PLAY_PREVIOUS"),
        PropSpec("keyNext", MCU_KEY_CODE_PLAY_NEXT, intArrayOf(AREA_GLOBAL), "MCU_KEY_CODE_PLAY_NEXT"),
        PropSpec("keyPlayPause", MCU_KEY_CODE_PLAY_PAUSE, intArrayOf(AREA_GLOBAL), "MCU_KEY_CODE_PLAY_PAUSE"),
        PropSpec("bmsOdo", BMSH_TOTAL_ODOMETER, intArrayOf(AREA_GLOBAL), "? BMSH_TOTAL_ODOMETER"),
        PropSpec("soe", BMSH_BAT_SOE, intArrayOf(AREA_GLOBAL), "? BMSH_BAT_SOE"),
        PropSpec("v2xSoc", VCU_V2X_SOC_DTE, intArrayOf(AREA_GLOBAL), "? VCU_V2X_SOC_DTE"),
        PropSpec("packVolt", BMSH_PACK_VOLT, intArrayOf(AREA_GLOBAL), "? BMSH_PACK_VOLT"),
        PropSpec("packCurrent", BMSH_BAT_CURRENT, intArrayOf(AREA_GLOBAL), "? BMSH_BAT_CURRENT"),
        PropSpec("brakePedal", BRAKE_PEDAL, intArrayOf(AREA_GLOBAL), "Brake pedal"),
        PropSpec("speed", PERF_VEHICLE_SPEED, intArrayOf(AREA_GLOBAL), "Vehicle speed (m/s)"),
        PropSpec("gear", GEAR_SELECTION, intArrayOf(AREA_GLOBAL), "Gear"),
        PropSpec("turnSignal", TURN_SIGNAL_STATE, intArrayOf(AREA_GLOBAL), "TURN_SIGNAL_STATE (1=right, 2=left)"),
        PropSpec("rightBlind", RIGHT_BLIND_AREA_KEY, intArrayOf(AREA_GLOBAL), "? RIGHT_BLIND_AREA_KEY_SIGNLE"),
        PropSpec("avmKey", MCU_KEY_CODE_AVM, intArrayOf(AREA_GLOBAL), "MCU_KEY_CODE_AVM (360 button)"),
        PropSpec("turnL", BODY_TURN_LEFT_STATE, intArrayOf(AREA_GLOBAL), "BODY_TURN_LEFT_SIGNAL_STATE"),
        PropSpec("turnR", BODY_TURN_RIGHT_STATE, intArrayOf(AREA_GLOBAL), "BODY_TURN_RIGHT_SIGNAL_STATE"),
        PropSpec("turnLSw", BODY_TURN_LEFT_SWITCH, intArrayOf(AREA_GLOBAL), "BODY_TURN_LEFT_SIGNAL_SWITCH"),
        PropSpec("turnRSw", BODY_TURN_RIGHT_SWITCH, intArrayOf(AREA_GLOBAL), "BODY_TURN_RIGHT_SIGNAL_SWITCH"),
        PropSpec("turnLever", BCM_TURN_LEVER_STATUS, intArrayOf(AREA_GLOBAL), "BCM_TURN_LEVER_STATUS"),
        PropSpec("hazard", BCM_HAZARD_STS, intArrayOf(AREA_GLOBAL), "BCM_HazardSts"),
        PropSpec("pdcNearest", PDC_NEAREST_DISTANCE, intArrayOf(0x5, 0x6), "PDC_NEAREST_DISTANCE (5/6)"),
        PropSpec("radarDist", RADAR_OBSTACLE_DISTANCE, RADAR_AREAS, "DRIVE_RADAR_OBSTACLE_DISTANCE_INFO"),
        PropSpec("radarFront", RADAR_FRONT_ACTIVE, intArrayOf(AREA_GLOBAL), "DRIVE_RADAR_FRONT_ACTIVE_ON"),
        PropSpec("avmFrom", AVM_DISPLAY_SWITCH_FROM, intArrayOf(AREA_GLOBAL), "AVM_DISPLAY_SWITCH_FROM"),
        PropSpec("avmMode", AVM_SHOW_MODE, intArrayOf(AREA_GLOBAL), "INFO_ID_AVM_SHOW_MODE"),
        PropSpec("tirePressure", TIRE_PRESSURE, TIRE_AREAS, "TIRE_PRESSURE (kPa, FL/FR/RL/RR)"),
        PropSpec("tireWarn", TIRE_PRESS_WARN, intArrayOf(AREA_GLOBAL), "IPKWARN_TIRE_PRESS_WARN"),
        PropSpec("tireState", 0x2140800d, intArrayOf(AREA_GLOBAL), "BODY_TIRE_PRESSURE_STATE"),
        PropSpec("itpmsWarn", 0x2740a827, TIRE_AREAS, "ITPMS_TYRE_WARN (indirect, FL/FR/RL/RR)"),
        PropSpec("itpmsStatus", 0x2140a80b, intArrayOf(AREA_GLOBAL), "ITPMS_REQUEST_STATUS"),
        PropSpec("tpmsSystem", 0x2140a482, intArrayOf(AREA_GLOBAL), "TPMSSENSOR_SYSTEM_STATUS"),
    ) + TIRE_KEYS.indices.flatMap { i ->
        val k = TIRE_KEYS[i]
        listOf(
            PropSpec("tpmsP$k", TPMS_PRESSURE[i], intArrayOf(AREA_GLOBAL), "TPMSPRESSURE_$k"),
            PropSpec("tpmsT$k", TPMS_TEMP[i], intArrayOf(AREA_GLOBAL), "TPMSTEMP_$k"),
            PropSpec("tpmsW$k", TPMS_WARN[i], intArrayOf(AREA_GLOBAL), "TPMSWARN_PRESSURE_$k"),
            PropSpec("tpmsL$k", TPMS_LEAK[i], intArrayOf(AREA_GLOBAL), "TPMSSENSOR_FASTLEAKW_$k"),
        )
    }

    /** Whitelist. CarBridge throws if asked for anything else. */
    val ALLOWED_IDS: Set<Int> = READ_SPECS.map { it.id }.toSet() + setOf(
        WINDOW_MOVE, LOCK_TRUNK, TBOX_AC_POWER_REQ, TBOX_AC_TEMP_REQ, TBOX_ALL_DOOR_LOCK,
    )

    /** The only properties the app may ever write (phase 2: climate + windows). */
    val WRITE_IDS: Set<Int> = setOf(
        HVAC_AC_ON, HVAC_RECIRC_ON, HVAC_POWER_ON, TBOX_AC_POWER_REQ,
        ZONED_FAN_SPEED_SETPOINT, ZONED_TEMP_SETPOINT,
        WINDOW_MOVE, WINDOW_POS,
        // parked-only (gated in VehicleRepository.isParked)
        DOOR_LOCK, TBOX_ALL_DOOR_LOCK, LOCK_TRUNK,
        // blind-spot view: only from the user's explicit choice in the camera setup screen
        RIGHT_BLIND_AREA_KEY,
        // traffic-jam 360 view: simulated 360-button press, only if chosen in the setup screen
        MCU_KEY_CODE_AVM,
    )

    /** Value type is encoded in bits 16..23 of a VHAL property ID. */
    fun valueClass(propId: Int): Class<*> = when (propId and 0x00FF0000) {
        0x00100000 -> String::class.java
        0x00200000 -> java.lang.Boolean::class.java
        0x00400000 -> java.lang.Integer::class.java
        0x00410000 -> Array<Int>::class.java
        0x00500000 -> java.lang.Long::class.java
        0x00510000 -> Array<Long>::class.java
        0x00600000 -> java.lang.Float::class.java
        0x00610000 -> Array<Float>::class.java
        else -> Any::class.java
    }

    fun hex(v: Int): String = "0x" + Integer.toHexString(v).uppercase()
}

class PropSpec(
    val key: String,
    val id: Int,
    val areas: IntArray?,
    val label: String,
)
