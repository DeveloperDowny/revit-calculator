# Revit Calculator

Android app (Flutter) that works out how much Revit an item needs.

- Number of gross = item weight (kg) × 1000 ÷ weight of 1 gross (g)
- Revit needed (g) = number of gross × Revit per gross (default 4 g)

Tap **Calculate** to see the answer. Past answers are saved under the
history icon (top right). Input boxes reset each time the app opens.

Package ID: `com.welabs.revitcalculator`

## Build on your laptop

```sh
flutter pub get
flutter test                 # optional: run the checks
flutter build apk --release
```

The APK is created at `build/app/outputs/flutter-apk/app-release.apk`.
Copy it to your phone and open it to install. You may need to allow
"Install unknown apps" for your file manager.

To install straight to a phone connected by USB: `flutter install`.

## App icon

The icon images are in `assets/icon/`. If you change them, run:

```sh
dart run flutter_launcher_icons
```
