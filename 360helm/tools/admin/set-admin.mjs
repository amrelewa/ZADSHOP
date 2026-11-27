// Makes an account the 360HELM OWNER (or revokes it):
//   - sets the `admin` custom claim, and
//   - creates admins/{uid} with owner: true (the owner can't be demoted or
//     blocked from the app). Other admins are then promoted in the app:
//     Admin panel → Users → Make admin.
//
//   cd tools/admin && npm install
//   node set-admin.mjs ./service-account.json you@example.com          # grant
//   node set-admin.mjs ./service-account.json +971501234567            # by phone
//   node set-admin.mjs ./service-account.json you@example.com --revoke # revoke
//
// Get service-account.json from Firebase console → Project settings →
// Service accounts → "Generate new private key". NEVER commit it (it is
// git-ignored). After granting, sign out and back in on the phone so the app
// picks up the new token.
import { readFileSync } from 'node:fs';
import { cert, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

const [keyPath, who, flag] = process.argv.slice(2);
if (!keyPath || !who) {
  console.error('Usage: node set-admin.mjs <service-account.json> <email|+phone|uid> [--revoke]');
  process.exit(1);
}

initializeApp({ credential: cert(JSON.parse(readFileSync(keyPath, 'utf8'))) });
const auth = getAuth();

const user = who.includes('@')
  ? await auth.getUserByEmail(who)
  : who.startsWith('+')
    ? await auth.getUserByPhoneNumber(who)
    : await auth.getUser(who);

const revoke = flag === '--revoke';
const claims = { ...(user.customClaims ?? {}) };
if (revoke) delete claims.admin; else claims.admin = true;
await auth.setCustomUserClaims(user.uid, claims);
const roleDoc = getFirestore().collection('admins').doc(user.uid);
if (revoke) await roleDoc.delete();
else await roleDoc.set({ owner: true, grantedAt: FieldValue.serverTimestamp() });

console.log(`${revoke ? 'Revoked' : 'Granted'} owner/admin for ${user.email ?? user.phoneNumber} (uid ${user.uid}).`);
console.log('Sign out and back in on the device to refresh the token.');
