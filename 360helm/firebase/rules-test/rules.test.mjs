// Security-rules tests. Run: npm test  (starts the Firestore + Storage emulators)
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';
import {
  assertFails, assertSucceeds, initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  doc, getDoc, setDoc, updateDoc, deleteDoc, addDoc, collection, getDocs, query, where, serverTimestamp,
} from 'firebase/firestore';
import { ref, uploadBytes, getBytes, deleteObject } from 'firebase/storage';

let env;
const png = new Uint8Array([0x89, 0x50, 0x4e, 0x47]);

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-helm360',
    firestore: { rules: readFileSync('../firestore.rules', 'utf8'), host: '127.0.0.1', port: 8080 },
    storage: { rules: readFileSync('../storage.rules', 'utf8'), host: '127.0.0.1', port: 9199 },
  });
});
after(async () => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'admins/docAdmin'), { note: 'console-created' });
    await setDoc(doc(db, 'users/alice'), { displayName: 'Alice', isPremium: false, createdAt: 1 });
    await setDoc(doc(db, 'categories/cars'), { nameEn: 'Cars', order: 1 });
    await setDoc(doc(db, 'videos/pub'), { title: 'Public', isPublished: true, categoryId: 'cars' });
    await setDoc(doc(db, 'videos/draft'), { title: 'Draft', isPublished: false, categoryId: 'cars' });
  });
});

const viewer = () => env.authenticatedContext('alice').firestore();
const bob = () => env.authenticatedContext('bob').firestore();
const claimAdmin = () => env.authenticatedContext('claimAdmin', { admin: true }).firestore();
const docAdmin = () => env.authenticatedContext('docAdmin').firestore();
const anon = () => env.unauthenticatedContext().firestore();

describe('users', () => {
  it('owner can read own profile, others cannot', async () => {
    await assertSucceeds(getDoc(doc(viewer(), 'users/alice')));
    await assertFails(getDoc(doc(bob(), 'users/alice')));
    await assertFails(getDoc(doc(anon(), 'users/alice')));
  });
  it('new user can create own profile, but not as premium', async () => {
    await assertSucceeds(setDoc(doc(bob(), 'users/bob'), { displayName: 'Bob', isPremium: false, createdAt: serverTimestamp() }));
    await env.clearFirestore();
    await assertFails(setDoc(doc(bob(), 'users/bob'), { displayName: 'Bob', isPremium: true }));
  });
  it('cannot add unknown fields (e.g. role)', async () => {
    await assertFails(setDoc(doc(bob(), 'users/bob'), { displayName: 'Bob', role: 'admin' }));
  });
  it('owner can update name but not isPremium / createdAt', async () => {
    await assertSucceeds(updateDoc(doc(viewer(), 'users/alice'), { displayName: 'Al', lastLoginAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(viewer(), 'users/alice'), { isPremium: true }));
    await assertFails(updateDoc(doc(viewer(), 'users/alice'), { createdAt: 2 }));
  });
  it('user can delete their own profile (account deletion), not someone else\'s', async () => {
    await assertFails(deleteDoc(doc(bob(), 'users/alice')));
    await assertSucceeds(deleteDoc(doc(viewer(), 'users/alice')));
  });
  it('cannot write someone else\'s profile', async () => {
    await assertFails(updateDoc(doc(bob(), 'users/alice'), { displayName: 'hacked' }));
  });
});

describe('roles (admins collection)', () => {
  const owner = () => env.authenticatedContext('theOwner').firestore();
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'admins/theOwner'), { owner: true });
      await setDoc(doc(db, 'users/bob'), { displayName: 'Bob' });
    });
  });
  it('viewers can read only their own role doc and cannot promote anyone', async () => {
    await assertSucceeds(getDoc(doc(docAdmin(), 'admins/docAdmin')));
    await assertFails(getDoc(doc(viewer(), 'admins/docAdmin')));
    await assertFails(setDoc(doc(viewer(), 'admins/alice'), { grantedBy: 'alice' }));
    await assertFails(getDocs(collection(viewer(), 'admins')));
  });
  it('admin promotes a registered user, but not an unknown uid or an owner', async () => {
    await assertSucceeds(setDoc(doc(owner(), 'admins/bob'), { grantedBy: 'theOwner', grantedAt: serverTimestamp() }));
    await assertFails(setDoc(doc(owner(), 'admins/ghost'), { grantedBy: 'theOwner' }));
    await assertFails(setDoc(doc(claimAdmin(), 'admins/alice'), { owner: true }));
  });
  it('admin demotes other admins, never the owner, never themselves', async () => {
    await assertSucceeds(deleteDoc(doc(owner(), 'admins/docAdmin')));
    await assertFails(deleteDoc(doc(docAdmin(), 'admins/theOwner')));
    await assertFails(deleteDoc(doc(owner(), 'admins/theOwner')));
  });
  it('admin lists users and roles', async () => {
    await assertSucceeds(getDocs(collection(owner(), 'users')));
    await assertSucceeds(getDocs(collection(owner(), 'admins')));
    await assertFails(getDocs(collection(viewer(), 'users')));
  });
});

describe('blocking', () => {
  const owner = () => env.authenticatedContext('theOwner').firestore();
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'admins/theOwner'), { owner: true });
    });
  });
  it('admin can block a viewer (only the block fields)', async () => {
    await assertSucceeds(updateDoc(doc(owner(), 'users/alice'), { blocked: true, blockedAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(owner(), 'users/alice'), { displayName: 'renamed' }));
  });
  it('admins cannot be blocked', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => setDoc(doc(ctx.firestore(), 'users/docAdmin'), { displayName: 'A' }));
    await assertFails(updateDoc(doc(owner(), 'users/docAdmin'), { blocked: true }));
  });
  it('blocked viewer sees no content and cannot unblock themselves', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => updateDoc(doc(ctx.firestore(), 'users/alice'), { blocked: true }));
    await assertFails(getDoc(doc(viewer(), 'videos/pub')));
    await assertFails(getDocs(collection(viewer(), 'categories')));
    await assertFails(updateDoc(doc(viewer(), 'users/alice'), { blocked: false }));
    await assertSucceeds(getDoc(doc(viewer(), 'users/alice'))); // can still read own profile
  });
});

describe('content', () => {
  it('signed-in viewers read categories; anonymous cannot', async () => {
    await assertSucceeds(getDocs(collection(viewer(), 'categories')));
    await assertFails(getDocs(collection(anon(), 'categories')));
  });
  it('viewers cannot write content', async () => {
    await assertFails(setDoc(doc(viewer(), 'categories/x'), { nameEn: 'X' }));
    await assertFails(setDoc(doc(viewer(), 'videos/x'), { title: 'X', isPublished: true }));
    await assertFails(deleteDoc(doc(viewer(), 'videos/pub')));
  });
  it('viewers see published videos only', async () => {
    await assertSucceeds(getDoc(doc(viewer(), 'videos/pub')));
    await assertFails(getDoc(doc(viewer(), 'videos/draft')));
    await assertSucceeds(getDocs(query(collection(viewer(), 'videos'), where('isPublished', '==', true))));
    await assertFails(getDocs(collection(viewer(), 'videos'))); // unfiltered query rejected
  });
  for (const [name, ctx] of [['claim admin', claimAdmin], ['admins/{uid} admin', docAdmin]]) {
    it(`${name} can write and read everything`, async () => {
      await assertSucceeds(setDoc(doc(ctx(), 'categories/travel'), { nameEn: 'Travel', order: 2 }));
      await assertSucceeds(setDoc(doc(ctx(), 'videos/new'), { title: 'New', isPublished: false }));
      await assertSucceeds(getDoc(doc(ctx(), 'videos/draft')));
      await assertSucceeds(setDoc(doc(ctx(), 'app_config/live'), { videoId: 'new' }));
      await assertSucceeds(setDoc(doc(ctx(), 'notifications/n1'), { title: 'Live!' }));
    });
  }
  it('people: viewers read, only admins write', async () => {
    await assertSucceeds(getDocs(collection(viewer(), 'people')));
    await assertFails(setDoc(doc(viewer(), 'people/x'), { name: 'X' }));
    await assertSucceeds(setDoc(doc(claimAdmin(), 'people/x'), { name: 'X', type: 'band' }));
  });
  it('viewers cannot send notifications', async () => {
    await assertFails(setDoc(doc(viewer(), 'notifications/n1'), { title: 'spam' }));
  });
  it('unknown collections are closed', async () => {
    await assertFails(setDoc(doc(claimAdmin(), 'random/x'), { a: 1 }));
  });
});

describe('live presence', () => {
  const vref = (db, uid) => doc(db, `videos/pub/viewers/${uid}`);
  it('viewer writes only their own heartbeat with server time', async () => {
    await assertSucceeds(setDoc(vref(viewer(), 'alice'), { lastSeen: serverTimestamp() }));
    await assertFails(setDoc(vref(viewer(), 'bob'), { lastSeen: serverTimestamp() }));
    await assertFails(setDoc(vref(viewer(), 'alice'), { lastSeen: new Date(0) }));
    await assertFails(setDoc(vref(viewer(), 'alice'), { lastSeen: serverTimestamp(), extra: 1 }));
  });
  it('signed-in users can count viewers; anonymous cannot', async () => {
    await assertSucceeds(getDocs(collection(viewer(), 'videos/pub/viewers')));
    await assertFails(getDocs(collection(anon(), 'videos/pub/viewers')));
  });
  it('viewer can leave', async () => {
    await assertSucceeds(setDoc(vref(viewer(), 'alice'), { lastSeen: serverTimestamp() }));
    await assertSucceeds(deleteDoc(vref(viewer(), 'alice')));
  });
});

describe('engagement', () => {
  const like = (db, uid) => doc(db, `videos/pub/likes/${uid}`);
  const comment = (uid, text, extra = {}) => ({ uid, authorName: 'A', authorPhoto: null, text, createdAt: serverTimestamp(), ...extra });
  it('likes: only your own, one per user', async () => {
    await assertSucceeds(setDoc(like(viewer(), 'alice'), { uid: 'alice', createdAt: serverTimestamp() }));
    await assertFails(setDoc(like(viewer(), 'bob'), { uid: 'bob', createdAt: serverTimestamp() }));
    await assertFails(setDoc(like(viewer(), 'alice'), { uid: 'alice', createdAt: serverTimestamp(), extra: 1 }));
    await assertSucceeds(deleteDoc(like(viewer(), 'alice')));
  });
  it('comments: real author, 1–300 chars, published video', async () => {
    const c = collection(viewer(), 'videos/pub/comments');
    await assertSucceeds(addDoc(c, comment('alice', 'Amazing!')));
    await assertFails(addDoc(c, comment('bob', 'impersonating')));
    await assertFails(addDoc(c, comment('alice', 'x'.repeat(301))));
    await assertFails(addDoc(c, comment('alice', '')));
    await assertFails(addDoc(collection(viewer(), 'videos/draft/comments'), comment('alice', 'hi')));
  });
  it('comments off → refused; blocked users can\'t comment', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => updateDoc(doc(ctx.firestore(), 'videos/pub'), { commentsEnabled: false }));
    await assertFails(addDoc(collection(viewer(), 'videos/pub/comments'), comment('alice', 'hi')));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await updateDoc(doc(ctx.firestore(), 'videos/pub'), { commentsEnabled: true });
      await updateDoc(doc(ctx.firestore(), 'users/alice'), { blocked: true });
    });
    await assertFails(addDoc(collection(viewer(), 'videos/pub/comments'), comment('alice', 'hi')));
  });
  it('comments: author or admin deletes, others cannot', async () => {
    await env.withSecurityRulesDisabled(async (ctx) =>
      setDoc(doc(ctx.firestore(), 'videos/pub/comments/c1'), { uid: 'alice', authorName: 'A', text: 'hi', createdAt: new Date() }));
    await assertFails(deleteDoc(doc(bob(), 'videos/pub/comments/c1')));
    await assertSucceeds(deleteDoc(doc(claimAdmin(), 'videos/pub/comments/c1')));
  });
  it('counters: +1 view/share only; peakViewers is server-only', async () => {
    const st = (db) => doc(db, 'video_stats/pub');
    await assertSucceeds(setDoc(st(viewer()), { views: 1 }));
    await assertSucceeds(updateDoc(st(viewer()), { views: 2, shares: 1 }));
    await assertFails(updateDoc(st(viewer()), { views: 500 }));
    await assertFails(updateDoc(st(viewer()), { peakViewers: 99999 }));
    await assertFails(updateDoc(st(viewer()), { views: 3, hacked: true }));
  });
});

describe('storage', () => {
  const st = (uid, claims) => (uid ? env.authenticatedContext(uid, claims) : env.unauthenticatedContext()).storage();
  const img = { contentType: 'image/png' };
  it('user deletes own avatar only', async () => {
    await assertSucceeds(uploadBytes(ref(st('alice'), 'users/alice/avatar.jpg'), png, img));
    await assertFails(deleteObject(ref(st('bob'), 'users/alice/avatar.jpg')));
    await assertSucceeds(deleteObject(ref(st('alice'), 'users/alice/avatar.jpg')));
  });
  it('user uploads own avatar only, images only', async () => {
    await assertSucceeds(uploadBytes(ref(st('alice'), 'users/alice/avatar.jpg'), png, img));
    await assertFails(uploadBytes(ref(st('bob'), 'users/alice/avatar.jpg'), png, img));
    await assertFails(uploadBytes(ref(st('alice'), 'users/alice/evil.sh'), png, { contentType: 'text/x-sh' }));
  });
  it('only admin uploads thumbnails; signed-in users read them', async () => {
    await assertFails(uploadBytes(ref(st('alice'), 'thumbnails/v1.jpg'), png, img));
    await assertSucceeds(uploadBytes(ref(st('claimAdmin', { admin: true }), 'thumbnails/v1.jpg'), png, img));
    await assertSucceeds(getBytes(ref(st('alice'), 'thumbnails/v1.jpg')));
    await assertFails(getBytes(ref(st(null), 'thumbnails/v1.jpg')));
  });
});
