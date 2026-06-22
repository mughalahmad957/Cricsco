# Debugging Match Creation Issues

## Problem
- Matches are not being saved to Firestore
- Match IDs are empty
- Matches collection doesn't exist in database

## Possible Causes

### 1. Firestore Security Rules
The most common issue is that Firestore security rules are blocking writes. Check your Firestore security rules in Firebase Console:

**Go to:** Firebase Console → Firestore Database → Rules

**Current rules might be:**
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if false;  // This blocks everything!
    }
  }
}
```

**Should be (for development):**
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;  // Allow authenticated users
    }
  }
}
```

**Or more secure (recommended):**
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Tournaments
    match /tournaments/{tournamentId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null && request.resource.data.createdBy == request.auth.uid;
      allow update, delete: if request.auth != null && resource.data.createdBy == request.auth.uid;
    }
    
    // Teams
    match /teams/{teamId} {
      allow read, write: if request.auth != null;
    }
    
    // Players
    match /players/{playerId} {
      allow read, write: if request.auth != null;
    }
    
    // Matches
    match /matches/{matchId} {
      allow read, write: if request.auth != null;
    }
    
    // Match Scores
    match /matchScores/{scoreId} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### 2. Check Console Logs
The app now has extensive logging. Check the console for:
- "Creating match with tournamentId: ..."
- "Match created successfully with ID: ..."
- "Error creating match: ..."
- "Loading matches for tournament: ..."
- "Loaded X matches"
- "Match ID: ..., Status: ..., Teams: ..."

### 3. Verify Authentication
Make sure you're logged in before creating matches. The app requires authentication.

### 4. Verify Tournament ID
Make sure the tournament ID is valid and not empty.

### 5. Verify Team IDs
Make sure both teams have valid IDs before creating a match.

## Testing Steps

1. **Check Firestore Rules:**
   - Go to Firebase Console
   - Navigate to Firestore Database → Rules
   - Update rules to allow authenticated writes

2. **Check Console Logs:**
   - Open browser/dev tools console
   - Try creating a match
   - Look for error messages or success logs

3. **Verify in Firebase Console:**
   - Go to Firestore Database → Data
   - Check if `matches` collection exists
   - Check if documents are being created

4. **Test Match Creation:**
   - Create a tournament
   - Add teams to the tournament
   - Try creating a match
   - Check console for errors

## What Was Fixed

1. ✅ Added logging to match creation
2. ✅ Added validation for team IDs and tournament ID
3. ✅ Added error handling with detailed messages
4. ✅ Added logging to match loading
5. ✅ Validated match ID before using it

## Next Steps

1. Update Firestore security rules (most likely fix)
2. Check console logs when creating a match
3. Verify you're authenticated
4. Try creating a match again



