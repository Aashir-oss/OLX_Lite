# OLX Lite
A Flutter marketplace app like OLX, built for buying and selling items in Pakistan.
Users can browse ads, search and filter, post their own ads with photos and video, chat with sellers, and make voice and video calls inside the app.

## Features

- Sign up / Sign in with email and password
- Sign in with Google
- Forgot password with email reset link
- Browse ads on Home with pagination and pull-to-refresh
- Search, categories, and filters (city, price, condition, sort)
- Post an ad with photos (max 6) and video (max 30 seconds, required)
- Ad details with seller info, rating, and Best Seller badge
- Favourites
- My Ads with Remove Ad (sold / delete reasons)
- In-app chat with date separators, suggestion chips, and unread counts
- Voice and video calls with incoming call screen
- Buyer rating for sellers after a sale
- Location picker with GPS and 65 Pakistan cities

## Tech Stack

- Flutter 3.50.1, Dart
- Firebase Auth and Cloud Firestore
- Firebase Cloud Messaging (FCM)
- Cloudinary (free tier) for photo and video uploads
- Agora RTC Engine for voice and video calls
- Provider for state management

## Project Structure
lib/
main.dart
models/
screens/
services/
theme/
widgets/
android/
assets/
## Setup
## 1: clone and install

```bash
git clone https://github.com/<your-username>/olx-lite.git
cd olx-lite
flutter pub get

## 2.FLutter
Create a Firebase project in the Firebase Console.
Add an Android app with package name com.example.olx_lite.
Download google-services.json and put it in android/app/.
Copy the Firebase values into lib/services/firebase_service.dart:
apiKey
appId
messagingSenderId
projectId
storageBucket
Enable Email/Password and Google sign-in in Firebase Auth.
Create the Firestore composite index for ads: isSold Ascending + createdAt Descending.

## 3. Cloudinary
Create a free Cloudinary account.
Create an Unsigned upload preset named olx_lite.
Set your cloud name in lib/services/ad_service.dart:
_cloudinaryCloudName
_cloudinaryPreset

## 4. Agora Calls
Create a free Agora project.
Set your App ID in lib/services/call_service.dart.
Paste your Agora Primary Certificate in the same file. Do not share it or commit it to a public repo.

*RUN*
flutter run
*Build Debug APK*
flutter clean
flutter pub get
flutter build apk --debug

*The APK is created at:
build/app/outputs/flutter-apk/app-debug.apk
Use the debug APK for testing. A release APK needs its own SHA-1 key added in Firebase before Google sign-in will work.

Notes
No payment, delivery, or paid verification features.
Seller phone numbers are hidden. Buyers contact sellers only through in-app chat.
Push notifications for calls when the app is fully closed need a Cloud Functions server (Blaze plan). Without it, calls ring only when the app is open or in the background.

License
This project is for learning and personal use.

Replace `<your-username>` with your GitHub username before you push it.
