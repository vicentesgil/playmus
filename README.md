# PlayMus - Flutter + Firebase MVP

PlayMus is an MVP for organising games of mus, a Spanish card game. Players can create and join matches, manage their community and chat with each other. The front end is built with Flutter and stores its data in Firebase (Auth, Firestore and Storage).

## Repository structure

- `my_segunda_app/`: main Flutter application.
- `my_segunda_app/backend/`: Dart API prototype (Shelf + SQLite), kept for reference. The app talks to Firebase directly, so you do not need to run it.
- `my_segunda_app/tools/`: helper scripts, such as the postal code importer.

## Key features

- Sign up and sign in with email/password or Google Sign-In.
- Player profile with photo, contact details and location.
- Real-time community: friends, requests, blocks and ranking stay in sync through `watchCommunity()`.
- Match management with automatic refresh, filtering of expired matches (more than 1h without filling up) and result confirmation.
- Chat: direct messages between players and a chat inside each match, with names and avatars.
- Image uploads to Firebase Storage, with graceful fallback when the network returns errors (e.g. 429).

## Requirements

- Flutter 3.19 or later.
- Dart SDK 3.x (bundled with Flutter).
- Firebase CLI (optional, to deploy rules or use emulators).
- A Firebase project configured for iOS/Android/Web.

## Setup

1. **Flutter dependencies**
   ```bash
   cd my_segunda_app
   flutter pub get
   ```

2. **Firebase**
   - `firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist` and the local database are not included. Run `flutterfire configure` with your own Firebase project before building the app.
   - Review `firestore.rules` and `storage.rules`, then deploy them:
     ```bash
     firebase deploy --only firestore:rules,storage:rules
     ```
   - To use emulators, run `firebase emulators:start` and update `ApiClient.baseUrl` if you change the endpoints.

3. **Client**
   - `my_segunda_app/lib/services/api_client.dart` holds the main logic against Firestore and Firebase Auth.

## Run the app

```bash
cd my_segunda_app
flutter run
```

- Emulators and physical devices may need network settings (e.g. `10.0.2.2` to reach local services).
- Run `flutter analyze` and `flutter test` to validate changes.

## Postal codes (Firestore)

The app uses the Firestore `locations` collection to suggest where to play.

1. Put a CSV with the columns `codigo_postal`, `localidad` and `provincia` in `my_segunda_app/tools/data/spain_postal_codes.csv`.
2. Install the script dependencies:
   ```bash
   cd my_segunda_app
   npm install firebase-admin csv-parser
   ```
3. Point to your Firebase service account:
   ```bash
   export GOOGLE_APPLICATION_CREDENTIALS="/path/to/serviceAccount.json"
   ```
4. Run the seeder:
   ```bash
   node tools/seed_postal_codes.js
   ```

## Notes

- Matches refresh through streams (`watchMatches`).
- Before going to production, review security limits (rate limiting, file sizes, chat clean-up) and consider moving logic to Cloud Functions or a dedicated backend.
