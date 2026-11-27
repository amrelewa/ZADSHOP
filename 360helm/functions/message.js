// Builds the FCM message for a `notifications/{id}` document.
// Kept separate from index.js so it can be unit-tested without Firebase.

export const LIVE_TOPIC = 'live';

/**
 * @param {{title?: string, body?: string, videoId?: string|null, topic?: string}} data
 * @returns {import('firebase-admin/messaging').TopicMessage}
 */
export function buildLiveMessage(data) {
  const title = String(data.title ?? '').trim().slice(0, 120) || '360HELM is live now 🔴';
  const body = String(data.body ?? '').trim().slice(0, 240);
  const videoId = data.videoId ? String(data.videoId) : '';
  return {
    topic: LIVE_TOPIC, // every app install subscribes to this topic
    notification: { title, body },
    data: videoId ? { videoId } : {},
    android: {
      priority: 'high',
      notification: { sound: 'default', color: '#EE373E', tag: videoId || 'live' },
    },
    apns: {
      headers: { 'apns-priority': '10' },
      payload: { aps: { sound: 'default', 'thread-id': 'live' } },
    },
  };
}

/** "Starting in 15 minutes" reminder for a scheduled live. */
export function buildReminderMessage(video) {
  return buildLiveMessage({
    title: '⏰ ' + String(video.title ?? '360HELM').slice(0, 100),
    body: 'Starts in 15 minutes · يبدأ خلال 15 دقيقة',
    videoId: video.id,
  });
}

/** Which scheduled videos need a reminder now (pure, for tests). */
export function dueForReminder(videos, now, windowMinutes = 15) {
  const limit = now.getTime() + windowMinutes * 60 * 1000;
  return videos.filter((v) =>
    v.isPublished === true &&
    v.reminderSent !== true &&
    v.scheduledAt instanceof Date &&
    v.scheduledAt.getTime() > now.getTime() &&
    v.scheduledAt.getTime() <= limit);
}
