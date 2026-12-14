
# ARQuest

## Project Overview

ARQuest is a mobile treasure hunt application developed using Flutter and Firebase for CSC 4360 Mobile App Development at Georgia State University.

The application allows users to generate treasure hunts, follow clues, explore locations, earn points, take photos, and track their game progress.

## Team Members

| Name | Responsibility |
| --- | --- |
| Jihun Kim | Backend Development, Firebase, AI Logic, Testing, and Integration |
| Cassie Nguyen | Frontend Development, UI/UX, Navigation, Camera, and Map Interface |

## Main Features

- User registration and authentication
- User profiles and preferences
- AI-based treasure hunt generation
- Easy, Medium, and Hard difficulty levels
- GPS-based clue discovery
- Map Mode and Camera Mode
- Game progress and scoring
- Photo capture and Firebase Storage
- Leaderboard services
- Hunt completion notifications
- Firebase security rules

## Technologies Used

### Frontend

- Flutter
- Dart
- Material Design
- Flutter Map
- OpenStreetMap
- Geolocator
- Camera

### Backend

- Firebase Authentication
- Cloud Firestore
- Firebase Storage
- Cloud Functions
- Firebase Cloud Messaging
- Firebase Remote Config
- Firebase Analytics
- Firebase Crashlytics
- Node.js 22
- JavaScript

## System Architecture

The Flutter application communicates with Firebase services through dedicated service classes.

Cloud Functions handle hunt publishing, game progress, scoring, leaderboard synchronization, device registration, and completion notifications.

Firestore and Storage security rules protect user information and prevent unauthorized changes.

## Project Structure

```text
lib/
├── ai/
├── config/
├── manual_tests/
├── models/
├── screens/
├── services/
├── firebase_options.dart
└── main.dart

functions/
├── index.js
├── package.json
└── package-lock.json

docs/
firestore.rules
storage.rules
firebase.json
AI_Usage_Log.md
README.md
```

## Firebase Configuration

Firebase Project ID: arquest-d1890

| Service | Emulator Port |
| --- | --- |
| Authentication | 9099 |
| Firestore | 8080 |
| Cloud Functions | 5001 |
| Storage | 9199 |
| Emulator UI | 4000 |

## Installation and Setup

### Requirements

- Flutter SDK
- Android SDK
- Android Emulator
- Node.js 22
- Java JDK compatible with Firebase Emulator Suite
- Firebase CLI

### 1. Clone the Repository

```bash
git clone -b main https://github.com/Kanon-Yasuda/MAD_Project2_ARQuest.git
cd MAD_Project2_ARQuest
```

### 2. Install Dependencies

```bash
flutter pub get
cd functions
npm ci
cd ..
```

### 3. Start Firebase Emulators

Run the following command in a separate terminal:

```bash
firebase emulators:start --only auth,firestore,functions,storage --project arquest-d1890
```

Keep the emulator terminal running while using the application.

Firebase Emulator UI:

http://localhost:4000

### 4. Run the Application

Start an Android virtual device and run:

```bash
flutter devices
flutter run --dart-define=USE_FIREBASE_EMULATORS=true
```

The local emulator configuration uses 10.0.2.2 to connect the Android virtual device to the host computer.

Create a new test account before starting a treasure hunt.

## How to Play

1. Register or log in.
2. Select Start Hunt.
3. Choose a difficulty and game mode.
4. Generate a treasure hunt.
5. Start the hunt.
6. Follow the clues and check your location in Map Mode.
7. Earn points by completing clues in order.
8. View game progress and results.

Camera Mode supports camera preview and photo storage.

## AI Quest Generation

ARQuest uses a rule-based AI approach to generate treasure hunts from location metadata and predefined templates.

The generator checks location accessibility, prohibited locations, boundaries, difficulty, and clue order.

| Difficulty | Clues | Points per Clue | Total Points |
| --- | --- | --- | --- |
| Easy | 3 | 50 | 150 |
| Medium | 5 | 75 | 375 |
| Hard | 7 | 100 | 700 |

### AI Evaluation

The rule-based generator was compared with a random baseline using 100 seeds per difficulty for each method.

| Difficulty | Rule-Based Distance | Random Baseline | Reduction |
| --- | --- | --- | --- |
| Easy | 211.63 m | 468.31 m | 54.81% |
| Medium | 469.98 m | 822.42 m | 42.85% |
| Hard | 750.84 m | 1170.75 m | 35.87% |

Both methods passed the synthetic location safety and quest constraint checks. The rule-based generator produced shorter routes but generally had lower route novelty.

The evaluation uses synthetic location metadata and straight-line distances, not verified walking routes.

Evaluation results are available in:

docs/testing/ai_evaluation_results.txt

To run the evaluation:

```bash
dart run lib/manual_tests/ai_evaluation_test.dart
```

## Security and Privacy

- Users can access their own private profile and progress data.
- Only hunt owners can modify their draft hunts.
- Published hunts are validated by Cloud Functions.
- Game scores are controlled by server-side logic.
- Repeated clue completion does not award additional points.
- Leaderboard participation is optional.
- Uploaded photos are private by default.
- Unauthorized Firestore and Storage operations are restricted.

## Testing

Backend services were tested individually using manual test applications and Firebase services.

The frontend and backend were also integrated and tested on an Android emulator.

### Final Map Mode Integration Test

Test Date: December 13, 2026

| Test | Result |
| --- | --- |
| User registration and login | Passed |
| AI quest generation | Passed |
| Hunt publishing | Passed |
| Map loading | Passed |
| GPS location updates | Passed |
| Out-of-range clue rejection | Passed |
| Clue 1 completion | Passed |
| Clue 2 completion | Passed |
| Clue 3 completion | Passed |
| Final score: 150 points | Passed |
| Firestore progress persistence | Passed |
| Camera preview and photo storage | Passed |

The final Map Mode test confirmed that all three clues were completed and the final score of 150 points was stored in Firestore.

Flutter analysis reported zero errors, zero warnings, and two deprecation notices related to map attribution widgets.

## Build an Android APK

For the local emulator demonstration:

```bash
flutter build apk --debug --dart-define=USE_FIREBASE_EMULATORS=true
```

APK output:

build/app/outputs/flutter-apk/app-debug.apk

This APK requires an Android virtual device and the Firebase Emulator Suite running on the host computer. It is not a standalone production APK.

## Current Limitations

- Production Cloud Functions deployment has not been completed.
- Full gameplay integration was tested using local Firebase Emulators.
- The current AI location dataset contains synthetic test locations.
- Map Mode currently uses GPS-based discovery rather than a fully virtual exploration system.
- Camera Mode supports photo capture and storage, but full AR discovery and overlay functionality remain incomplete.
- Some backend services are implemented and tested separately but are not fully connected to the frontend.
- iOS runtime behavior has not been fully tested.
- GPS spoofing prevention and real-world location safety require further development.

## AI Usage Disclosure

ChatGPT was used to assist with implementation, debugging, testing, documentation, and technical explanations.

AI-generated contributions, implementation decisions, testing results, and limitations are documented in AI_Usage_Log.md.

## Repository

https://github.com/Kanon-Yasuda/MAD_Project2_ARQuest

Final integrated branch: main

Course: CSC 4360 - Mobile App Development

Georgia State University
