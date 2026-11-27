import assert from 'node:assert/strict';
import { test } from 'node:test';

import { buildLiveMessage, LIVE_TOPIC } from './message.js';

test('targets the live topic with title, body and videoId', () => {
  const m = buildLiveMessage({ title: 'We are live', body: 'Derby night', videoId: 'v1' });
  assert.equal(m.topic, LIVE_TOPIC);
  assert.deepEqual(m.notification, { title: 'We are live', body: 'Derby night' });
  assert.deepEqual(m.data, { videoId: 'v1' });
  assert.equal(m.android.priority, 'high');
});

test('falls back to a default title and trims long text', () => {
  const m = buildLiveMessage({ title: '   ', body: 'x'.repeat(500) });
  assert.match(m.notification.title, /live/);
  assert.equal(m.notification.body.length, 240);
  assert.deepEqual(m.data, {});
});
