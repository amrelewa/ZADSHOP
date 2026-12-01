package com.zad.ex2voice.ai

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.anthropic.client.AnthropicClient
import com.anthropic.client.okhttp.AnthropicOkHttpClient
import com.anthropic.core.JsonValue
import com.anthropic.models.messages.ContentBlockParam
import com.anthropic.models.messages.Message
import com.anthropic.models.messages.MessageCreateParams
import com.anthropic.models.messages.MessageParam
import com.anthropic.models.messages.OutputConfig
import com.anthropic.models.messages.StopReason
import com.anthropic.models.messages.Tool
import com.anthropic.models.messages.ToolResultBlockParam
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.text.SimpleDateFormat
import java.time.Duration
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors

/**
 * Conversational assistant backed by Claude (Messages API + a tool loop that runs on the
 * head unit, so car controls happen locally). Remembers places (e.g. the office) and the
 * day's tasks on the device only.
 */
class AssistantService(context: Context, private val actions: Actions) {

    /** Things the assistant can do in the car. Called on a background thread. */
    interface Actions {
        fun status(): String
        fun climate(power: Boolean?, ac: Boolean?, tempC: Float?, fan: Int?, recirc: Boolean?): String
        fun windows(which: String, percent: Int): String
        fun wifi(on: Boolean): String
        fun playMedia(query: String, site: String): String
        fun navigate(lat: Double, lon: Double, label: String): String
        fun location(): Pair<Double, Double>?
        fun weather(): String
        fun english(): Boolean
    }

    private val prefs = context.applicationContext.getSharedPreferences("ex2ai", Context.MODE_PRIVATE)
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()

    private var client: AnthropicClient? = null
    private var clientKey: String? = null

    private val history = mutableListOf<MessageParam>()
    private var lastTurnAt = 0L
    @Volatile var busy = false
        private set
    /** True when Claude's last reply was a question, so the next utterance goes straight to it. */
    @Volatile var awaitingAnswer = false
        private set

    var apiKey: String
        get() = prefs.getString("key", "") ?: ""
        set(v) { prefs.edit().putString("key", v.trim()).apply() }

    val ready: Boolean get() = apiKey.startsWith("sk-")

    // ------------------------------------------------------------------ public API

    /** Send what the driver said; [onReply] gets the text to speak (main thread). */
    fun ask(userText: String, onReply: (String) -> Unit) = run(userText, onReply)

    /** First start of the day: greet, weather, tasks, and the route to the office. */
    fun maybeMorningBriefing(onReply: (String) -> Unit): Boolean {
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        if (!ready || prefs.getString("briefed", "") == today) return false
        prefs.edit().putString("briefed", today).apply()
        run("[EVENT] The driver just got in and started the car (first drive today). Greet them warmly for " +
            "the time of day, tell them the weather in one sentence, mention today's open tasks if any, then " +
            "help with the commute: if the office address is not saved yet, ask for it (and say you'll remember it); " +
            "if it is saved, ask whether they're heading to the office and, if so, compare routes with get_route.", onReply)
        return true
    }

    fun resetConversation() { worker.execute { history.clear(); awaitingAnswer = false } }

    // ------------------------------------------------------------------ conversation loop

    private fun run(userText: String, onReply: (String) -> Unit) {
        busy = true
        worker.execute {
            val reply = try { converse(userText) } catch (t: Throwable) {
                Log.w(TAG, "assistant", t)
                // Drop the half-finished turn so the next request starts clean.
                history.clear()
                errorText(t)
            }
            awaitingAnswer = reply.trimEnd().let { it.endsWith("?") || it.endsWith("؟") }
            busy = false
            main.post { onReply(reply) }
        }
    }

    private fun converse(userText: String): String {
        val now = System.currentTimeMillis()
        if (now - lastTurnAt > 10 * 60_000L) history.clear()   // new conversation after 10 min idle
        lastTurnAt = now
        trimHistory()
        history += MessageParam.ofUser("[context] ${context()}\n\n$userText")

        val c = client()
        repeat(MAX_STEPS) {
            val params = MessageCreateParams.builder()
                .model(MODEL)
                .maxTokens(4096L)
                .system(systemPrompt())
                .outputConfig(OutputConfig.builder().effort(OutputConfig.Effort.LOW).build())
                .apply { TOOLS.forEach { addTool(it) } }
                .messages(history.toList())
                .build()
            val msg: Message = c.messages().create(params)
            history += msg.toParam()
            val stop = msg.stopReason().orElse(null)
            if (stop == StopReason.REFUSAL) {
                history.clear()
                return if (actions.english()) "Sorry, I can't help with that one." else "معلش، مش هقدر أساعد في دي."
            }
            val uses = msg.content().mapNotNull { it.toolUse().orElse(null) }
            if (stop != StopReason.TOOL_USE || uses.isEmpty()) {
                return msg.content().mapNotNull { it.text().orElse(null)?.text() }.joinToString(" ").trim()
                    .ifEmpty { if (actions.english()) "Done." else "تمام." }
            }
            val results = uses.map { u ->
                val (out, isErr) = try {
                    @Suppress("UNCHECKED_CAST")
                    val input = (u._input().convert(Map::class.java) as? Map<String, Any?>) ?: emptyMap()
                    runTool(u.name(), input) to false
                } catch (t: Throwable) {
                    Log.w(TAG, "tool ${u.name()}", t)
                    "error: ${t.message ?: t.javaClass.simpleName}" to true
                }
                ContentBlockParam.ofToolResult(ToolResultBlockParam.builder()
                    .toolUseId(u.id()).content(out).isError(isErr).build())
            }
            history += MessageParam.ofUserOfContentBlockParams(results)
        }
        return if (actions.english()) "Sorry, that took too many steps." else "معلش، الموضوع ده طوّل مني."
    }

    /** Keep the conversation short, cutting only at a plain user turn so tool pairs stay intact. */
    private fun trimHistory() {
        if (history.size <= 24) return
        var cut = history.size - 16
        while (cut < history.size) {
            val m = history[cut]
            val plainUser = m.user().map { u -> u.content().isString() }.orElse(false)
            if (plainUser) break
            cut++
        }
        if (cut >= history.size) history.clear() else repeat(cut) { history.removeAt(0) }
    }

    private fun client(): AnthropicClient {
        val key = apiKey
        if (client == null || clientKey != key) {
            client = AnthropicOkHttpClient.builder()
                .apiKey(key)
                .timeout(Duration.ofSeconds(40))
                .maxRetries(1)
                .build()
            clientKey = key
        }
        return client!!
    }

    private fun errorText(t: Throwable): String {
        val s = (t.javaClass.simpleName + " " + (t.message ?: "")).lowercase()
        val en = actions.english()
        return when {
            "unauthorized" in s || "401" in s || "authentication" in s ->
                if (en) "The Claude API key looks wrong. Check it from the settings menu." else "مفتاح Claude شكله غلط. راجعه من الإعدادات."
            "unknownhost" in s || "connect" in s || "timeout" in s || "io" == s.trim() ->
                if (en) "I can't reach the internet right now." else "مش قادر أوصل للإنترنت دلوقتي."
            "429" in s || "ratelimit" in s || "overloaded" in s || "529" in s ->
                if (en) "The assistant is busy, try again in a moment." else "المساعد مشغول، جرّب كمان شوية."
            else -> if (en) "Something went wrong with the assistant." else "حصلت مشكلة في المساعد."
        }
    }

    // ------------------------------------------------------------------ prompt + context

    private fun systemPrompt(): String {
        val lang = if (actions.english())
            "Reply in short, natural spoken English."
        else
            "Reply in Egyptian Arabic (عامية مصرية), short and natural, as if talking out loud."
        return """
You are the voice assistant inside the driver's Geely EX2 electric car, shown on screen as a friendly avatar.
Everything you write is read aloud by text-to-speech while the person is driving, so:
- $lang
- One to three short sentences. No lists, markdown, emojis, URLs or symbols.
- Numbers as words or plain digits; times like "8:30".
- If you need something from the driver (an address, a choice), end with a single clear question.

You can control the car with tools: climate (power, A/C, temperature 17-32 °C, fan 1-8, recirculation), windows by percent, Wi-Fi, playing music or videos, and starting navigation. Use them directly when asked; confirm in a few words afterwards. If a tool returns an error, say so briefly.

Memory: you have saved places (e.g. "office", "home") and a task list stored in the car. When the driver tells you an address for a place, save it with save_place right away (it gets geocoded; if it fails, ask for a clearer address such as area and city). When they mention something to do today, add it with add_task. Mark tasks done when they say so.

Routes: get_route compares up to three driving routes with typical durations from open map data — it has NO live traffic, so say "usually" and don't invent traffic. Name the main road of each route so the driver can pick, recommend the fastest, and offer to start navigation.

Safety: never suggest watching video while driving, and keep the driver's attention on the road.
""".trim()
    }

    private fun context(): String {
        val now = SimpleDateFormat("EEEE d MMMM yyyy, HH:mm", Locale.US).format(Date())
        val places = places()
        val placeText = if (places.length() == 0) "none saved" else
            (0 until places.length()).joinToString("; ") { i ->
                val p = places.getJSONObject(i); "${p.getString("name")}: ${p.getString("address")}"
            }
        val open = tasks().let { a -> (0 until a.length()).map { a.getJSONObject(it) }.filter { !it.optBoolean("done") } }
        val taskText = if (open.isEmpty()) "none" else open.joinToString("; ") { "#${it.getInt("id")} ${it.getString("text")}" +
            (it.optString("when").takeIf { w -> w.isNotBlank() }?.let { w -> " ($w)" } ?: "") }
        return "time: $now | weather: ${actions.weather()} | car: ${actions.status()} | saved places: $placeText | open tasks: $taskText"
    }

    // ------------------------------------------------------------------ tools

    private fun runTool(name: String, i: Map<String, Any?>): String = when (name) {
        "car_status" -> actions.status()
        "set_climate" -> actions.climate(
            power = i["power"] as? Boolean, ac = i["ac"] as? Boolean,
            tempC = (i["temperature_c"] as? Number)?.toFloat(),
            fan = (i["fan"] as? Number)?.toInt(), recirc = i["recirculation"] as? Boolean)
        "set_windows" -> actions.windows(i["which"] as? String ?: "all",
            ((i["percent_open"] as? Number)?.toInt() ?: 0).coerceIn(0, 100))
        "set_wifi" -> actions.wifi(i["on"] as? Boolean ?: true)
        "play_media" -> actions.playMedia(i["query"] as? String ?: "", i["site"] as? String ?: "youtube")
        "save_place" -> savePlace(str(i, "name").lowercase(Locale.US), str(i, "address"))
        "get_route" -> route(str(i, "destination"))
        "start_navigation" -> {
            val p = findPlace(str(i, "destination")) ?: geocode(str(i, "destination"))
                ?: throw IllegalArgumentException("couldn't find that place")
            actions.navigate(p.first, p.second, str(i, "destination"))
        }
        "add_task" -> addTask(str(i, "text"), i["when"] as? String)
        "complete_task" -> completeTask((i["id"] as? Number)?.toInt() ?: -1)
        "list_tasks" -> tasks().toString()
        else -> throw IllegalArgumentException("unknown tool $name")
    }

    private fun str(i: Map<String, Any?>, k: String): String =
        (i[k] as? String)?.trim()?.takeIf { it.isNotEmpty() } ?: throw IllegalArgumentException("missing $k")

    // places -------------------------------------------------------------

    private fun places(): JSONArray = try { JSONArray(prefs.getString("places", "[]")) } catch (_: Throwable) { JSONArray() }

    private fun savePlace(name: String, address: String): String {
        val geo = geocode(address) ?: return "error: could not find \"$address\" on the map; ask for a clearer address (area, city)"
        val arr = places()
        val out = JSONArray()
        for (k in 0 until arr.length()) if (arr.getJSONObject(k).getString("name") != name) out.put(arr.getJSONObject(k))
        out.put(JSONObject().put("name", name).put("address", address).put("lat", geo.first).put("lon", geo.second)
            .put("found", geo.third))
        prefs.edit().putString("places", out.toString()).apply()
        return "saved $name -> ${geo.third}"
    }

    private fun findPlace(name: String): Triple<Double, Double, String>? {
        val arr = places()
        val n = name.lowercase(Locale.US)
        for (k in 0 until arr.length()) {
            val p = arr.getJSONObject(k)
            if (p.getString("name") == n || n.contains(p.getString("name")))
                return Triple(p.getDouble("lat"), p.getDouble("lon"), p.getString("address"))
        }
        return null
    }

    // tasks --------------------------------------------------------------

    private fun tasks(): JSONArray = try { JSONArray(prefs.getString("tasks", "[]")) } catch (_: Throwable) { JSONArray() }

    private fun addTask(text: String, whenText: String?): String {
        val arr = tasks()
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        // Drop tasks finished on earlier days so the list stays short.
        val kept = JSONArray()
        for (k in 0 until arr.length()) {
            val t = arr.getJSONObject(k)
            if (!(t.optBoolean("done") && t.optString("day") != today)) kept.put(t)
        }
        val id = (prefs.getInt("taskId", 0) + 1).also { prefs.edit().putInt("taskId", it).apply() }
        kept.put(JSONObject().put("id", id).put("text", text).put("when", whenText ?: "").put("day", today).put("done", false))
        prefs.edit().putString("tasks", kept.toString()).apply()
        return "added task #$id"
    }

    private fun completeTask(id: Int): String {
        val arr = tasks()
        for (k in 0 until arr.length()) {
            val t = arr.getJSONObject(k)
            if (t.getInt("id") == id) {
                t.put("done", true)
                prefs.edit().putString("tasks", arr.toString()).apply()
                return "task #$id done"
            }
        }
        return "error: no task #$id"
    }

    // maps ---------------------------------------------------------------

    private fun http(url: String): String {
        val c = URL(url).openConnection() as HttpURLConnection
        c.connectTimeout = 10_000
        c.readTimeout = 15_000
        c.setRequestProperty("User-Agent", "EX2Voice/1.0 (car assistant)")
        c.setRequestProperty("Accept-Language", if (actions.english()) "en" else "ar,en")
        return c.inputStream.bufferedReader().use { it.readText() }
    }

    /** OpenStreetMap Nominatim, biased to around the car's position. */
    private fun geocode(query: String): Triple<Double, Double, String>? {
        val q = URLEncoder.encode(query, "UTF-8")
        val bias = actions.location()?.let { (la, lo) ->
            String.format(Locale.US, "&viewbox=%.3f,%.3f,%.3f,%.3f", lo - 1.0, la + 1.0, lo + 1.0, la - 1.0)
        } ?: ""
        val arr = JSONArray(http("https://nominatim.openstreetmap.org/search?format=json&limit=1&q=$q$bias"))
        if (arr.length() == 0) return null
        val o = arr.getJSONObject(0)
        return Triple(o.getString("lat").toDouble(), o.getString("lon").toDouble(), o.optString("display_name", query))
    }

    /** Free OSRM demo server: up to 3 alternatives with typical (not live) durations. */
    private fun route(destination: String): String {
        val dest = findPlace(destination) ?: geocode(destination)
            ?: return "error: couldn't find \"$destination\"; if it's a saved place name, ask the driver for its address"
        val from = actions.location() ?: return "error: the car's current location is unknown"
        val url = String.format(Locale.US,
            "https://router.project-osrm.org/route/v1/driving/%.6f,%.6f;%.6f,%.6f?alternatives=3&steps=true&overview=false",
            from.second, from.first, dest.second, dest.first)
        val routes = JSONObject(http(url)).getJSONArray("routes")
        if (routes.length() == 0) return "error: no route found"
        val out = JSONArray()
        for (r in 0 until minOf(3, routes.length())) {
            val route = routes.getJSONObject(r)
            // Longest named roads on this route = what the driver recognises it by.
            val roads = HashMap<String, Double>()
            val legs = route.getJSONArray("legs")
            for (l in 0 until legs.length()) {
                val steps = legs.getJSONObject(l).getJSONArray("steps")
                for (s in 0 until steps.length()) {
                    val st = steps.getJSONObject(s)
                    val n = st.optString("name").ifBlank { st.optString("ref") }
                    if (n.isNotBlank()) roads[n] = (roads[n] ?: 0.0) + st.optDouble("distance", 0.0)
                }
            }
            out.put(JSONObject()
                .put("minutes_typical", Math.round(route.getDouble("duration") / 60.0))
                .put("km", Math.round(route.getDouble("distance") / 100.0) / 10.0)
                .put("main_roads", JSONArray(roads.entries.sortedByDescending { it.value }.take(3).map { it.key })))
        }
        return JSONObject().put("destination", dest.third).put("routes", out)
            .put("note", "typical times, no live traffic").toString()
    }

    companion object {
        private const val TAG = "EX2AI"
        private const val MODEL = "claude-opus-5-5"
        private const val MAX_STEPS = 6

        private fun tool(name: String, desc: String, props: Map<String, Map<String, Any>>, required: List<String> = emptyList()): Tool {
            val p = Tool.InputSchema.Properties.builder()
            props.forEach { (k, v) -> p.putAdditionalProperty(k, JsonValue.from(v)) }
            return Tool.builder().name(name).description(desc)
                .inputSchema(Tool.InputSchema.builder().properties(p.build()).required(required).build())
                .build()
        }

        private val TOOLS: List<Tool> = listOf(
            tool("car_status", "Read battery %, range, speed, gear, climate and window state.", emptyMap()),
            tool("set_climate", "Change the climate control. Send only the fields to change.", mapOf(
                "power" to mapOf("type" to "boolean", "description" to "climate system on/off"),
                "ac" to mapOf("type" to "boolean", "description" to "A/C compressor on/off"),
                "temperature_c" to mapOf("type" to "number", "minimum" to 17, "maximum" to 32),
                "fan" to mapOf("type" to "integer", "minimum" to 1, "maximum" to 8),
                "recirculation" to mapOf("type" to "boolean"))),
            tool("set_windows", "Open or close windows. 0 = closed, 100 = fully open.", mapOf(
                "which" to mapOf("type" to "string", "enum" to listOf("all", "driver", "passenger", "rear")),
                "percent_open" to mapOf("type" to "integer", "minimum" to 0, "maximum" to 100)),
                listOf("which", "percent_open")),
            tool("set_wifi", "Turn the car's Wi-Fi on or off.", mapOf("on" to mapOf("type" to "boolean")), listOf("on")),
            tool("play_media", "Play music, a podcast or a video by search query in the in-car browser.", mapOf(
                "query" to mapOf("type" to "string"),
                "site" to mapOf("type" to "string", "enum" to listOf("youtube", "anghami", "spotify", "soundcloud"))),
                listOf("query")),
            tool("save_place", "Remember an address for a named place such as office or home.", mapOf(
                "name" to mapOf("type" to "string", "description" to "short lowercase name, e.g. office, home, gym"),
                "address" to mapOf("type" to "string", "description" to "address as said, with area and city")),
                listOf("name", "address")),
            tool("get_route", "Compare driving routes from the car to a saved place name or an address.", mapOf(
                "destination" to mapOf("type" to "string")), listOf("destination")),
            tool("start_navigation", "Open turn-by-turn navigation to a saved place or address.", mapOf(
                "destination" to mapOf("type" to "string")), listOf("destination")),
            tool("add_task", "Add a task or reminder for today.", mapOf(
                "text" to mapOf("type" to "string"),
                "when" to mapOf("type" to "string", "description" to "optional time, e.g. 15:00 or after work")),
                listOf("text")),
            tool("complete_task", "Mark a task done by its number.", mapOf("id" to mapOf("type" to "integer")), listOf("id")),
            tool("list_tasks", "List all of today's tasks.", emptyMap()),
        )
    }
}
