import assert from 'node:assert/strict';
import { test } from 'node:test';

import { esc, isValidId, pickLang, renderWatchPage } from './watch_page.js';

const video = {
  title: 'Desert road <at> sunset',
  titleAr: 'طريق الصحراء',
  description: 'Ride along "now"',
  status: 'ready',
  type: 'recorded',
  source: { provider: 'youtube', youtubeId: 'dQw4w9WgXcQ' },
};

test('Open Graph preview: title, description, YouTube thumbnail, canonical URL', () => {
  const html = renderWatchPage({ id: 'abc123', video, lang: 'en' });
  assert.match(html, /<meta property="og:title" content="Desert road &lt;at&gt; sunset">/);
  assert.match(html, /og:description" content="Ride along &quot;now&quot;"/);
  assert.match(html, /og:image" content="https:\/\/i\.ytimg\.com\/vi\/dQw4w9WgXcQ\/hqdefault\.jpg"/);
  assert.match(html, /og:url" content="https:\/\/watch\.360helm\.com\/v\/abc123"/);
  assert.match(html, /href="helm360:\/\/app\/watch\/abc123"/);
  assert.ok(!html.includes('<at>'), 'title must be escaped');
});

test('Arabic: RTL and Arabic title', () => {
  const html = renderWatchPage({ id: 'abc123', video, lang: 'ar' });
  assert.match(html, /<html lang="ar" dir="rtl">/);
  assert.match(html, /<h1>طريق الصحراء<\/h1>/);
  assert.match(html, /شاهد في التطبيق/);
});

test('badges: live / replay / upcoming', () => {
  assert.match(renderWatchPage({ id: 'a', video: { ...video, status: 'live', type: 'live' }, lang: 'en' }), /badge live/);
  assert.match(renderWatchPage({ id: 'a', video: { ...video, status: 'ended', type: 'live' }, lang: 'en' }), /REPLAY/);
  assert.match(renderWatchPage({ id: 'a', video: { ...video, status: 'scheduled', type: 'live' }, lang: 'en' }), /badge soon/);
});

test('missing / unpublished video → friendly page, still links to the stores', () => {
  const html = renderWatchPage({ id: 'gone', video: null, lang: 'en' });
  assert.match(html, /Video not available/);
  assert.match(html, /play\.google\.com\/store\/apps\/details\?id=com\.helm360\.app/);
});

test('RTL: the 360° chip keeps logical positioning (no forced LTR that would flip its side)', () => {
  const html = renderWatchPage({ id: 'a', video, lang: 'ar' });
  assert.ok(!/\.chip \{[^}]*direction:ltr/.test(html));
});

test('helpers', () => {
  assert.equal(pickLang('ar-EG,ar;q=0.9,en;q=0.8'), 'ar');
  assert.equal(pickLang('en-US'), 'en');
  assert.equal(pickLang(undefined), 'en');
  assert.ok(isValidId('d102'));
  assert.ok(!isValidId('../admins'));
  assert.ok(!isValidId(''));
  assert.equal(esc(`<"'&>`), '&lt;&quot;&#39;&amp;&gt;');
});
