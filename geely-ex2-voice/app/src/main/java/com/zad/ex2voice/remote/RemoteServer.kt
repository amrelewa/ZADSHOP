package com.zad.ex2voice.remote

import android.content.Context
import android.util.Log
import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.net.Inet4Address
import java.net.NetworkInterface
import java.net.ServerSocket
import java.net.Socket
import java.net.URLDecoder
import java.security.MessageDigest
import java.security.SecureRandom
import kotlin.concurrent.thread

/**
 * Small HTTP server on the local network so a phone (on the same Wi‑Fi / hotspot) can open
 * the control page. Every /api/ call needs the pairing key (query k= or header X-Key).
 */
class RemoteServer(private val ctx: Context, private val api: Api) {

    interface Api {
        /** Returns (status code, JSON body). Called on a worker thread. */
        fun handle(method: String, path: String, body: String): Pair<Int, String>
    }

    private var server: ServerSocket? = null
    @Volatile var running = false
        private set
    @Volatile var lastClient: String = "-"
        private set

    val prefs get() = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    val token: String
        get() = prefs.getString("token", null) ?: newToken()

    fun newToken(): String {
        val b = ByteArray(12).also { SecureRandom().nextBytes(it) }
        val t = b.joinToString("") { "%02x".format(it) }
        prefs.edit().putString("token", t).apply()
        return t
    }

    fun start() {
        if (running) return
        running = true
        thread(name = "remote-http", isDaemon = true) {
            try {
                val ss = ServerSocket(PORT).also { server = it }
                while (running) {
                    val s = try { ss.accept() } catch (_: Throwable) { break }
                    thread(isDaemon = true) { serve(s) }
                }
            } catch (t: Throwable) {
                Log.w(TAG, "server: $t")
            } finally {
                running = false
            }
        }
    }

    fun stop() {
        running = false
        try { server?.close() } catch (_: Throwable) {}
        server = null
    }

    private fun serve(s: Socket) {
        s.use { sock ->
            try {
                sock.soTimeout = 70_000
                val inp = BufferedInputStream(sock.getInputStream())
                val head = readHead(inp) ?: return
                val lines = head.split("\r\n")
                val parts = lines[0].split(" ")
                if (parts.size < 2) return
                val method = parts[0]
                val full = parts[1]
                val path = full.substringBefore('?')
                val query = full.substringAfter('?', "").split('&').filter { '=' in it }
                    .associate { URLDecoder.decode(it.substringBefore('='), "UTF-8") to URLDecoder.decode(it.substringAfter('='), "UTF-8") }
                val headers = lines.drop(1).filter { ':' in it }
                    .associate { it.substringBefore(':').trim().lowercase() to it.substringAfter(':').trim() }
                val len = headers["content-length"]?.toIntOrNull()?.coerceIn(0, 64_000) ?: 0
                val body = ByteArray(len).also { var r = 0; while (r < len) { val n = inp.read(it, r, len - r); if (n < 0) break; r += n } }
                    .toString(Charsets.UTF_8)
                lastClient = sock.inetAddress.hostAddress ?: "?"

                if (path == "/" || path == "/index.html") {
                    val html = ctx.assets.open("remote/index.html").readBytes()
                    respond(sock, 200, "text/html; charset=utf-8", html)
                    return
                }
                if (path == "/manifest.json") {
                    respond(sock, 200, "application/manifest+json", ctx.assets.open("remote/manifest.json").readBytes())
                    return
                }
                if (!path.startsWith("/api/")) { respond(sock, 404, "text/plain", "not found".toByteArray()); return }
                val key = headers["x-key"] ?: query["k"] ?: ""
                if (!MessageDigest.isEqual(key.toByteArray(), token.toByteArray())) {
                    respond(sock, 401, "application/json", """{"error":"bad key"}""".toByteArray()); return
                }
                val (code, json) = try { api.handle(method, path.removePrefix("/api"), body) }
                    catch (t: Throwable) { 500 to """{"error":${org.json.JSONObject.quote(t.toString())}}""" }
                respond(sock, code, "application/json; charset=utf-8", json.toByteArray())
            } catch (t: Throwable) {
                Log.w(TAG, "serve: $t")
            }
        }
    }

    private fun readHead(inp: BufferedInputStream): String? {
        val out = ByteArrayOutputStream()
        var last4 = 0
        while (out.size() < 16_000) {
            val b = inp.read()
            if (b < 0) return null
            out.write(b)
            last4 = (last4 shl 8) or b
            if (last4 == 0x0d0a0d0a) return out.toString("UTF-8")
        }
        return null
    }

    private fun respond(s: Socket, code: Int, type: String, body: ByteArray) {
        val msg = when (code) { 200 -> "OK"; 401 -> "Unauthorized"; 404 -> "Not Found"; 403 -> "Forbidden"; else -> "Error" }
        val head = "HTTP/1.1 $code $msg\r\nContent-Type: $type\r\nContent-Length: ${body.size}\r\n" +
            "Cache-Control: no-store\r\nConnection: close\r\n\r\n"
        s.getOutputStream().apply { write(head.toByteArray()); write(body); flush() }
    }

    companion object {
        private const val TAG = "EX2Remote"
        const val PREFS = "ex2remote"
        const val PORT = 8765

        /** Local IPv4 addresses (Wi‑Fi client, hotspot, …) the phone can reach. */
        fun addresses(): List<Pair<String, String>> = try {
            NetworkInterface.getNetworkInterfaces().toList().filter { it.isUp && !it.isLoopback }.flatMap { ni ->
                ni.inetAddresses.toList().filterIsInstance<Inet4Address>().map { ni.name to (it.hostAddress ?: "") }
            }.sortedBy { (n, _) -> if (n.startsWith("wlan") || n.startsWith("ap") || n.startsWith("swlan")) 0 else 1 }
        } catch (_: Throwable) { emptyList() }
    }
}
