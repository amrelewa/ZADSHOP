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
