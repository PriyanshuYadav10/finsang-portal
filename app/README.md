# Finsang 360° app (Flutter)

One app for everyone, using the same portal API as the website (`https://portal.finsang.in`):

- **Visitors:** home, programs and program details, track finder quiz, apply, track an application, verify a certificate, contact, AI assistant.
- **Students:** dashboard, course journey (video lessons, sequential modules, study materials), quizzes and mock tests, assignments with file/link submission, profile and documents, certificate, placement and jobs, announcements, GPS check-in / check-out.
- **Teachers, HR and admins:** overview, applications (approve / reject), students, reviews (evaluate submissions), messages, attendance check-ins, announcements. The tabs follow the access an admin gave the account in **Staff, Roles & Access**. Programs, website content, certificates, placement, settings and staff roles stay in the website admin console.

## Run it

```bash
cd app
flutter create . --platforms=android,ios   # once, creates the android/ and ios/ folders
flutter pub get
flutter run
```

After `flutter create`, add the location permissions the check-in needs:

**Android** (`android/app/src/main/AndroidManifest.xml`, inside `<manifest>`):
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```
Also set `android:usesCleartextTraffic="false"` (default) because the portal uses HTTPS.

**iOS** (`ios/Runner/Info.plist`):
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Finsang uses your location only to check you in and out at the centre.</string>
```

## Build

```bash
flutter build apk --release        # Android APK
flutter build appbundle --release  # Play Store
flutter build ios --release        # needs Xcode and an Apple developer account
```

## Server address

The app connects to `https://portal.finsang.in`. To point it elsewhere (for example a test site) use **More → Settings → Server address**, or change `kDefaultBaseUrl` in `lib/core/api.dart`.

## Tests

```bash
flutter test
```
