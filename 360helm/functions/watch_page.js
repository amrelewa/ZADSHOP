// Server-rendered share page: https://watch.360helm.com/v/{videoId}
// - Rich link previews (WhatsApp, iMessage, X…) via Open Graph tags
// - "Open in the app" (custom scheme / Android intent) with store fallbacks
// Pure functions here; the HTTP function lives in index.js.

export const SITE = {
  origin: 'https://watch.360helm.com',
  appScheme: 'helm360://app', // registered in Info.plist + AndroidManifest
  androidPackage: 'com.helm360.app',
  playStoreUrl: 'https://play.google.com/store/apps/details?id=com.helm360.app',
  // TODO: replace with your App Store link once the app is live.
  appStoreUrl: 'https://apps.apple.com/app/id0000000000',
  logoUrl: '/logo.png',
  fallbackImage: '/og-default.png',
};

const T = {
  en: {
    watch: 'Watch in the app',
    get: 'Get the 360HELM app',
    live: 'LIVE',
    replay: 'REPLAY',
    soon: 'UPCOMING',
    lookAround: 'Look all around in 360° — move your phone or use VR.',
    missingTitle: 'Video not available',
    missingBody: 'This video was removed or isn’t published yet. Open 360HELM to see what’s on now.',
    tagline: 'Experience beyond the frame',
    appStore: 'App Store',
    googlePlay: 'Google Play',
  },
  ar: {
    watch: 'شاهد في التطبيق',
    get: 'حمّل تطبيق 360HELM',
    live: 'مباشر',
    replay: 'إعادة',
    soon: 'قريباً',
    lookAround: 'انظر حولك بزاوية 360° — حرّك هاتفك أو استخدم نظارة VR.',
    missingTitle: 'الفيديو غير متاح',
    missingBody: 'تم حذف هذا الفيديو أو لم يُنشر بعد. افتح 360HELM لتشاهد الجديد.',
    tagline: 'تجربة تتجاوز حدود الإطار',
    appStore: 'App Store',
    googlePlay: 'Google Play',
  },
};

export function esc(s) {
  return String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
}

/** "ar" when the browser prefers Arabic, else "en". */
export function pickLang(acceptLanguage) {
  return /^\s*ar\b/i.test(String(acceptLanguage ?? '')) ? 'ar' : 'en';
}

/** Only ids Firestore could have produced (no path tricks). */
export function isValidId(id) {
  return typeof id === 'string' && /^[A-Za-z0-9_-]{1,64}$/.test(id);
}

function thumbnailOf(v) {
  if (v.thumbnailUrl && /^https:\/\//.test(v.thumbnailUrl)) return v.thumbnailUrl;
  const yt = v.source?.provider === 'youtube' ? v.source.youtubeId : null;
  return yt ? `https://i.ytimg.com/vi/${encodeURIComponent(yt)}/hqdefault.jpg` : SITE.fallbackImage;
}

/**
 * @param {{id: string, video: object|null, lang: 'en'|'ar'}} p
 *   video: Firestore data of a *published* video, or null when missing.
 */
export function renderWatchPage({ id, video, lang }) {
  const t = T[lang] ?? T.en;
  const dir = lang === 'ar' ? 'rtl' : 'ltr';
  const url = `${SITE.origin}/v/${encodeURIComponent(id)}`;
  const deep = `${SITE.appScheme}/watch/${encodeURIComponent(id)}`;
  const intent = `intent://app/watch/${encodeURIComponent(id)}#Intent;scheme=helm360;package=${SITE.androidPackage};`
    + `S.browser_fallback_url=${encodeURIComponent(SITE.playStoreUrl)};end`;

  const title = video
    ? (lang === 'ar' && video.titleAr ? video.titleAr : video.title) || '360HELM'
    : t.missingTitle;
  const desc = video
    ? (lang === 'ar' && video.descriptionAr ? video.descriptionAr : video.description) || t.lookAround
    : t.missingBody;
  const image = video ? thumbnailOf(video) : SITE.fallbackImage;
  const badge = !video ? ''
    : video.status === 'live' ? `<span class="badge live">● ${t.live}</span>`
    : video.status === 'ended' && video.type === 'live' ? `<span class="badge">${t.replay}</span>`
    : video.status === 'scheduled' ? `<span class="badge soon">${t.soon}</span>` : '';

  return `<!doctype html>
<html lang="${lang}" dir="${dir}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>${esc(title)} · 360HELM</title>
<meta name="description" content="${esc(desc)}">
<link rel="canonical" href="${esc(url)}">
<meta property="og:type" content="video.other">
<meta property="og:site_name" content="360HELM">
<meta property="og:title" content="${esc(title)}">
<meta property="og:description" content="${esc(desc)}">
<meta property="og:image" content="${esc(image.startsWith('/') ? SITE.origin + image : image)}">
<meta property="og:url" content="${esc(url)}">
<meta name="twitter:card" content="summary_large_image">
<meta name="theme-color" content="#07090D">
<meta name="apple-itunes-app" content="app-argument=${esc(deep)}">
<style>
  :root { --bg:#07090d; --card:#10141b; --fg:#f4f6fa; --muted:#9aa3b2; --green:#41ba61; --red:#ee373e; }
  * { box-sizing:border-box; }
  body { margin:0; background:var(--bg); color:var(--fg); font:16px/1.5 system-ui,-apple-system,"Segoe UI",Roboto,"Noto Sans Arabic",sans-serif; }
  main { max-width:520px; margin:0 auto; padding:24px max(16px,env(safe-area-inset-left)) 40px; }
  header { display:flex; justify-content:center; padding:8px 0 20px; }
  header img { height:34px; }
  .thumb { position:relative; border-radius:18px; overflow:hidden; aspect-ratio:16/9; background:var(--card); }
  .thumb img { width:100%; height:100%; object-fit:cover; display:block; }
  .chip { position:absolute; top:12px; inset-inline-end:12px; background:#000a; color:#fff; font-weight:800; font-size:12px; padding:4px 8px; border-radius:6px; unicode-bidi:isolate; }
  .badge { position:absolute; top:12px; inset-inline-start:12px; background:#000c; color:#fff; font-weight:800; font-size:12px; padding:4px 8px; border-radius:6px; letter-spacing:.06em; }
  .badge.live { background:var(--red); } .badge.soon { background:var(--green); color:#000; }
  .play { position:absolute; inset:0; display:grid; place-items:center; }
  .play span { width:68px; height:68px; border-radius:50%; background:#0009; display:grid; place-items:center; }
  h1 { font-size:24px; line-height:1.25; margin:18px 0 6px; text-wrap:balance; }
  p { color:var(--muted); margin:0 0 22px; }
  .btn { display:flex; align-items:center; justify-content:center; gap:8px; width:100%; min-height:54px; border-radius:14px; font-weight:800; font-size:16px; text-decoration:none; }
  .primary { background:linear-gradient(135deg,var(--green),#2e9e50); color:#000; box-shadow:0 6px 18px #41ba6140; }
  .stores { display:grid; grid-template-columns:1fr 1fr; gap:10px; margin-top:12px; }
  .store { border:1px solid #262c38; color:var(--fg); font-weight:600; font-size:14px; min-height:48px; }
  footer { text-align:center; color:#5f6878; font-size:13px; margin-top:28px; }
</style>
</head>
<body>
<main>
  <header><img src="${SITE.logoUrl}" alt="360HELM"></header>
  <a class="thumb" href="${esc(deep)}" id="thumb" style="display:block">
    <img src="${esc(image)}" alt="">
    ${badge}
    <span class="chip">360°</span>
    <span class="play"><span><svg width="30" height="30" viewBox="0 0 24 24" fill="#fff"><path d="M8 5v14l11-7z"/></svg></span></span>
  </a>
  <h1>${esc(title)}</h1>
  <p>${esc(desc)}</p>
  <a class="btn primary" id="open" href="${esc(deep)}">${t.watch}</a>
  <div class="stores">
    <a class="btn store" href="${esc(SITE.appStoreUrl)}">${t.appStore}</a>
    <a class="btn store" href="${esc(SITE.playStoreUrl)}">${t.googlePlay}</a>
  </div>
  <footer>360HELM · ${t.tagline}</footer>
</main>
<script>
  // Android: an intent link opens the app or falls back to Google Play.
  // iOS: try the app scheme, then send to the App Store if nothing happened.
  (function () {
    var ua = navigator.userAgent, isAndroid = /Android/i.test(ua), isIOS = /iPhone|iPad|iPod/i.test(ua);
    var links = [document.getElementById('open'), document.getElementById('thumb')];
    links.forEach(function (a) {
      if (isAndroid) a.href = ${JSON.stringify(intent)};
      if (isIOS) a.addEventListener('click', function () {
        var t = setTimeout(function () { if (!document.hidden) location.href = ${JSON.stringify(SITE.appStoreUrl)}; }, 1600);
        document.addEventListener('visibilitychange', function () { if (document.hidden) clearTimeout(t); });
      });
    });
  })();
</script>
</body>
</html>`;
}
