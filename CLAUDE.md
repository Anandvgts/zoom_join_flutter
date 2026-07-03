# zoom_join_flutter — Claude Context

## Project
GeriCare Flutter app integrating Zoom Video SDK. Dual approach: native SDK (`flutter_zoom_videosdk`) + optional WebView path (React/Vite).

## Stack
- Flutter ≥3.0.0
- flutter_zoom_videosdk 1.14.0
- crypto 3.0.7 (HMAC-SHA256 JWT signing)
- webview_flutter 4.10.0 (Web SDK path)
- flutter_hooks 0.20.5 (video tile state)
- Android: min API 28, Java 17, multiDex
- iOS: platform 16.0+

## App ID
`com.gericare.zoom_join`

---

## Zoom SDK

### Auth — JWT (HMAC-SHA256)

Generated client-side in `lib/screens/join_screen.dart:32-65`.

**WARNING: sdkKey + sdkSecret hardcoded for dev. Never ship to production.**
Production path: move signing to a backend token server that calls Zoom's token API.

JWT fields:
- `app_key`: sdkKey
- `tpc`: session name
- `role_type`: 1 (participant)
- `user_identity`: random 10-char string per join
- `exp`: iat + 7200 (2-hour window)

### SDK Init
Called once on `JoinMeetingScreen` mount (`join_screen.dart:81-88`):
```dart
await _zoom.initSdk(InitConfig(domain: 'zoom.us', enableLog: true));
```

### Session Join
`join_screen.dart:90-105` — calls `_zoom.joinSession(JoinSessionConfig(...))` with JWT, session name, password, display name.

---

## Screen Flow

```
SdkSelectionScreen
  ├── [Flutter SDK] → JoinMeetingScreen → MeetingScreen
  └── [React SDK]  → ReactWebViewScreen (loads localhost:5173)
```

## Key Files

| File | Purpose |
|------|---------|
| [lib/main.dart](lib/main.dart) | Entry, Material3 theme, initial route |
| [lib/screens/sdk_selection_screen.dart](lib/screens/sdk_selection_screen.dart) | Choose native vs web SDK path |
| [lib/screens/join_screen.dart](lib/screens/join_screen.dart) | JWT generation + SDK init + join form |
| [lib/screens/meeting_screen.dart](lib/screens/meeting_screen.dart) | Video tiles, active speaker, audio/video controls |
| [lib/screens/react_webview_screen.dart](lib/screens/react_webview_screen.dart) | WebView loading Vite dev server |
| [android/app/build.gradle](android/app/build.gradle) | Android build config, Zoom AAR deps |
| [ios/Podfile](ios/Podfile) | iOS CocoaPods config |

---

## Platform Setup

### Android
```gradle
// android/app/build.gradle
minSdkVersion 28
multiDexEnabled true
compileOptions { sourceCompatibility/targetCompatibility JavaVersion.VERSION_17 }
kotlinOptions { jvmTarget = '17' }

// Zoom AAR (declared in build.gradle)
implementation "us.zoom.videosdk:zoomvideosdk-core:1.14.0"
implementation "us.zoom.videosdk:zoomvideosdk-videoeffects:1.14.0"
implementation "us.zoom.videosdk:zoomvideosdk-annotation:1.14.0"
```

### iOS
```ruby
# ios/Podfile
platform :ios, '16.0'
```
Camera + mic permissions required in `ios/Runner/Info.plist`.

---

## Common Commands

```bash
flutter pub get
flutter run -d android
flutter run -d ios
flutter build apk --release
flutter build ios --release
```

---

## Gotchas

1. **WebView dev server** — `ReactWebViewScreen` loads `http://localhost:5173`; on Android emulator use `10.0.2.2:5173`. Fails silently if Vite not running.
2. **JWT expiry** — 2-hour window. Expired token = silent join failure, no error surfaced to UI.
3. **flutter_hooks** — `MeetingScreen` uses hooks for video tile state. Don't mix with `setState` in same widget.
4. **ProGuard** — Release builds need Zoom SDK ProGuard rules. Check `flutter_zoom_videosdk` README for keep rules.
5. **No custom platform channels** — all native Zoom interaction goes through `flutter_zoom_videosdk` plugin APIs only.
6. **minSdk 28** — older Android devices unsupported; Zoom Video SDK requirement.

---

## Zoom SDK Version Upgrade

When upgrading `flutter_zoom_videosdk`:
1. Update version in `pubspec.yaml`
2. Match AAR version in `android/app/build.gradle`
3. Run `flutter pub get && cd ios && pod update && cd ..`
4. Test: join a session, check video tile renders, check leave/mute controls

---

## Security Notes

- Move sdkKey/sdkSecret to `.env` or backend before any production build
- Current role_type 1 = participant. Use 0 for host if needed.
- `user_identity` is random per session — expected behavior for anonymous joins
