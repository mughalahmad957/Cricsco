# Firebase Hosting Deployment Guide

This guide will help you deploy your Flutter web app to Firebase Hosting.

## Prerequisites

1. **Firebase CLI installed**: If not installed, run:
   ```bash
   npm install -g firebase-tools
   ```

2. **Firebase project set up**: Make sure you have a Firebase project created at [Firebase Console](https://console.firebase.google.com/)

3. **Logged in to Firebase**: 
   ```bash
   firebase login
   ```

## Step-by-Step Deployment

### Step 1: Initialize Firebase Hosting (if not already done)

```bash
cd /Users/apple/StudioProjects/nomadscric
firebase init hosting
```

When prompted:
- **Select an existing project**: Choose your Firebase project (nomadscric)
- **What do you want to use as your public directory?**: Enter `build/web`
- **Configure as a single-page app (rewrite all urls to /index.html)?**: Yes
- **Set up automatic builds and deploys with GitHub?**: No (unless you want CI/CD)
- **File build/web/index.html already exists. Overwrite?**: No

### Step 2: Build Flutter Web App

```bash
# Build the Flutter web app for production
flutter build web --release
```

This will create optimized production files in the `build/web` directory.

### Step 3: Deploy to Firebase Hosting

```bash
# Deploy to Firebase Hosting
firebase deploy --only hosting
```

### Step 4: Verify Deployment

After deployment, Firebase will provide you with a hosting URL like:
```
https://nomadscric.web.app
```
or
```
https://nomadscric.firebaseapp.com
```

## Quick Deploy Script

You can create a simple script to build and deploy in one command:

```bash
#!/bin/bash
flutter build web --release && firebase deploy --only hosting
```

Save this as `deploy.sh`, make it executable:
```bash
chmod +x deploy.sh
```

Then run:
```bash
./deploy.sh
```

## Troubleshooting

### If Firebase CLI is not installed:
```bash
npm install -g firebase-tools
```

### If you need to login:
```bash
firebase login
```

### If you need to select a different project:
```bash
firebase use --add
```

### If build fails:
- Make sure you have Flutter web support enabled:
  ```bash
  flutter config --enable-web
  ```
- Check for any errors in the build output

### If deployment fails:
- Verify your Firebase project ID is correct
- Check that you have proper permissions in Firebase Console
- Ensure `build/web` directory exists after building

## Additional Configuration

### Custom Domain (Optional)

1. Go to Firebase Console > Hosting
2. Click "Add custom domain"
3. Follow the instructions to verify your domain

### Environment Variables

If you need different configurations for different environments, you can use:
```bash
firebase use production
firebase use staging
```

## Firebase Hosting Configuration

The `firebase.json` file should look like this:

```json
{
  "hosting": {
    "public": "build/web",
    "ignore": [
      "firebase.json",
      "**/.*",
      "**/node_modules/**"
    ],
    "rewrites": [
      {
        "source": "**",
        "destination": "/index.html"
      }
    ]
  }
}
```

## Notes

- The first deployment may take a few minutes
- Subsequent deployments are faster as only changed files are uploaded
- Firebase Hosting provides free SSL certificates automatically
- Your app will be available globally via Firebase's CDN


