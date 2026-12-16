# PlayMus

Flutter app for organising games of mus.

## Requirements

- Flutter 3.19+
- Dart 3.0+
- Firebase CLI configured for your project
- Node.js (for the helper scripts in `tools/`)

## Project setup

1. Install the Flutter dependencies:
   ```bash
   flutter pub get
   ```
2. Install the backend dependencies:
   ```bash
   cd backend
   dart pub get
   cd ..
   ```
3. Configure Firebase with your own credentials (Google Services, etc.).

## Seeding postal codes into Firestore

To load Spanish postal codes into the Firestore `locations` collection:

1. Install the dependencies:
   ```bash
   npm install firebase-admin csv-parser
   ```
2. Export the path to your Firebase service account:
   ```bash
   export GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccount.json
   ```
   On Windows PowerShell:
   ```powershell
   $env:GOOGLE_APPLICATION_CREDENTIALS="C:\path\to\serviceAccount.json"
   ```
3. Run the script:
   ```bash
   node tools/seed_postal_codes.js
   ```
   It stores each postal code in the `locations` collection, using `code` as the document ID.

## Run the app

```bash
flutter run
```

## Backend (optional)

`backend/` is a Shelf + SQLite server. To run it during development:

```bash
cd backend
dart run bin/server.dart
```

## Notes

- `LocationRepository` queries Firestore. If the `locations` collection is empty, there are no location suggestions until you run the seeding script.
- Adjust your Firestore security rules before running the script in production.
