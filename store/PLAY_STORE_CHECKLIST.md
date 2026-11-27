# Play Store release checklist — NewsFlutt(Bangla)

## Done in the codebase (verified 2026-11-26)

| Item | Status |
|---|---|
| Application ID | `com.newsflutt.bangla` (permanent after first upload) |
| App name (launcher + Play) | `NewsFlutt(Bangla)` |
| targetSdk / minSdk | 36 / 24 (compileSdk 37 for current plugins) |
| Version | from `pubspec.yaml` → `version: 1.0.0+1` (bump `+N` every upload) |
| Release signing | reads `android/key.properties`; bundle build **refuses** debug key |
| R8 shrinking | enabled; release APK builds and runs |
| Launcher icon | adaptive + Android 13 themed (monochrome) layers |
| Play icon 512×512 | `store/play_icon_512.png` |
| Notification icon | monochrome `ic_stat_news` |
| INTERNET in release manifest | added (was missing before) |
| Cleartext HTTP | not allowed (all images forced to https) |

## Final merged permissions (from the release APK)

| Permission | Reason | Kind |
|---|---|---|
| INTERNET | download feeds/images | normal |
| POST_NOTIFICATIONS | new-story alerts, requested at runtime | runtime |
| VIBRATE | notification vibration | normal |
| WAKE_LOCK, ACCESS_NETWORK_STATE, RECEIVE_BOOT_COMPLETED | WorkManager background check | normal |
| FOREGROUND_SERVICE, FOREGROUND_SERVICE_SHORT_SERVICE | WorkManager internal `shortService` (never started by the app) | normal |

No location, camera, contacts, storage, phone or SMS permissions.

## Release artifacts (built 2026-11-26)

- **Upload bundle:** `release/NewsFlutt-Bangla-1.0.1+2.aab (latest; 1.0.0+1 kept for reference)` (signed with the upload key below)
- **Upload key:** `newsflutt-upload.jks` (project root), alias `upload`,
  SHA-256 `A8:ED:02:14:4F:3D:24:BE:F0:CD:B1:F0:96:67:B0:68:14:49:40:02:F7:F8:92:55:0E:13:09:AC:39:CA:03:75`
- **Passwords:** `android/key.properties`
- Listing text: `store/LISTING.md` · graphics: `store/`
- Regenerate graphics: `python3 tool/generate_brand_assets.py` / `tool/generate_store_graphics.py`

## Still on you

1. **Back up `newsflutt-upload.jks` + `android/key.properties`** outside this
   folder (password manager / encrypted drive). Both are git-ignored.
2. Put your support email in `store/PRIVACY_POLICY.md`, host it, paste the URL.
3. Play Console → create app → upload the `.aab` (Internal testing first is
   recommended) → keep **Play App Signing** on.
4. For every later upload, bump `version:` in `pubspec.yaml` (e.g. `1.0.1+2`).

## Play Console answers

**Data safety**
- Does the app collect or share user data? → **No**
- (All data stays on device; no accounts, analytics or ads.)
- Is data encrypted in transit? → **Yes** (HTTPS only)

**App content**
- Ads → **No ads**
- Target audience → 18+ (or 13+; general news)
- **News apps declaration** → **Yes, this is a news app.** Play's News policy
  asks for publisher/contact info in the listing; the app attributes every
  story to its publisher and links to the original article.
- Content rating questionnaire → News/Reference category; no user-generated
  content, no user communication.

**Foreground service** — if Play Console asks, the only type is WorkManager's
`shortService`; the app never starts a foreground service itself (the plugin
does not declare the restricted `dataSync` type).

## Known limitations to mention in testing notes

- RisingBD currently returns HTTP 403 to the app; it shows as failed and keeps
  cached stories.
- Jago News blocks article-page fetches, so its stories use a branded
  placeholder image.
- Background checks run ~every 30 min only when online and battery isn't low;
  Android may delay them further in Doze/battery-saver.
