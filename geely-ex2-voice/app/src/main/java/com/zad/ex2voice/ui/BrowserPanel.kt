package com.zad.ex2voice.ui

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.inputmethod.EditorInfo
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView

/**
 * In-app browser (YouTube etc.). Video is covered while the car moves; audio keeps playing.
 *
 * Android refuses WebView in system-uid processes ("not allowed in privileged processes"),
 * so [enableWebViewForSystemUid] creates the WebView provider directly — platform-signed apps
 * may use the hidden API needed for that.
 */
class BrowserPanel(context: Context, private val dp: (Int) -> Int, private val textScale: Float,
                   private val accent: Int, private val onClose: () -> Unit) : FrameLayout(context) {

    private var web: WebView? = null
    private var desktopBtn: TextView? = null
    private var mobileUa: String? = null
    private var desktop = false

    /** Switch between the mobile site and the desktop site (some music sites need desktop). */
    private fun toggleDesktop() {
        val w = web ?: return
        if (mobileUa == null) mobileUa = w.settings.userAgentString
        desktop = !desktop
        w.settings.userAgentString = if (desktop)
            "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
        else mobileUa
        desktopBtn?.background = pill(if (desktop) accent else 0x22FFFFFF)
        w.reload()
    }
    private lateinit var urlBox: EditText
    private val cover: TextView
    var error: String? = null
        private set

    init {
        setBackgroundColor(0xF20B0F14.toInt())
        val col = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
        col.addView(android.widget.HorizontalScrollView(context).apply {
            isHorizontalScrollBarEnabled = false
            addView(buildBar())
        }, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT))
        val body = FrameLayout(context)
        try {
            enableWebViewForSystemUid()
            web = makeWebView(context)
            body.addView(web, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        } catch (t: Throwable) {
            Log.w(TAG, "WebView: $t")
            error = t.message ?: t.javaClass.simpleName
            body.addView(TextView(context).apply {
                text = "المتصفح مش متاح على الشاشة دي: $error"
                setTextColor(Color.WHITE)
                gravity = Gravity.CENTER
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f * textScale)
            }, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        }
        cover = TextView(context).apply {
            text = "🎧  الفيديو مستخبي وانت ماشي — الصوت شغّال\nVideo hidden while driving — audio continues"
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f * textScale)
            setBackgroundColor(0xFA05080D.toInt())
            visibility = View.GONE
            isClickable = true   // blocks touches on the page while moving
        }
        body.addView(cover, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        col.addView(body, LinearLayout.LayoutParams(LayoutParams.MATCH_PARENT, 0, 1f))
        addView(col, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
    }

    private fun pill(fill: Int) = GradientDrawable().apply { cornerRadius = dp(16).toFloat(); setColor(fill) }

    private fun barButton(label: String, onClick: () -> Unit) = TextView(context).apply {
        text = label
        gravity = Gravity.CENTER
        setTextColor(Color.WHITE)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f * textScale)
        background = pill(0x22FFFFFF)
        setPadding(dp(14), dp(8), dp(14), dp(8))
        isClickable = true
        setOnClickListener { onClick() }
    }

    private fun buildBar(): View {
        val bar = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_LTR
            setPadding(dp(12), dp(10), dp(12), dp(10))
        }
        fun add(v: View, w: Int = LinearLayout.LayoutParams.WRAP_CONTENT, weight: Float = 0f) =
            bar.addView(v, LinearLayout.LayoutParams(w, LinearLayout.LayoutParams.WRAP_CONTENT, weight).apply { marginEnd = dp(8) })
        add(barButton("✕") { close() })
        add(barButton("‹") { web?.let { if (it.canGoBack()) it.goBack() } })
        add(barButton("⟳") { web?.reload() })
        urlBox = EditText(context).apply {
            setSingleLine()
            setTextColor(Color.WHITE)
            setHintTextColor(0x99FFFFFF.toInt())
            hint = "اكتب عنوان أو كلمة بحث…"
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f * textScale)
            background = pill(0x22FFFFFF)
            setPadding(dp(14), dp(8), dp(14), dp(8))
            imeOptions = EditorInfo.IME_ACTION_GO
            setOnEditorActionListener { _, _, _ -> go(text.toString()); true }
            setOnKeyListener { _, k, e -> if (k == KeyEvent.KEYCODE_ENTER && e.action == KeyEvent.ACTION_UP) { go(text.toString()); true } else false }
        }
        add(urlBox, dp(300))   // fixed width: the bar scrolls horizontally
        add(barButton("▶ YouTube") { load("https://m.youtube.com") }.apply { background = pill(0xCCE5484D.toInt()) })
        add(barButton("🎵 Anghami") { load("https://play.anghami.com") }.apply { background = pill(0xCC8E44AD.toInt()) })
        add(barButton("Spotify") { load("https://open.spotify.com") }.apply { background = pill(0xCC1DB954.toInt()) })
        add(barButton("SoundCloud") { load("https://soundcloud.com") })
        desktopBtn = barButton("Desktop") { toggleDesktop() }
        add(desktopBtn!!)
        return bar
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun makeWebView(ctx: Context): WebView = WebView(ctx).apply {
        settings.javaScriptEnabled = true
        settings.domStorageEnabled = true
        settings.mediaPlaybackRequiresUserGesture = false
        settings.loadWithOverviewMode = true
        settings.useWideViewPort = true
        settings.mixedContentMode = WebSettings.MIXED_CONTENT_COMPATIBILITY_MODE
        settings.databaseEnabled = true
        // keep logins (Anghami, YouTube…) between sessions
        android.webkit.CookieManager.getInstance().setAcceptCookie(true)
        android.webkit.CookieManager.getInstance().setAcceptThirdPartyCookies(this, true)
        setBackgroundColor(Color.BLACK)
        webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                val scheme = request.url.scheme ?: ""
                return scheme != "http" && scheme != "https"   // ignore intent:// etc.
            }
            override fun onPageFinished(view: WebView, url: String?) {
                urlBox.setText(url ?: "")
                if (autoPlayFirst) tryAutoPlay(0)
            }
        }
        webChromeClient = WebChromeClient()
    }

    /** Steering-wheel media keys → the page's own player buttons (fallback: the media element). */
    fun mediaKey(action: String) {
        val js = """
            (function(a){
              function clickSel(list){ for (var i=0;i<list.length;i++){ var e=document.querySelector(list[i]); if(e){ e.click(); return true; } } return false; }
              var media=[].slice.call(document.querySelectorAll('video,audio'));
              if(a==='playpause'){
                if(clickSel(['[data-testid="control-button-playpause"]','.ytp-play-button','button[aria-label="Pause"]','button[aria-label="Play"]','.player-control-button.play-pause','[class*="play-pause"]'])) return 'clicked';
                media.forEach(function(m){ m.paused ? m.play() : m.pause(); }); return 'media';
              }
              if(a==='next'){
                if(clickSel(['[data-testid="control-button-skip-forward"]','.ytp-next-button','button[aria-label="Next"]','button[aria-label="Next video"]','button[aria-label="التالي"]','[class*="next-button"]','[class*="skip-forward"]'])) return 'clicked';
                document.dispatchEvent(new KeyboardEvent('keydown',{key:'N',code:'KeyN',shiftKey:true,bubbles:true}));
                media.forEach(function(m){ if(m.duration && isFinite(m.duration)) m.currentTime = m.duration - 0.2; }); return 'media';
              }
              if(a==='prev'){
                if(clickSel(['[data-testid="control-button-skip-back"]','.ytp-prev-button','button[aria-label="Previous"]','button[aria-label="Previous video"]','button[aria-label="السابق"]','[class*="prev-button"]','[class*="skip-back"]'])) return 'clicked';
                media.forEach(function(m){ m.currentTime = 0; }); return 'media';
              }
            })('$action');
        """.trimIndent()
        try { web?.evaluateJavascript(js, null) } catch (_: Throwable) {}
    }

    fun load(url: String) {
        web?.loadUrl(url)
        urlBox.setText(url)
    }

    private fun go(input: String) {
        val s = input.trim()
        if (s.isEmpty()) return
        val url = when {
            s.startsWith("http://") || s.startsWith("https://") -> s
            s.contains('.') && !s.contains(' ') -> "https://$s"
            else -> "https://www.google.com/search?q=" + java.net.URLEncoder.encode(s, "UTF-8")
        }
        load(url)
    }

    private var moving = false
    private var videoShowing = false
    private val checker = android.os.Handler(android.os.Looper.getMainLooper())
    private val checkVideo = object : Runnable {
        override fun run() {
            // Is a large, visible video playing? (music pages / audio-only don't count)
            web?.evaluateJavascript("""
                (function(){ var v=[].slice.call(document.querySelectorAll('video'));
                  for (var i=0;i<v.length;i++){ var m=v[i], r=m.getBoundingClientRect();
                    if(!m.paused && !m.ended && r.width>220 && r.height>130 &&
                       getComputedStyle(m).visibility!=='hidden' && getComputedStyle(m).display!=='none') return true; }
                  return false; })();
            """.trimIndent()) { res -> videoShowing = res == "true"; updateCover() }
            if (moving) checker.postDelayed(this, 1000)
        }
    }

    private fun updateCover() {
        val v = if (moving && videoShowing) View.VISIBLE else View.GONE
        if (cover.visibility != v) cover.visibility = v
    }

    /**
     * Called often with whether the car moves faster than ~5 km/h. Only a visible playing video
     * is covered; music sites, audio-only playback and normal pages stay usable.
     */
    fun setMoving(isMoving: Boolean) {
        if (isMoving == moving) return
        moving = isMoving
        checker.removeCallbacks(checkVideo)
        if (moving) checker.post(checkVideo) else { videoShowing = false; updateCover() }
    }

    /** For voice requests like "play X on YouTube": open the first result automatically. */
    var autoPlayFirst = false

    private fun tryAutoPlay(attempt: Int) {
        if (!autoPlayFirst || attempt > 8) { autoPlayFirst = false; return }
        checker.postDelayed({
            web?.evaluateJavascript("""
                (function(){ var a=document.querySelector('a[href*="/watch"]');
                  if(a){ a.click(); return true; } return false; })();
            """.trimIndent()) { res -> if (res == "true") autoPlayFirst = false else tryAutoPlay(attempt + 1) }
        }, 1200)
    }

    fun close() {
        try { android.webkit.CookieManager.getInstance().flush() } catch (_: Throwable) {}
        try { web?.stopLoading(); web?.loadUrl("about:blank"); web?.destroy() } catch (_: Throwable) {}
        web = null
        onClose()
    }

    companion object {
        const val TAG = "EX2Browser"

        /** Bypass "WebView is not allowed in privileged processes" for this platform-signed app. */
        fun enableWebViewForSystemUid() {
            val factory = Class.forName("android.webkit.WebViewFactory")
            val field = factory.getDeclaredField("sProviderInstance").apply { isAccessible = true }
            if (field.get(null) != null) return
            val getProviderClass = factory.getDeclaredMethod("getProviderClass").apply { isAccessible = true }
            val providerClass = getProviderClass.invoke(null) as Class<*>
            val delegateClass = Class.forName("android.webkit.WebViewDelegate")
            val delegate = delegateClass.getDeclaredConstructor().apply { isAccessible = true }.newInstance()
            val methodName = try {
                factory.getDeclaredField("CHROMIUM_WEBVIEW_FACTORY_METHOD").apply { isAccessible = true }.get(null) as String
            } catch (_: Throwable) { "create" }
            val provider = providerClass.getMethod(methodName, delegateClass).invoke(null, delegate)
            field.set(null, provider)
        }
    }
}
