# Firebase Setup Instructions

## 1. Install Dependencies
Run the following command to install all dependencies:
```bash
flutter pub get
```

## 2. Firebase Project Setup

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Create a new project or select an existing one
3. Enable Authentication:
   - Go to Authentication > Sign-in method
   - Enable Email/Password authentication

4. Enable Firestore Database:
   - Go to Firestore Database
   - Create database in production mode
   - Choose your preferred location

5. Enable Firebase Storage:
   - Go to Storage
   - Get started (if not already enabled)
   - Choose your preferred location
   - Set up security rules (see below for CORS configuration)

## 6. Firebase Storage Security Rules

Add these security rules to allow authenticated users to read/write:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /player_images/{userId}/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

## 7. Firebase Storage CORS Configuration (Important for Web)

For web apps, you need to configure CORS to allow image loading. Run this command in your terminal (replace `YOUR_BUCKET_NAME` with your Firebase Storage bucket name):

```bash
gsutil cors set cors.json gs://YOUR_BUCKET_NAME
```

Create a `cors.json` file with this content:

```json
[
  {
    "origin": ["*"],
    "method": ["GET", "HEAD"],
    "maxAgeSeconds": 3600
  }
]
```

Or configure CORS via Firebase Console:
1. Go to Firebase Console > Storage
2. Click on the Settings/Configuration tab
3. Scroll to "CORS configuration"
4. Add the CORS configuration to allow GET requests from your domain

## 3. Add Firebase to Flutter App

### For Web:
1. In Firebase Console, go to Project Settings
2. Under "Your apps", click the web icon (`</>`)
3. Register your app with a nickname
4. Copy the Firebase configuration
5. Create `lib/firebase_options.dart` using FlutterFire CLI:
   ```bash
   flutterfire configure
   ```
   Or manually create the file with your Firebase config.

### For Android/iOS:
Follow the FlutterFire setup guide for your platform:
- [Android Setup](https://firebase.flutter.dev/docs/installation/android)
- [iOS Setup](https://firebase.flutter.dev/docs/installation/ios)

## 4. Firestore Indexes

The app uses Firestore queries that may require composite indexes. When you run the app, Firebase will provide links to create the required indexes in the Firebase Console.

## 5. Run the App

```bash
flutter run
```

## Features Implemented

✅ Firebase Authentication (Email/Password)
✅ Tournament Management
✅ Team Management with Player Creation
✅ Player Management with Photos
✅ Player Details (Batsman/Bowler, Batting/Bowling Style)
✅ Match Management
✅ Live Scoring with Runs and Wickets
✅ Image Upload to Firebase Storage

