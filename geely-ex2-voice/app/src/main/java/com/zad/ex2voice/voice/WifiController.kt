package com.zad.ex2voice.voice

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.wifi.ScanResult
import android.net.wifi.WifiConfiguration
import android.net.wifi.WifiManager
import android.util.Log

/**
 * Wi-Fi on/off, scan and connect via WifiManager (works on Android 9 for a system-uid app).
 */
@Suppress("DEPRECATION")
class WifiController(context: Context) {

    data class Network(val ssid: String, val level: Int, val secured: Boolean, val saved: Boolean)

    private val ctx = context.applicationContext
    private val wm = ctx.getSystemService(Context.WIFI_SERVICE) as WifiManager
    private var receiver: BroadcastReceiver? = null

    /** Called on the main thread whenever scan results or connection state change. */
    var onChanged: (() -> Unit)? = null

    val isEnabled: Boolean get() = try { wm.isWifiEnabled } catch (t: Throwable) { false }

    fun currentSsid(): String? = try {
        val s = wm.connectionInfo?.ssid?.trim('"')
        if (s.isNullOrBlank() || s == "<unknown ssid>") null else s
    } catch (t: Throwable) { null }

    fun setEnabled(on: Boolean): Boolean = try { wm.setWifiEnabled(on) } catch (t: Throwable) {
        Log.w(TAG, "setWifiEnabled: $t"); false
    }

    fun start() {
        if (receiver != null) return
        val r = object : BroadcastReceiver() {
            override fun onReceive(c: Context, i: Intent) { onChanged?.invoke() }
        }
        val f = IntentFilter().apply {
            addAction(WifiManager.SCAN_RESULTS_AVAILABLE_ACTION)
            addAction(WifiManager.NETWORK_STATE_CHANGED_ACTION)
            addAction(WifiManager.WIFI_STATE_CHANGED_ACTION)
        }
        ctx.registerReceiver(r, f)
        receiver = r
    }

    fun stop() {
        receiver?.let { try { ctx.unregisterReceiver(it) } catch (_: Throwable) {} }
        receiver = null
    }

    fun scan(): Boolean = try { wm.startScan() } catch (t: Throwable) { false }

    private fun savedSsids(): Set<String> = try {
        wm.configuredNetworks?.mapNotNull { it.SSID?.trim('"') }?.toSet() ?: emptySet()
    } catch (t: Throwable) { emptySet() }

    /** Strongest first, one entry per SSID. */
    fun networks(): List<Network> {
        val saved = savedSsids()
        val results: List<ScanResult> = try { wm.scanResults ?: emptyList() } catch (t: Throwable) { emptyList() }
        return results.filter { !it.SSID.isNullOrBlank() }
            .groupBy { it.SSID }
            .map { (ssid, list) ->
                val best = list.maxByOrNull { it.level }!!
                Network(
                    ssid,
                    WifiManager.calculateSignalLevel(best.level, 4),
                    best.capabilities.contains("WPA") || best.capabilities.contains("WEP") || best.capabilities.contains("SAE"),
                    ssid in saved,
                )
            }
            .sortedByDescending { it.level }
    }

    /** Find a network by a spoken name (loose, case-insensitive, ignores spaces). */
    fun findByName(name: String): Network? {
        val key = name.lowercase().replace(" ", "")
        return networks().firstOrNull { it.ssid.lowercase().replace(" ", "").contains(key) }
            ?: networks().firstOrNull { key.contains(it.ssid.lowercase().replace(" ", "")) }
    }

    /**
     * Connects to [ssid]. Uses the saved configuration if there is one; otherwise needs
     * [password] for secured networks. Returns false if it could not start connecting.
     */
    fun connect(ssid: String, password: String?): Boolean = try {
        val existing = wm.configuredNetworks?.firstOrNull { it.SSID?.trim('"') == ssid }
        val netId = if (existing != null && password.isNullOrEmpty()) {
            existing.networkId
        } else {
            val conf = WifiConfiguration().apply {
                SSID = "\"$ssid\""
                if (password.isNullOrEmpty()) {
                    allowedKeyManagement.set(WifiConfiguration.KeyMgmt.NONE)
                } else {
                    preSharedKey = "\"$password\""
                    allowedKeyManagement.set(WifiConfiguration.KeyMgmt.WPA_PSK)
                }
            }
            wm.addNetwork(conf)
        }
        if (netId < 0) false else {
            wm.disconnect()
            val ok = wm.enableNetwork(netId, true)
            wm.reconnect()
            ok
        }
    } catch (t: Throwable) {
        Log.w(TAG, "connect: $t"); false
    }

    fun isSaved(ssid: String) = ssid in savedSsids()

    companion object { const val TAG = "EX2Wifi" }
}
