package com.zad.ex2voice.car

import android.annotation.SuppressLint
import android.content.Context
import android.location.Location
import android.location.LocationManager
import android.net.ConnectivityManager
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.util.Log
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.Locale

/**
 * Real outside temperature + sky from the internet (the car has no exposed outside-temp sensor:
 * ENV_OUTSIDE_TEMPERATURE is a constant 25).
 *
 * Location: the head unit's GPS / network fix, else an approximate IP-based location.
 * Weather: Open-Meteo (free, no account / key). Only the rounded coordinates are sent.
 * Refreshes every 15 minutes while online.
 */
class WeatherService(context: Context) {

    enum class Sky { CLEAR, CLOUDY, RAIN }

    data class Weather(val tempC: Float, val sky: Sky, val isDay: Boolean, val timeMs: Long)

    private val ctx = context.applicationContext
    private val thread = HandlerThread("weather").apply { start() }
    private val handler = Handler(thread.looper)
    private val main = Handler(Looper.getMainLooper())

    @Volatile var current: Weather? = null
        private set
    @Volatile var status: String = "weather: waiting"
        private set
    var onUpdate: (() -> Unit)? = null

    private val refresh = object : Runnable {
        override fun run() {
            fetch()
            handler.postDelayed(this, if (current == null) 60_000L else 15 * 60_000L)
        }
    }

    fun start() { handler.post(refresh) }

    fun stop() {
        handler.removeCallbacksAndMessages(null)
        thread.quitSafely()
    }

    private fun online(): Boolean = try {
        @Suppress("DEPRECATION")
        (ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager).activeNetworkInfo?.isConnected == true
    } catch (_: Throwable) { false }

    @SuppressLint("MissingPermission")
    private fun deviceLocation(): Location? = try {
        val lm = ctx.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        lm.getProviders(true).mapNotNull { p -> try { lm.getLastKnownLocation(p) } catch (_: Throwable) { null } }
            .maxByOrNull { it.time }
    } catch (_: Throwable) { null }

    private fun get(url: String): String {
        val c = URL(url).openConnection() as HttpURLConnection
        c.connectTimeout = 10_000
        c.readTimeout = 10_000
        c.setRequestProperty("User-Agent", "EX2Voice")
        return c.inputStream.bufferedReader().use { it.readText() }
    }

    /** Approximate location from the public IP when the head unit has no fix. */
    private fun ipLocation(): Pair<Double, Double>? = try {
        val j = JSONObject(get("https://ipwho.is/"))
        if (j.optBoolean("success", false)) j.getDouble("latitude") to j.getDouble("longitude") else null
    } catch (_: Throwable) { null }

    /** Best current position (GPS, else approximate from IP). Call off the main thread. */
    fun locate(): Pair<Double, Double>? =
        deviceLocation()?.let { it.latitude to it.longitude } ?: ipLocation()

    private fun fetch() {
        if (!online()) { status = "weather: offline"; return }
        try {
            val loc = deviceLocation()
            val (lat, lon, src) = if (loc != null) Triple(loc.latitude, loc.longitude, "gps")
                else ipLocation()?.let { Triple(it.first, it.second, "ip") } ?: run { status = "weather: no location"; return }
            // ~1 km precision is plenty for weather and keeps the exact position private.
            val url = String.format(Locale.US,
                "https://api.open-meteo.com/v1/forecast?latitude=%.2f&longitude=%.2f&current=temperature_2m,weather_code,is_day",
                lat, lon)
            val cur = JSONObject(get(url)).getJSONObject("current")
            val code = cur.optInt("weather_code", 0)
            val sky = when (code) {
                0, 1 -> Sky.CLEAR
                in 51..67, in 80..82, in 95..99 -> Sky.RAIN
                else -> Sky.CLOUDY        // 2-3 clouds, 45/48 fog, 71-77/85-86 snow
            }
            current = Weather(cur.getDouble("temperature_2m").toFloat(), sky, cur.optInt("is_day", 1) == 1, System.currentTimeMillis())
            status = "weather: ${current!!.tempC}° $sky ($src)"
            main.post { onUpdate?.invoke() }
        } catch (t: Throwable) {
            Log.w("EX2Weather", "fetch: $t")
            status = "weather: ${t.javaClass.simpleName}"
        }
    }
}
