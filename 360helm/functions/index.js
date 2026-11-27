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
import { logger } from 'firebase-functions';

import { buildLiveMessage } from './message.js';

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
      db.doc(`admins/${user.uid}`).get().then((s) => (s.exists && !s.data().owner ? s.ref.delete() : null)),
      getStorage().bucket().file(`users/${user.uid}/avatar.jpg`).delete({ ignoreNotFound: true }),
    ]);
    const failed = results.filter((r) => r.status === 'rejected');
    if (failed.length) logger.error('cleanup partially failed', { uid: user.uid, failed: failed.map((f) => String(f.reason)) });
    else logger.info('deleted user data cleaned up', { uid: user.uid });
  });
