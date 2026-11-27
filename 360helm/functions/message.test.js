import assert from 'node:assert/strict';
import { test } from 'node:test';

import { buildLiveMessage, buildReminderMessage, dueForReminder, LIVE_TOPIC } from './message.js';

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

test('reminders: only published, not yet reminded, starting within 15 minutes', () => {
  const now = new Date('2026-12-31T20:00:00Z');
  const at = (m) => new Date(now.getTime() + m * 60000);
  const videos = [
    { id: 'a', isPublished: true, scheduledAt: at(10) },
    { id: 'b', isPublished: true, scheduledAt: at(40) },
    { id: 'c', isPublished: true, scheduledAt: at(5), reminderSent: true },
    { id: 'd', isPublished: false, scheduledAt: at(5) },
    { id: 'e', isPublished: true, scheduledAt: at(-1) },
  ];
  assert.deepEqual(dueForReminder(videos, now).map((v) => v.id), ['a']);
  const m = buildReminderMessage({ id: 'a', title: 'New Year Live' });
  assert.equal(m.topic, LIVE_TOPIC);
  assert.equal(m.data.videoId, 'a');
  assert.match(m.notification.title, /New Year Live/);
});
