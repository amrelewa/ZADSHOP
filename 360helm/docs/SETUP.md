# 360HELM — Setup guide (macOS)

Do these steps once, in order. Anything marked **🖐 Manual** happens in a web
console or in Xcode; everything else is a terminal command run from the
`360helm/` folder.

> Bundle ID / package name on **both** platforms: **`com.helm360.app`**
> (Android IDs can't start with a digit, so `com.360helm…` isn't allowed).
> If you want a different one, change it *before* step 2.

---

## 0. Install the tools (one time)

```bash
# Homebrew (skip if you have it): https://brew.sh
brew install --cask flutter          # Flutter SDK (3.50+)
brew install node                    # for the Firebase CLI
npm install -g firebase-tools        # `firebase` command
dart pub global activate flutterfire_cli
echo 'export PATH="$PATH:$HOME/.pub-cache/bin"' >> ~/.zshrc && source ~/.zshrc
```

- **Xcode** (App Store) → open it once, accept the licence, then
  `sudo xcodebuild -runFirstLaunch`.
- **Android Studio** → *More Actions → SDK Manager*: install the latest SDK +
  command-line tools; *Virtual Device Manager*: create a Pixel emulator.
- Run `flutter doctor` until iOS and Android both show ✓.

## 1. Get the code

```bash
git clone https://github.com/amrelewa/ZADSHOP.git
cd ZADSHOP
git checkout claude/360helm-flutter-setup-xeczb4
cd 360helm
flutter pub get
flutter run        # before Firebase: shows "Firebase is not configured yet" — expected
```

## 2. Create the Firebase project — 🖐 Manual + terminal

1. 🖐 <https://console.firebase.google.com> → **Add project** → name `360helm`
   (Google Analytics: optional).
2. 🖐 **Billing plan.** Auth + Firestore work on the free *Spark* plan, but:
   - **Cloud Storage** (profile photos, thumbnails) needs the *Blaze* plan for
     new projects;
   - **Cloud Functions** (phase 5 "We're live" push) need *Blaze* too.

   Blaze is pay-as-you-go *with the same free quota*; a small app like this
   normally costs $0. Upgrade, then **Google Cloud console → Billing → Budgets
   & alerts → create a $5 budget alert** so you're never surprised.
3. 🖐 **Build → Authentication → Get started**, then on *Sign-in method*
   enable **Email/Password**, **Google**, **Apple** and **Phone**.
   (Enable Google *before* the next command, so its client IDs get generated.)
4. Terminal — link the app to Firebase:

   ```bash
   firebase login
   flutterfire configure \
     --project=<your-firebase-project-id> \
     --platforms=ios,android \
     --ios-bundle-id=com.helm360.app \
     --android-package-name=com.helm360.app
   ```

   This creates `lib/firebase_options.dart` (replacing the placeholder),
   `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`,
   and adds the Google Services Gradle plugin.
   **Re-run this command whenever you add an SHA fingerprint or enable a new
   sign-in provider.**

## 3. Firestore + Storage — 🖐 Manual + terminal

1. 🖐 **Build → Firestore Database → Create database** → *production mode* →
   pick a location near your viewers (e.g. `eur3` for Europe/Middle East).
   ⚠️ The location can't be changed later.
2. 🖐 **Build → Storage → Get started** (same location).
3. Deploy the security rules and indexes in this repo:

   ```bash
   firebase use <your-firebase-project-id>
   firebase deploy --only firestore:rules,firestore:indexes,storage
   ```

   Rules summary: viewers can only *read* content and edit their *own*
   profile; only the admin can write content. They're covered by 15
   automated tests (`cd firebase/rules-test && npm install && npm test`).

## 4. Run on simulators

```bash
open -a Simulator               # iOS
flutter run                     # pick the device
flutter run -d emulator-5554    # Android emulator (start it from Android Studio)
```

Email/password sign-up/sign-in works now. Google/Apple/Phone need steps 5–7.

## 5. Google sign-in

**Android** 🖐
1. Get your debug keystore fingerprints:
   ```bash
   keytool -list -v -alias androiddebugkey -keystore ~/.android/debug.keystore \
           -storepass android -keypass android | grep -E "SHA1|SHA256"
   ```
2. Firebase console → ⚙️ **Project settings → Your apps → Android app →
   Add fingerprint** → add **both** SHA-1 and SHA-256.
3. Re-run `flutterfire configure …` (step 2.4).
4. Later, for Play Store builds, also add the SHA-1/256 shown in
   *Play Console → Setup → App signing*.

**iOS** 🖐
1. Open `ios/Runner/GoogleService-Info.plist`, copy the value of
   **`REVERSED_CLIENT_ID`** (looks like `com.googleusercontent.apps.1234-abc`).
2. In `ios/Runner/Info.plist`, replace
   `com.googleusercontent.apps.REPLACE-WITH-REVERSED-CLIENT-ID` with it.

(The iOS client ID itself is read automatically from `firebase_options.dart`.)

## 6. Sign in with Apple

Needs a paid **Apple Developer Program** membership ($99/yr) — you need it
for the App Store anyway.

**a) iOS (required)** 🖐
1. <https://developer.apple.com/account/resources/identifiers> → **+** →
   *App IDs* → `com.helm360.app` → tick **Sign in with Apple** and
   **Push Notifications** → Save.
2. Xcode: `open ios/Runner.xcworkspace` → *Runner* target →
   **Signing & Capabilities** → choose your **Team** → **+ Capability**:
   - **Sign in with Apple**
   - **Push Notifications** (used for phone auth on iOS + phase 5)
   - **Background Modes** → tick **Remote notifications**
3. Firebase → Authentication → Sign-in method → **Apple** → enabled (no extra
   fields needed for iOS-only).

**b) Android (optional)** — Apple sign-in on Android opens a web page.
1. 🖐 Apple Developer → Identifiers → **+** → *Services IDs* → e.g.
   `com.helm360.app.signin` → enable Sign in with Apple → *Configure*:
   domain `<project-id>.firebaseapp.com`, return URL
   `https://<project-id>.firebaseapp.com/__/auth/handler`.
2. 🖐 Apple Developer → **Keys** → **+** → enable Sign in with Apple → download
   the `.p8` key (note the Key ID and your Team ID).
3. 🖐 Firebase → Apple provider → fill *Services ID*, *Team ID*, *Key ID*,
   *private key*.
4. In code: `lib/core/config/app_config.dart` → `appleSignInOnAndroid = true`.

## 7. Phone number sign-in (OTP)

**Development tip:** Firebase → Authentication → Sign-in method → Phone →
**Phone numbers for testing** → add e.g. `+1 650-555-1234` / code `123456`.
Test numbers never send a real SMS and work on simulators. Real SMS are
billed per message by Google (see Firebase pricing).

**Android** 🖐 — the SHA-256 from step 5 is required (Play Integrity). Without
it Firebase falls back to a reCAPTCHA web page.

**iOS** 🖐 — Firebase verifies the device with a silent push, falling back to reCAPTCHA:
1. Apple Developer → **Keys** → **+** → enable **Apple Push Notifications
   service (APNs)** → download the `.p8` (you can reuse one key for APNs and Apple sign-in).
2. Firebase → ⚙️ Project settings → **Cloud Messaging** → *Apple app
   configuration* → **Upload APNs auth key** (Key ID + Team ID). This same key
   powers the "We're live" push in phase 5.
3. reCAPTCHA fallback: Firebase → ⚙️ Project settings → *Your apps → iOS* →
   copy **Encoded App ID** (`app-1-1234…-ios-abcd…`) and replace
   `app-1-REPLACE-WITH-ENCODED-APP-ID` in `ios/Runner/Info.plist`.
4. The iOS **simulator** can't receive pushes → it uses reCAPTCHA (or use a
   test number). A real iPhone uses the silent push.

## 8. Make yourself the owner

Everyone who signs up is a **viewer**. You become the **owner** once, then
you promote other admins from inside the app.

1. Run the app and create your account (any method).
2. Pick **one** of the two methods:

   **A: console (quickest, no code):** 🖐 Firebase → Authentication → Users →
   copy your **User UID**. Then Firestore → **Start collection** `admins` →
   Document ID = *your UID* → field `owner`, type **boolean**, value **true** → Save.

   **B: script (also sets the admin custom claim):**
   ```bash
   # Firebase → ⚙️ Project settings → Service accounts → Generate new private key
   # Save it as tools/admin/service-account.json (git-ignored, never commit it)
   cd tools/admin && npm install
   node set-admin.mjs ./service-account.json you@example.com
   ```
3. In the app: **Profile** shows **Admin**, and **Admin panel → Users** lists
   everyone. Tap a user → **Make admin** / **Make viewer** / **Block**.
   - The owner can't be demoted or blocked, and an admin can't remove their own role.
   - Role changes apply instantly on the other person's phone.
   - Blocked users only see "Account suspended", and Firestore refuses them all content.

## 9. Run on your iPhone

Connect it by cable → Xcode → *Runner → Signing & Capabilities* → your Team →
`flutter run -d <iphone>` (on the phone: *Settings → General → VPN & Device
Management → trust* the developer the first time; *Settings → Privacy &
Security → Developer Mode → on*).

## 10. Push notifications ("360HELM is live now")

1. Do step 7 iOS 1–2 (upload the APNs key). Without it, iPhones get no pushes.
2. Deploy the Cloud Functions + indexes (Blaze plan required, step 2.2):
   ```bash
   cd functions && npm install && cd ..
   firebase deploy --only functions,firestore:rules,firestore:indexes,storage
   ```
   This deploys three functions:
   - `sendLiveNotification` sends your "We're live" pushes.
   - `liveHousekeeping` runs every minute: the "starts in 15 minutes" reminder
     for scheduled lives, and peak live viewers for the stats.
   - `cleanupDeletedUser` deletes a user's profile, photo, comments and likes
     when they delete their account.
3. Every phone that opens the app asks for notification permission and
   subscribes to the topic `live`. In the app: **Admin panel → Live → Send
   notification**. The function sends it and writes `sentAt` (or `error`) on
   the `notifications/{id}` document. Check that document if a push doesn't arrive.
4. Tapping the notification opens the live stream directly.

## 11. Going live from your Insta360

1. Insta360 app: **Live → YouTube**, choose **360°** and sign in with your
   channel. On YouTube Studio, set the stream to **Public** or **Unlisted** and leave
   **Allow embedding** on (the app plays it embedded).
2. Start streaming, then copy the watch link (e.g. `https://youtube.com/live/AbC123xyz_0`).
3. App: **Admin panel → Content → New video**: type **Live**, paste the
   link, pick a category, then Save. It appears as **SOON**.
4. **Live tab → Go live** (the LIVE NOW banner appears for everyone), then
   **Send notification**.
5. When you stop streaming, tap **End live**. It stays in its category as a
   **REPLAY** (YouTube keeps the recording at the same link).

Later, with your own server (Mux / AWS IVS), choose **Own server** and paste
the `.m3u8` URL. Everything else stays the same, and VR split-screen works for
those streams. The server must send `Access-Control-Allow-Origin: *`.

## 12. App Check (block requests that don't come from your app)

1. 🖐 Firebase → **App Check** → register both apps:
   - **Android:** Play Integrity. Also enable the **Play Integrity API** in
     Google Cloud console and add your SHA-256 (step 5).
   - **iOS:** **App Attest**. Xcode → Runner → Signing & Capabilities → + **App Attest**.
2. Run a **debug** build once. The console log prints an *App Check debug
   token*. Firebase → App Check → *Manage debug tokens* → add it (simulators and
   your dev phone need this).
3. Watch the **App Check → APIs** metrics for a few days. When ~100% of
   requests are "verified", press **Enforce** for Cloud Firestore, Storage and
   Authentication. ⚠️ Don't enforce before that, or older app versions will stop working.

## 13. Privacy policy & terms (required by both stores)

1. Open `docs/legal/privacy.html` and `docs/legal/terms.html`. Replace every
   `[BRACKETED]` placeholder: company name, address, country, contact emails.
   **Have a lawyer review them.** They're drafts based on what the app actually collects.
2. Upload them to your site as **https://360helm.com/privacy** and
   **https://360helm.com/terms**. The app links there from Profile and the
   sign-in screens (`lib/core/config/app_config.dart`).
3. App Store Connect: *App Privacy* → declare:
   - **Contact info:** name, email, phone.
   - **User content:** photos, comments.
   - **Identifiers:** user ID.
   - **Usage data:** product interaction.

   All are linked to the user, used for app functionality, **not** for tracking.
   Google Play: *Data safety* → the same. Also add the **account deletion URL**
   (Play requires a web link; a page telling users to use Profile → Delete account
   is enough).

## 14. Share links: `https://watch.360helm.com/v/{id}`

When someone shares a video, the link opens a page with the video's image,
title and description (that's also the preview WhatsApp, iMessage and X show).
Its **Watch in the app** button opens the app on that video, or the App Store /
Google Play if the app isn't installed. Once App Links / Universal Links are
verified (step 5), the link opens the app directly.

The page is served by the `watchPage` function (`functions/watch_page.js`)
through **Firebase Hosting** (free). Your main site 360helm.com is not touched;
everything lives on the subdomain `watch.360helm.com`.

1. Deploy:
   ```bash
   firebase deploy --only hosting,functions
   ```
   Test it on the default address first: `https://<project-id>.web.app/v/<videoId>`.
2. 🖐 Firebase → **Hosting** → **Add custom domain** → `watch.360helm.com`.
   Firebase shows DNS records (an `A`/`TXT` or `CNAME`). Add them where your
   domain's DNS is managed (your registrar or hosting panel). The SSL
   certificate is issued automatically, usually within an hour.
3. After the app is in the stores, put the real store links in
   `functions/watch_page.js` (`SITE.appStoreUrl`) and
   `hosting/public/index.html`, then deploy again.
4. **Android App Links** (open links straight in the app): in
   `hosting/public/.well-known/assetlinks.json`, replace the placeholders with
   the SHA-256 fingerprints from *Play Console → Setup → App signing* and your
   debug key (step 5).
5. **iOS Universal Links:** in
   `hosting/public/.well-known/apple-app-site-association`, replace
   `REPLACE_TEAM_ID` with your Apple Team ID. In Xcode: Runner → Signing &
   Capabilities → **+ Associated Domains** → `applinks:watch.360helm.com`.
6. Check it:
   - Send yourself a link on WhatsApp: the preview shows the image and title.
   - Tap it on a phone with the app installed: the video opens.
   - Tap it on a phone without the app: the page shows the store buttons.

If someone isn't signed in yet, the app remembers the video and opens it right
after sign-in.

---

## ✅ Phase 2–5 acceptance checklist

- [ ] Admin panel: create 2–3 categories, reorder them by dragging, edit one cover image
- [ ] Add a recorded YouTube 360 video (any public 360 video link) → it shows in its category row
- [ ] Featured switch → appears in the Home carousel
- [ ] Search finds it by English and Arabic title
- [ ] Player: drag to look around, pinch to zoom, gyroscope button, recenter
- [ ] Add a Live video, Go live → LIVE NOW banner + viewer count on another phone
- [ ] Send notification → arrives on iPhone and Android (app closed); tapping it opens the stream
- [ ] End live → banner disappears, video shows REPLAY
- [ ] (Own server) an HLS stream plays and VR mode shows the split-screen
- [ ] (Own server) the quality button shows "Auto · 4K"; picking 1080p switches within a few seconds
- [ ] (Own server) airplane mode for 20 s mid-video → "Reconnecting…" → playback resumes on its own
- [ ] A new account is a **viewer** (no Admin badge, no admin panel)
- [ ] Admin → Users: make it admin → its Profile shows Admin within seconds; make it viewer again
- [ ] Block it → it sees "Account suspended"; unblock → back to normal
- [ ] Live: comments appear for everyone within a second; like shows hearts; share opens the share sheet
- [ ] Recorded video: comments sheet; long-press your own comment → delete; admin can delete any
- [ ] Admin: turn "Allow comments" off → viewers see "Comments are turned off"
- [ ] Schedule a live 20 min ahead → Home shows the countdown; push "starts in 15 minutes" arrives
- [ ] Live tab: **Go live & notify** → live + push in one tap
- [ ] Stats tab shows views / likes / comments / shares and peak viewers after a live
- [ ] Profile → Delete account (test account) → back to sign-in; its comments disappear
- [ ] Profile → Privacy policy / Terms open your website
- [ ] Shared link shows a preview (image + title) in WhatsApp; tapping it opens the video in the app
- [ ] Player: one-finger drag turns the view (no page zoom); gyro / VR buttons are always visible

## ✅ Phase 1 acceptance checklist

Tick these on a simulator **and** a real device:

- [ ] Splash animation → 3 onboarding slides (swipe and *Next*), *Skip* works
- [ ] Onboarding doesn't come back after the first launch
- [ ] Sign up with email → lands on Home "Hi <name>"
- [ ] Log out → log in with email; wrong password shows an error
- [ ] Forgot password → email arrives
- [ ] Google sign-in (iOS + Android)
- [ ] Apple sign-in (iOS)
- [ ] Phone sign-in with a test number, then a real number
- [ ] Profile: edit name + photo; changes persist after restarting the app
- [ ] Profile → Language → العربية: whole UI flips to RTL; restart keeps Arabic
- [ ] Firestore → `users/<uid>` document was created
- [ ] After step 8, Profile shows the **Admin** badge

## Troubleshooting

| Symptom | Fix |
|---|---|
| "Firebase is not configured yet" | Run step 2.4 (`flutterfire configure`). |
| Google sign-in on Android: `[16] Account reauth failed` / `developer error` | SHA-1/256 missing → step 5, then re-run `flutterfire configure`. |
| Google sign-in on iOS crashes immediately | URL scheme not set → step 5 iOS. |
| Phone auth on iOS: "Token mismatch" / no SMS | APNs key not uploaded or Push capability missing → step 7. |
| Apple sign-in: `AuthorizationError 1000` | *Sign in with Apple* capability missing in Xcode → step 6a. |
| `PERMISSION_DENIED` in logs | Rules not deployed → step 3.3. |
