# 360HELM — Firestore data model

Designed for **all phases** now so later phases add code, not migrations.
Rules: [`firebase/firestore.rules`](../firebase/firestore.rules) ·
Indexes: [`firebase/firestore.indexes.json`](../firebase/firestore.indexes.json)

```
users/{uid}                 viewer profile                       (owner r/w, admin r)
admins/{uid}                roles: {owner?, grantedBy, grantedAt} (self/admin r; admin create/delete, owner protected)
categories/{categoryId}     Concerts, Cars, Work, Travel…        (signed-in r, admin w)
people/{personId}           artists, bands, people, companies    (signed-in r, admin w)
videos/{videoId}            recorded videos + lives + replays    (signed-in r if published, admin w)
videos/{id}/viewers/{uid}   live presence heartbeat              (signed-in r, owner w)
videos/{id}/likes/{uid}     {uid, createdAt} one per user        (viewers r, owner create/delete)
videos/{id}/comments/{cid}  {uid, authorName, authorPhoto, text≤300, createdAt} (author/admin delete)
video_stats/{videoId}       {views, shares, peakViewers}         (clients +1 only; peak = server)
app_config/{docId}          reserved for future settings         (signed-in r, admin w)
notifications/{id}          push requests → Cloud Function       (admin only)
```

## `users/{uid}` — phase 1 ✅

| field | type | notes |
|---|---|---|
| displayName | string? | |
| email | string? | |
| phoneNumber | string? | E.164 |
| photoUrl | string? | provider photo or `users/{uid}/avatar.jpg` in Storage |
| providers | string[] | `password`, `google.com`, `apple.com`, `phone` |
| locale | string? | `en` / `ar` |
| blocked, blockedAt | bool, timestamp | set by an admin; blocked users get no content (rules) |
| isPremium | bool | always `false` for now. **Only the backend** may set it (RevenueCat webhook later); rules block clients |
| createdAt, lastLoginAt, updatedAt | timestamp | server timestamps |

## `categories/{categoryId}` — phase 2 / 4

| field | type | notes |
|---|---|---|
| nameEn | string | "Concerts" |
| nameAr | string | "حفلات" |
| icon | string | Material icon key, e.g. `music_note`, `directions_car` |
| coverUrl | string? | Storage `categories/{id}.jpg` |
| order | number | drag-to-reorder in admin panel writes this |
| isVisible | bool | hide without deleting |
| createdAt, updatedAt | timestamp | |

## `videos/{videoId}` — phase 2–5

One collection for recorded videos **and** lives, so an ended live *is*
already a replay: the admin flips `status` from `live` to `ended` and it stays
in its category.

| field | type | notes |
|---|---|---|
| title, titleAr | string | `titleAr` optional; app falls back to `title` |
| description, descriptionAr | string | |
| categoryId | string | → `categories/{id}` |
| thumbnailUrl | string | Storage `thumbnails/{videoId}.jpg` (or YouTube thumbnail) |
| type | string | `recorded` \| `live` |
| status | string | `scheduled` → `live` → `ended` for lives; `ready` for recorded |
| isPublished | bool | drafts are invisible to viewers (**queries must filter on it**) |
| isFeatured | bool | Home "featured" carousel |
| source | map | **video-provider abstraction**, see below |
| projection | string | `equirectangular` (default) \| `flat` |
| stereo | string | `mono` (default) \| `top_bottom` \| `left_right` |
| durationSec | number? | recorded / replay |
| viewerCount | number | live only; updated by backend (phase 5) |
| scheduledAt, startedAt, endedAt | timestamp? | lives |
| publishedAt, createdAt, updatedAt | timestamp | |
| commentsEnabled | bool | default true; admin can turn comments/live chat off |
| reminderSent | bool | set by the server after the "starts in 15 min" push |
| peopleIds | string[] | optional, → `people/{id}` (who's in the video) |
| searchKeywords | string[] | lowercase words of title/titleAr for simple search |
| access | string | `free` (default) \| `premium` — **not enforced yet** (RevenueCat later) |

### `people/{personId}` (optional "featuring")

| field | type | notes |
|---|---|---|
| name, nameAr | string | `nameAr` optional |
| type | string | `artist` \| `band` \| `person` \| `company` |
| photoUrl | string? | Storage `people/…` |

Deleting a person also removes their id from every video (one batch).

### `source` — swap YouTube for your own server without touching the UI

```jsonc
// Phase 1–5: Insta360 → YouTube Live 360
{ "provider": "youtube", "youtubeId": "dQw4w9WgXcQ" }

// Future: Mux
{ "provider": "mux", "playbackId": "abc123", "signed": false }

// Future: AWS IVS / any HLS origin
{ "provider": "hls", "url": "https://…/master.m3u8" }
```

The app maps `source.provider` → a `VideoSource` implementation behind one
`VideoPlayerAdapter` interface (phase 3). Adding Mux/IVS = one new adapter
class + admin form option; screens, Firestore queries and rules don't change.

## How the app reads the catalog

The app subscribes **once** to `videos where isPublished == true` and to
`categories orderBy order`. Live now, featured, category rows and search are all
computed on the phone. With one publisher the catalog stays small, so this
costs one listener per user and needs **no composite indexes**.

## `videos/{id}/viewers/{uid}`: live viewer count

While watching a live video, the app writes `{lastSeen: serverTime}` every
30 s and deletes it on exit. The count is an aggregate `count()` of docs with
`lastSeen` in the last 75 s, refreshed every 20 s (one cheap aggregation read).
Rules allow a user to write only their own doc, only that field, and only the
server time.

## `notifications/{id}` — phase 5

`{ title, body, videoId?, topic: "live", createdAt, sentAt?, error? }` — the
admin creates the doc; a Cloud Function (Blaze plan) sends it to the FCM topic
`live` that every device subscribes to, then writes `sentAt`.

## Storage layout

```
users/{uid}/avatar.jpg        owner writes, signed-in reads, ≤ 5 MB images
thumbnails/{videoId}.jpg      admin writes, signed-in reads, ≤ 10 MB images
categories/{categoryId}.jpg   admin writes, signed-in reads, ≤ 10 MB images
```

## Future: premium content (RevenueCat — not built yet)

- RevenueCat webhook → Cloud Function sets `users/{uid}.isPremium` (rules
  already block clients from touching it) and/or a custom claim `premium`.
- `videos.access == "premium"` items show a lock; for real protection the
  playable `source` moves to `videos/{id}/private/source`, readable only when
  `request.auth.token.premium == true`. YouTube IDs are public anyway, so
  this matters once you move to Mux/IVS with signed URLs.
