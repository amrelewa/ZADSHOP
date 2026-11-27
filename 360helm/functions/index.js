// 360HELM Cloud Functions (needs the Blaze plan).
//
// sendLiveNotification: when the admin taps "Send notification", the app
// writes notifications/{id}; this function sends it to every user via the FCM
// topic `live` and records the result on the document.
//
// Deploy:  cd functions && npm install && firebase deploy --only functions
import { initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import * as functionsV1 from 'firebase-functions/v1';
import { getMessaging } from 'firebase-admin/messaging';
import { onDocumentCreated } from 'firebase-functions/v2/firestore';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { onRequest } from 'firebase-functions/v2/https';
import { logger } from 'firebase-functions';

import { buildLiveMessage, buildReminderMessage, dueForReminder } from './message.js';
import { isValidId, pickLang, renderWatchPage } from './watch_page.js';

initializeApp();

export const sendLiveNotification = onDocumentCreated(
  { document: 'notifications/{id}', region: 'europe-west1', retry: false },
  async (event) => {
    const snap = event.data;
    if (!snap) return;
    const data = snap.data();
    if (data.sentAt) return; // already processed
    try {
      const messageId = await getMessaging().send(buildLiveMessage(data));
      await snap.ref.update({ sentAt: FieldValue.serverTimestamp(), messageId });
      logger.info('live notification sent', { id: event.params.id, messageId });
    } catch (err) {
      await snap.ref.update({ error: String(err?.message ?? err) });
      logger.error('live notification failed', err);
    }
  },
);

// cleanupDeletedUser: safety net for account deletion. The app deletes the
// profile and photo itself; if that was interrupted (offline, app killed),
// this removes what's left once the sign-in account is gone. The owner's role
// document is never touched.
export const cleanupDeletedUser = functionsV1
  .region('europe-west1')
  .auth.user()
  .onDelete(async (user) => {
    const db = getFirestore();
    const results = await Promise.allSettled([
      db.doc(`users/${user.uid}`).delete(),
      deleteWhere(db.collectionGroup('comments').where('uid', '==', user.uid)),
      deleteWhere(db.collectionGroup('likes').where('uid', '==', user.uid)),
      db.doc(`admins/${user.uid}`).get().then((s) => (s.exists && !s.data().owner ? s.ref.delete() : null)),
      getStorage().bucket().file(`users/${user.uid}/avatar.jpg`).delete({ ignoreNotFound: true }),
    ]);
    const failed = results.filter((r) => r.status === 'rejected');
    if (failed.length) logger.error('cleanup partially failed', { uid: user.uid, failed: failed.map((f) => String(f.reason)) });
    else logger.info('deleted user data cleaned up', { uid: user.uid });
  });

async function deleteWhere(query) {
  const snap = await query.get();
  for (let i = 0; i < snap.docs.length; i += 400) {
    const batch = getFirestore().batch();
    snap.docs.slice(i, i + 400).forEach((d) => batch.delete(d.ref));
    await batch.commit();
  }
}

// liveHousekeeping (every minute):
//  1. "Starts in 15 minutes" push for scheduled lives (once each).
//  2. Peak concurrent viewers for lives in progress → video_stats/{id}.peakViewers.
export const liveHousekeeping = onSchedule(
  { schedule: 'every 1 minutes', region: 'europe-west1', retryCount: 0 },
  async () => {
    const db = getFirestore();
    const now = new Date();

    // 1. Reminders
    const soon = await db.collection('videos')
      .where('status', '==', 'scheduled')
      .where('scheduledAt', '<=', new Date(now.getTime() + 15 * 60 * 1000))
      .get();
    const candidates = soon.docs.map((d) => ({ id: d.id, ...d.data(), scheduledAt: d.get('scheduledAt')?.toDate?.() }));
    for (const v of dueForReminder(candidates, now)) {
      try {
        await getMessaging().send(buildReminderMessage(v));
        await db.doc(`videos/${v.id}`).update({ reminderSent: true });
        logger.info('reminder sent', { id: v.id });
      } catch (err) {
        logger.error('reminder failed', { id: v.id, err: String(err) });
      }
    }

    // 2. Peak viewers
    const live = await db.collection('videos').where('status', '==', 'live').get();
    for (const v of live.docs) {
      const since = new Date(now.getTime() - 75 * 1000);
      const count = (await v.ref.collection('viewers').where('lastSeen', '>', since).count().get()).data().count;
      const stats = db.doc(`video_stats/${v.id}`);
      await db.runTransaction(async (tx) => {
        const cur = (await tx.get(stats)).get('peakViewers') ?? 0;
        if (count > cur) tx.set(stats, { peakViewers: count }, { merge: true });
      });
    }
  },
);

// watchPage: the share link page https://watch.360helm.com/v/{id}
// (Firebase Hosting rewrites /v/** here). Only published videos are shown.
export const watchPage = onRequest({ region: 'europe-west1', cors: false }, async (req, res) => {
  const id = decodeURIComponent(String(req.path || '').replace(/^\/v\//, '').split('/')[0] || '');
  const lang = pickLang(req.get('accept-language'));
  let video = null;
  if (isValidId(id)) {
    try {
      const snap = await getFirestore().doc(`videos/${id}`).get();
      if (snap.exists && snap.get('isPublished') === true) video = snap.data();
    } catch (err) {
      logger.error('watchPage read failed', { id, err: String(err) });
    }
  }
  res.set('Cache-Control', 'public, max-age=300, s-maxage=600');
  res.set('Vary', 'Accept-Language');
  res.status(video ? 200 : 404).type('html').send(renderWatchPage({ id: isValidId(id) ? id : '', video, lang }));
});
