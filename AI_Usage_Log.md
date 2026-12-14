# AI Usage Log

## Project Information

- Project: ARQuest
- Course: CSC 4360 Mobile App Development
- Student: Jihun Kim
- Role: Backend Developer
- AI Tool: ChatGPT
- Period: December 11–13, 2026

## Overview

During the development of ARQuest, I used ChatGPT as a development and learning assistant. I received help with technical explanations, Firebase configuration, code examples and implementation, debugging, testing, Git commands, and documentation.

I applied AI-assisted code to the project, configured the development environment, integrated the services, and performed testing using Flutter, Android Emulator, and Firebase.

---

## December 11, 2026

### 1. Firebase Configuration

- **AI Assistance:** Received guidance on connecting Flutter to Firebase, including installation commands and initialization code.
- **My Work:** Configured the Firebase project and connected it to the Flutter application.
- **Verification:** Firebase initialized successfully, and Flutter analysis passed.

### 2. Email and Password Authentication

- **AI Assistance:** Received implementation help and code for Firebase signup, login, logout, and password reset.
- **My Work:** Integrated the authentication service and tested different login scenarios.
- **Verification:** Tested account creation, login, logout, invalid passwords, and duplicate emails.

### 3. Google Sign-In

- **AI Assistance:** Received help with Google Sign-In configuration, SHA certificates, and authentication code.
- **My Work:** Configured Firebase settings and integrated Google Sign-In into the authentication service.
- **Verification:** Google login, logout, and repeated login worked on Android.

### 4. Password Reset

- **AI Assistance:** Received help with password recovery methods and manual test code.
- **My Work:** Requested a password reset email and updated the test account password.
- **Verification:** Successfully logged in using the new password.

### 5. Debugging and Security

- **AI Assistance:** Received troubleshooting guidance for emulator storage, Firebase API keys, import paths, and Dart formatting.
- **My Work:** Fixed development environment issues and removed hardcoded test credentials.
- **Verification:** Flutter analysis passed after the corrections.

### 6. Cloud Firestore Database

- **AI Assistance:** Received implementation help for user models, Firestore services, and database operations.
- **My Work:** Configured Firestore and integrated user profile functionality.
- **Verification:** All five user profile tests passed.

### 7. Firestore Security Rules

- **AI Assistance:** Received help with security rule implementation, deployment commands, and security test code.
- **My Work:** Applied ownership-based access restrictions to protect user profiles and game points.
- **Verification:** All six security tests passed.

### 8. Firestore Realtime Updates

- **AI Assistance:** Received explanations and test code for Firestore streams and real-time updates.
- **My Work:** Updated user information through Firebase Console and observed the application.
- **Verification:** The updated username appeared in the application.

### 9. Hunt and Clue Management

- **AI Assistance:** Received implementation support for hunt and clue models, Firestore services, clue ordering, and distance calculations.
- **My Work:** Integrated hunt creation, clue management, and publishing functionality.
- **Verification:** All eight functional tests passed.

### 10. Hunt Security and Validation

- **AI Assistance:** Received help with Firestore security rules, input validation, and cross-account test code.
- **My Work:** Applied hunt ownership restrictions and tested access using two different accounts.
- **Verification:** All 12 security and validation tests passed.

### 11. Security Test Debugging

- **AI Assistance:** Received troubleshooting suggestions for a Firestore permission-denied error.
- **My Work:** Updated authentication synchronization and added debugging information.
- **Verification:** All 12 security tests passed after the changes. The exact cause of the original error was not fully identified.

### 12. Game Progress Management

- **AI Assistance:** Received implementation help for progress models, services, Cloud Functions, and manual test code.
- **My Work:** Integrated server-side progress management using Firestore transactions.
- **Verification:** All eight progress tests passed.

### 13. Firebase Emulator and Security

- **AI Assistance:** Received guidance on emulator configuration, security rules, and security testing.
- **My Work:** Configured local Firebase services and restricted direct client modifications to game progress.
- **Verification:** All 13 progress security tests passed.

### 14. Clue Completion and Scoring

- **AI Assistance:** Received help with Cloud Functions implementation, distance validation, scoring logic, and duplicate prevention tests.
- **My Work:** Integrated and tested ordered clue completion and server-side scoring.
- **Verification:** All 12 scoring tests passed. Firestore recorded three completed clues and 300 points during the backend test.

### 15. Leaderboard Implementation

- **AI Assistance:** Received implementation support for leaderboard models, services, ranking logic, and Cloud Functions.
- **My Work:** Integrated leaderboard functionality with the existing progress and scoring services.
- **Verification:** Flutter analysis passed.

### 16. Leaderboard Security and Privacy

- **AI Assistance:** Received help with server-side score validation, privacy settings, security rules, and Firestore triggers.
- **My Work:** Applied optional leaderboard participation and restrictions on ranking points from self-created hunts.
- **Verification:** All 12 leaderboard security tests passed.

### 17. Leaderboard Testing

- **AI Assistance:** Received help preparing functional and security test code for rankings, duplicate scoring, and concurrent requests.
- **My Work:** Executed the tests using Firebase and Android emulators.
- **Verification:** All 14 functional tests and 12 security tests passed.

---

## December 12, 2026

### 18. Firebase Storage Implementation

- **AI Assistance:** Received help with photo models, storage services, upload code, and emulator configuration.
- **My Work:** Integrated photo upload and storage functionality into the backend.
- **Verification:** All 11 functional tests passed.

### 19. Photo Security and Privacy

- **AI Assistance:** Received implementation support for Storage and Firestore security rules, photo ownership, visibility settings, and file restrictions.
- **My Work:** Applied private-by-default photo settings and tested access permissions.
- **Verification:** All 12 photo security tests passed.

### 20. Firebase Storage Testing

- **AI Assistance:** Received help preparing functional and security test code and troubleshooting test execution.
- **My Work:** Tested photo upload, retrieval, visibility changes, deletion, and unauthorized access.
- **Verification:** All 23 functional and security tests passed using local Firebase emulators.

### 21. Hunt Completion Cloud Function

- **AI Assistance:** Received help with Firestore trigger implementation and duplicate notification prevention.
- **My Work:** Integrated automatic notification creation when a hunt is completed.
- **Verification:** Notification creation worked in the Firebase Emulator Suite.

### 22. Notification Model, Service, and Security

- **AI Assistance:** Received implementation help for notification models, service methods, and ownership-based security rules.
- **My Work:** Integrated notification functionality and corrected a permission-related lookup issue.
- **Verification:** Functional tests were rerun after the correction.

### 23. Notification Testing

- **AI Assistance:** Received help preparing test code for notification creation, real-time updates, read status, and access permissions.
- **My Work:** Executed functional and security tests using local Firebase emulators.
- **Verification:** All 12 functional tests and 12 security tests passed.

### 24. Firebase Cloud Messaging

- **AI Assistance:** Received help with FCM service implementation, Android notification permissions, registration methods, and test code.
- **My Work:** Configured Firebase Cloud Messaging and updated deprecated registration methods.
- **Verification:** All five registration tests passed on Android Emulator.

### 25. Device Registration and Security

- **AI Assistance:** Received implementation support for device models, registration services, Cloud Functions, security rules, and test code.
- **My Work:** Integrated device registration and updated Firebase Admin dependencies.
- **Verification:** All 16 device registration tests and 38 regression tests passed.

### 26. Push Notification Integration

- **AI Assistance:** Received help connecting hunt completion notifications to FCM, including Cloud Function and integration test code.
- **My Work:** Integrated notification services, executed emulator tests, and sent a test message through Firebase Console.
- **Verification:** All 12 notification regression tests and 16 push integration tests passed. A real FCM test message was also received on Android Emulator.

### 27. AI Quest Generation

- **AI Assistance:** Received implementation help for rule-based quest generation, location models, quest templates, and validation logic.
- **My Work:** Integrated the AI-assisted generator into the Flutter project and tested quest generation.
- **Verification:** Flutter analysis and AI evaluation tests were completed.

### 28. AI Evaluation and Random Baseline

- **AI Assistance:** Received help with random baseline implementation, synthetic location data, evaluation methods, and test code.
- **My Work:** Executed 600 generation attempts to compare the rule-based generator with the random baseline.
- **Verification:** All 24 evaluation checks passed.

**Evaluation Results**

| Difficulty | Distance Reduction | Rule-Based Novelty | Random Novelty |
| --- | --- | --- | --- |
| Easy | 54.81% | 26% | 91% |
| Medium | 42.85% | 82% | 100% |
| Hard | 35.87% | 97% | 100% |

Both methods achieved 100% validation against the synthetic location safety and quest constraints.

The results showed that the rule-based approach reduced estimated travel distance but generally produced less diverse routes.

Evidence: `docs/testing/ai_evaluation_results.txt`

### 29. AI Firestore Integration

- **AI Assistance:** Received implementation support for connecting generated quests to Firestore and preparing integration tests.
- **My Work:** Integrated quest generation with the existing hunt and progress services without changing the database schema.
- **Verification:** All 18 integration checks passed.

### 30. Firebase Remote Config

- **AI Assistance:** Received help with Remote Config service implementation, default values, configuration updates, and error handling.
- **My Work:** Configured four Boolean feature flags in Firebase Console and connected them to the application.
- **Verification:** Configuration values were successfully retrieved from Firebase.

### 31. Remote Config Integration and Testing

- **AI Assistance:** Received help with feature availability checks and manual test code.
- **My Work:** Connected Remote Config to the AI quest service and tested feature activation, maintenance mode, and offline behavior.
- **Verification:** All nine manual test scenarios passed.

### 32. Firebase Analytics

- **AI Assistance:** Received implementation support for Analytics services and custom event definitions.
- **My Work:** Integrated Analytics and tested events related to authentication, gameplay, AI quests, photos, and leaderboard activity.
- **Verification:** All 11 custom events were received in Firebase DebugView.

### 33. Backend Analytics Integration

- **AI Assistance:** Received help updating existing services and preparing integration tests to prevent duplicate Analytics events.
- **My Work:** Connected Analytics to backend services and used Cloud Functions responses to identify successful operations.
- **Verification:** All 17 integration checks passed, and 12 expected custom event occurrences were received in DebugView.

### 34. Analytics Funnel Configuration

- **AI Assistance:** Received suggestions for funnel stages and Google Analytics configuration.
- **My Work:** Configured a five-step funnel covering login, game mode selection, hunt start, clue completion, and hunt completion.
- **Verification:** Funnel configuration was completed. Actual conversion rates have not been verified.

### 35. Firebase Crashlytics Setup

- **AI Assistance:** Received guidance on package installation, FlutterFire configuration, and Firebase settings.
- **My Work:** Configured Crashlytics and checked that existing Firebase settings were preserved.
- **Verification:** Android and iOS build configurations were updated.

### 36. Crashlytics Service Implementation

- **AI Assistance:** Received implementation help for automatic error reporting, custom logs, custom keys, and non-fatal error handling.
- **My Work:** Integrated the Crashlytics service, corrected imports, and formatted the code.
- **Verification:** Flutter analysis passed.

### 37. Crashlytics Testing

- **AI Assistance:** Received help preparing a manual test application and crash reporting checklist.
- **My Work:** Tested error reporting on Android and reviewed the results in Firebase Console.
- **Verification:** All nine checklist items were confirmed, including three fatal reports, one non-fatal report, custom logs, keys, and stack traces.

---

## December 13, 2026

### 38. Frontend and Backend Integration

- **AI Assistance:** Received guidance on Git merge commands, dependency conflicts, Firebase initialization code, Android permissions, and import corrections.
- **My Work:** Combined the frontend and backend branches while preserving both team members' commit histories.
- **Verification:** Flutter analysis reported zero errors, zero warnings, and two deprecation notices.

### 39. Map Mode Integration Testing

- **AI Assistance:** Received help with Android ADB commands, simulated GPS locations, and Firestore Emulator queries.
- **My Work:** Tested a complete Easy difficulty hunt through the integrated Android application.
- **Verification:** All three clues were completed, and Firestore recorded 150 points, completed status, and completion timestamps.

### 40. GitHub Pull Request and Final Integration

- **AI Assistance:** Received guidance on branch management, Git commands, pull request descriptions, and merge verification.
- **My Work:** Created the integration branch, resolved conflicts, opened Pull Request #1, and merged the integrated project into main.
- **Verification:** Confirmed that the local and remote main branches were synchronized.

### 41. Project Documentation

- **AI Assistance:** Received help drafting and organizing the README, AI Usage Log, installation instructions, testing results, and project limitations.
- **My Work:** Added the documentation to the repository and committed the changes to main.
- **Verification:** Documentation was successfully pushed to GitHub.

### 42. Android APK and GitHub Release

- **AI Assistance:** Received guidance on Android APK build commands, installation testing, and GitHub Release configuration.
- **My Work:** Built the Android APK, installed it using ADB, tested the application, and uploaded the APK to GitHub Releases.
- **Verification:** APK build and installation passed. Release v1.0.0 was published successfully.

Release:
https://github.com/Kanon-Yasuda/MAD_Project2_ARQuest/releases/tag/v1.0.0

---

## Final Project Limitations

- Cloud Functions were tested locally but have not been deployed to production.
- The Android APK requires the Firebase Emulator Suite.
- Full AR discovery and overlay functionality remain incomplete.
- Map Mode currently uses GPS-based discovery rather than fully virtual exploration.
- Some backend services require additional frontend integration.
- The AI evaluation uses synthetic location metadata rather than verified real-world locations.
- AI route distances are calculated using straight-line distance.
- GPS accuracy, stale location checks, and location spoofing prevention require further development.
- Multiple-account abuse prevention requires further testing.
- Photo storage consistency and download token security require additional verification.
- Device ownership verification and automatic device removal during logout remain incomplete.
- Automatic production push notification delivery has not been verified.
- iOS runtime testing remains incomplete.
- GitHub secret scanning alerts require repository owner review.
- Two map attribution deprecation notices remain.
- Standalone production APK functionality has not been verified.

## Reflection

Using ChatGPT helped me understand Firebase services, Flutter development, database security, Cloud Functions, testing, and Git workflows.

The assistance included technical explanations, code generation, implementation suggestions, debugging support, and documentation. I applied the suggested implementations to the project and performed configuration, integration, and testing throughout the development process.

Through this project, I gained practical experience with backend development, server-side validation, database transactions, authentication, mobile application integration, and troubleshooting.

AI assistance was used throughout the development process, and the implementation results and remaining limitations are documented in this log.