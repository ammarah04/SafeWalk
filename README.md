# SafeWalk

Walk without worry. SafeWalk is a personal safety app for walking, built with Flutter and Firebase.

## Features

- Sign up, log in and reset your password (Firebase Authentication)
- Trusted contacts: up to 5, with tags, and you can pause a contact
- Walk mode: live map, timer, route, and a destination flag with a "You have arrived" alert
- Safety check-ins: a scheduled "Are you okay?" prompt, plus a prompt when you stop moving. You choose how often in Profile
- SOS: 5-second countdown you can cancel, then an SMS with your Google Maps link goes to your active contacts (Android phone), with manual SMS as a backup
- Walk history: duration, distance, route map, and delete
- Lost phone: your last saved location on a map, and a way to log out the lost phone
- Light and dark mode

## Built with

Flutter, Dart, Firebase Authentication, Cloud Firestore, flutter_map (OpenStreetMap), geolocator, telephony_sms, url_launcher, google_fonts, shared_preferences

## Getting started

1. Install Flutter and clone this repo.
2. Run `flutter pub get`.
3. To use your own Firebase project, create one, turn on Email/Password sign-in and Firestore, then run `flutterfire configure`.
4. Run `flutter run -d chrome`, or connect an Android phone and run `flutter run`.

Automatic SMS only works on a real Android phone with a SIM card.

## Known limitations

- Safety check-ins only run while the app is open on screen
- Contacts receive an SMS with a location link, not a live tracking feed
- Ringing or locking a lost phone is not supported (use Google Find Hub)
- Location accuracy depends on the device. Laptops are much less accurate than phones

## Author

Ammarah ([@ammarah04](https://github.com/ammarah04))