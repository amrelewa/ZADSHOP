// 360HELM Cloud Functions (needs the Blaze plan).
//
// sendLiveNotification: when the admin taps "Send notification", the app
// writes notifications/{id}; this function sends it to every user via the FCM
// topic `live` and records the result on the document.
//
// Deploy:  cd functions && npm install && firebase deploy --only functions
import { initializeApp } from 'firebase-admin/app';
import { FieldValue } from 'firebase-admin/firestore';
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
