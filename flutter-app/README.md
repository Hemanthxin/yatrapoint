# Saafera mobile app (Flutter)

A native Android and iPhone app for Saafera. It has its own screens, navigation and
features. It does **not** load the website in a WebView. Data comes from the Saafera
server through a JSON API (`/api/mobile/*` in the Next.js app, see `src/app/api/mobile`).

This replaces `../android-app` (Capacitor). Google Play and the App Store both rejected that
build because it only wrapped the website.

## What's in the app

| Tab / screen | What it does |
|---|---|
| **Home** | Search, quick links, trip types, popular destinations, upcoming festivals, one-day trips, road trips, hidden gems |
| **Explore** | All destinations, with search, state, budget and category filters, loading more as you scroll |
| **Destination page** | Photo gallery, budget, suggested days, fees, timings, best months, visitor guidelines, reviews, nearby places, save (heart), share, directions, booking link |
| **One-day trips** | Filter by distance and type. **Nearest to me** uses the phone's location. Detail page has highlights, a day plan and navigation |
| **Road trips** | Multi-day itineraries from Bangalore by state, shown as a day-by-day timeline. Can be saved |
| **Explore Bengaluru** | City places by kind (cafés, parks, temples…) with search |
| **Stays** | Hotels with city filter, sorting, prices and ratings |
| **Festivals** | Upcoming festivals with countdown, details and share |
| **Assistant (Pip)** | Chat with the Saafera assistant. Can use your location for "near me" questions |
| **Saved** | Saved places and saved road trips, synced with the website account |
| **Profile** | Edit name, privacy policy, terms, support, log out, **delete account** |

Sign-in: mobile number + password, or a one-time SMS code. Sign-up asks for separate
agreement to the privacy policy and the terms. People can also **browse as a guest**, with
no account. Both stores want that, and it lets reviewers try the app without a login.

## 1. Deploy the server first

The app calls `https://saafera.com/api/mobile/...`, so deploy the Next.js site with the new
`src/app/api/mobile` and `src/lib/mobile` folders **before** you send the app for review.
No new environment variables are needed. App sign-in tokens are signed with the existing
`AUTH_SECRET`.

Check it is live: open `https://saafera.com/api/mobile/home` in a browser. You should see JSON.

## 2. Install the tools (one time, Windows)

1. **Flutter SDK** (stable): https://docs.flutter.dev/get-started/install/windows/mobile
2. **Android Studio**. It installs the Android SDK and a JDK. In *SDK Manager*, also install
   *Android SDK Command-line Tools*.
3. In a new terminal run `flutter doctor --android-licenses`, then `flutter doctor`, and fix
   anything it lists for Android.

## 3. Run it on a phone

```
cd flutter-app
flutter pub get
flutter run            # with a phone plugged in (USB debugging on) or an emulator running
```

To test against your local site instead of saafera.com:
`flutter run --dart-define=API_BASE=http://10.0.2.2:3000` (emulator) or your PC's LAN IP
(real phone). Local `http` is blocked on Android release builds, so test it with `flutter run`.

## 4. Build for Google Play

The package name is `com.saafera.app`, the same as the existing Play listing, so this
upload **updates** that app. You must sign it with the **same upload key** as the earlier
uploads (the keystore used for `android-app`).

Create `flutter-app/android/key.properties` (git-ignored, never commit it):

```
storeFile=D:/path/to/your-upload.keystore
keyAlias=your-alias
storePassword=...
keyPassword=...
```

Then:

```
flutter build appbundle --release
```

Upload `build/app/outputs/bundle/release/app-release.aab` in the Play Console.

Before each new upload, raise the number after `+` in `pubspec.yaml` (`version: 2.0.0+3`).
Earlier builds used 1 and 2, so this one is 3.

**Lost the upload key?** In Play Console go to *Test and release → App integrity → Upload key →
Request upload key reset*.

### Play Console checklist

- **App content → Data safety**: the app collects name and phone number (account), approximate
  and precise location (only when the person asks, for "near me" and never stored), and reviews.
  Data is encrypted in transit. People can delete their account in the app (Profile → Delete account).
- **Account deletion URL**: `https://saafera.com/settings` (or the privacy page), plus the
  in-app option.
- **App access**: say the app can be used without signing in (Browse as guest). If you want the
  reviewer to try saving, also give a test mobile number and password.
- **Reply to the rejection**: say this is a rebuilt native Flutter app with native navigation,
  location features, saved trips, an assistant and account management. It is no longer a
  website wrapper.

## 5. Build for iPhone (needs a Mac)

You can't build iPhone apps on Windows. On a Mac with Xcode and Flutter installed:

```
cd flutter-app
flutter create --platforms ios --org com.saafera .     # adds the ios/ folder; leaves lib/ alone
dart run flutter_launcher_icons                         # app icons
```

Then:

1. Open `ios/Runner.xcworkspace` in Xcode. Under *Runner → Signing & Capabilities*, choose your
   team and set the **Bundle Identifier** to the one your App Store Connect app uses.
2. In `ios/Runner/Info.plist`, add the reason for location access (Apple rejects without it):
   ```xml
   <key>NSLocationWhenInUseUsageDescription</key>
   <string>Saafera uses your location to show trips and places near you.</string>
   ```
   Also set `CFBundleDisplayName` to `Saafera`.
3. `flutter build ipa --release`, then upload `build/ios/ipa/*.ipa` with the **Transporter** app
   or Xcode's *Organizer*.

### App Store Review notes (paste these in App Review Information)

> Saafera has been rebuilt as a native app in Flutter. It is no longer a web wrapper. It has native
> tab navigation, destination and trip browsing with filters, a day-by-day road trip planner,
> location-based "nearest to me" day trips, an in-app travel assistant, saved places and trips,
> and in-app account deletion. You can use every browsing feature without an account via
> "Browse as guest". Demo account: <mobile number> / <password>.

This covers the guidelines usually behind these rejections: 4.2 (minimum functionality / web
wrapper), 5.1.1(v) (account deletion in the app) and 5.1.1 (no forced sign-in to browse). The app
signs in only with a phone number, not Google or Facebook, so *Sign in with Apple* is not required.

## Project layout

```
lib/
  main.dart            app start, sign-in gate
  config.dart          server address, legal links
  theme.dart           colours and Material theme (light + dark)
  api/                 HTTP client (bearer token) and data models
  state/auth.dart      sign-in, sign-up, OTP, guest mode, delete account
  screens/             every screen
  widgets/             shared cards, loaders, detail-page layout
android/               Android project (package com.saafera.app)
assets/                app icon and logo
```
