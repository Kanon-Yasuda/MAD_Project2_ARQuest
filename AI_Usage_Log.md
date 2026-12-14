
# AI Usage Log

## Project Information

- Project: ARQuest
- Course: CSC 4360 Mobile App Development
- Student: Jihun Kim
- Role: Backend Developer
- AI Tool: ChatGPT
- Date: December 11, 2026

## 1. Firebase Configuration

- Prompt: How do I connect our Flutter project to Firebase?
- AI Assistance: Firebase setup commands and initialization code.
- Action: Followed the instructions and configured Firebase.
- Verification: Flutter analyze passed and Firebase initialized successfully.
- Learning: How to connect Flutter applications to Firebase.

## 2. Email and Password Authentication

- Prompt: How do I implement Firebase Authentication?
- AI Assistance: AuthService code for signup, login, logout, and password reset.
- Action: Added and formatted the suggested code.
- Verification: Tested signup, login, logout, invalid passwords, and duplicate emails.
- Learning: How Firebase manages user authentication and exceptions.

## 3. Google Sign-In

- Prompt: How do I implement Google Sign-In using google_sign_in 7.2.0?
- AI Assistance: SHA certificate configuration, package setup, and Google authentication code.
- Action: Configured Firebase and added Google Sign-In to AuthService.
- Verification: Manually tested Google login, logout, and repeated login on Android.
- Learning: How Google authentication connects to Firebase.

## 4. Password Reset

- Prompt: How do I test Firebase password reset?
- AI Assistance: Password reset test code and testing instructions.
- Action: Requested a reset email and changed the test account password.
- Verification: Received the reset email and successfully logged in with the new password.
- Learning: How Firebase password recovery works.

## 5. Debugging and Security

- AI Assistance: Emulator storage troubleshooting, Firebase API key review, Dart formatting, and import path corrections.
- Action: Reset the emulator, reviewed API restrictions, and removed hardcoded test credentials.
- Verification: Flutter analyze passed after code corrections.
- Learning: How to troubleshoot Flutter errors and protect test credentials.

## Limitations

- Updated manual test files have passed static analysis but have not been retested.
- iOS authentication has not been tested.
- User roles and Firestore security rules are not implemented yet.
- GitHub secret scanning alerts require repository owner review.


## 6. Cloud Firestore Database

- Date: December 11, 2026
- AI Tool: ChatGPT
- Prompt: How do I implement Firestore user profiles?
- AI Assistance: UserModel, FirestoreService, and database setup instructions.
- Action: Created the database and implemented user profile operations using AI-assisted code.
- Verification: All five user profile tests passed.
- Learning: How to store, retrieve, and update Firestore documents.

## 7. Firestore Security Rules

- Date: December 11, 2026
- AI Tool: ChatGPT
- Prompt: How do I protect user profiles and game points?
- AI Assistance: Security rules, deployment commands, and manual security test code.
- Action: Added and deployed the rules to Firebase.
- Verification: All six security tests passed on Android.
- Learning: How to restrict database access based on user authentication and ownership.

## 8. Firestore Realtime Updates

- Date: December 11, 2026
- AI Tool: ChatGPT
- Prompt: How do I test Firestore realtime updates?
- AI Assistance: StreamBuilder and realtime test code.
- Action: Changed the username through Firebase Console.
- Verification: The updated username appeared in the Android application.
- Learning: How Firestore streams update the Flutter UI.

## Firestore Limitations

- Cross-account security testing with two real users is pending.
- Automatic profile creation after authentication is pending.
- iOS testing is pending.
- Duplicate profile preservation requires log verification.


## Entry 9 - Hunt and Clue Management

- Date: December 11, 2026
- AI Tool: ChatGPT
- Prompt: Help implement Hunt and Clue models and Firestore services using simple Flutter and Dart code.
- AI Assistance: Generated model and service code, including hunt creation, clue ordering, publishing, and distance calculation.
- Changes: Added HuntModel, ClueModel, and HuntService to the project.
- Verification: Flutter analyze passed. All 8 functional tests passed.
- Learning: How Firestore collections and subcollections are used to manage hunts and clues.

## Entry 10 - Hunt Security and Validation

- Date: December 11, 2026
- AI Tool: ChatGPT
- Prompt: Help implement and test Firestore security rules for hunts and clues.
- AI Assistance: Generated security rules and manual test code using two different Firebase accounts.
- Changes: Added owner-based permissions, input validation, and published hunt access rules.
- Verification: Firestore rules deployed successfully. All 12 manual security and validation tests passed.
- Learning: The difference between client-side validation and server-side access control.

## Entry 11 - Security Test Debugging

- Date: December 11, 2026
- AI Tool: ChatGPT
- Prompt: Help fix a permission-denied error when another user reads a published hunt.
- AI Assistance: Suggested checking Firestore data, security rules, and authentication state.
- Changes: Added authentication token refresh, temporary synchronization delays, and debugging logs.
- Verification: The security test passed 12 out of 12 after the changes.
- Limitation: The exact cause of the original error was not isolated.

### Remaining Limitations

- Hunt publishing still requires trusted server-side validation.
- Concurrent clue creation may cause duplicate clue orders.
- GPS locations are test data and have not been verified for real-world safety.
- Authentication synchronization needs further testing.

## Entry 12 - Game Progress Management

- Date: December 11, 2026
- AI Tool: ChatGPT
- Prompt: Help implement game progress management
  using Firebase Cloud Functions and Firestore.
- AI Assistance: Generated the progress model,
  progress service, startHunt function, and manual
  test code.
- Implementation: Used server-side transactions
  to create progress without duplicate records.
- Verification: Progress functional tests passed
  (8/8).
- Learning: Firestore transactions help maintain
  consistent data and prevent duplicate records.

## Entry 13 - Firebase Emulator and Security

- Date: December 11, 2026
- AI Tool: ChatGPT
- Prompt: Configure Firebase Emulator and protect
  game progress from unauthorized changes.
- AI Assistance: Provided emulator configuration,
  security rules, and security test code.
- Implementation: Blocked direct client writes
  to progress documents and used Cloud Functions
  for progress creation and updates.
- Verification: Progress security tests passed
  (13/13).
- Learning: Server-side validation helps protect
  game scores and user progress.

## Entry 14 - Clue Completion and Scoring

- Date: December 11, 2026
- AI Tool: ChatGPT
- Prompt: Implement clue completion, distance
  validation, scoring, and duplicate prevention.
- AI Assistance: Generated the completeClue
  function, updated the progress service,
  and provided scoring test code.
- Implementation: Used distance calculations,
  ordered clues, and Firestore transactions
  to validate discoveries and award points.
- Verification: Scoring tests passed (12/12).
  Firestore stored 300 points, three completed
  clues, and the game completion timestamp.
- Learning: Transactions help prevent duplicate
  points when multiple requests occur.

### Current Limitations

- Cloud Functions have been tested locally but
  have not been deployed to production.
- GPS accuracy, stale location checks, and
  location spoofing prevention are not implemented.
- AR discovery validation is not implemented.
- Server-side hunt publishing validation
  requires further improvement.
- User-created clue point limits require
  additional validation.
- User total points and leaderboard integration
  are not implemented yet.
- iOS testing is pending.

## Entry 15 - Leaderboard Implementation

- Date: December 11, 2026
- AI Tool: ChatGPT
- Prompt: Help implement a Firebase leaderboard with
  total points, completed hunts, and tie ranking.
- AI Contribution: Generated leaderboard model,
  service, and Cloud Functions implementation.
- Decision: Accepted and integrated the suggested
  code into the existing project.
- Verification: Flutter analyze passed.
- Learning: Learned how Firestore transactions
  synchronize game progress and leaderboard scores.

## Entry 16 - Leaderboard Security and Privacy

- Date: December 11, 2026
- AI Tool: ChatGPT
- Prompt: Help prevent score manipulation and
  implement leaderboard privacy settings.
- AI Contribution: Suggested Firestore security rules,
  server-side score validation, and a Firestore trigger.
- Decision: Accepted the suggested implementation,
  including opt-in leaderboard visibility and
  exclusion of ranking points from self-created hunts.
- Verification: Leaderboard security tests passed 12/12.
- Learning: Learned how server-side validation and
  Firestore triggers protect and synchronize data.

## Entry 17 - Leaderboard Testing

- Date: December 11, 2026
- AI Tool: ChatGPT
- Prompt: Generate functional and security tests
  using the existing scoring test structure.
- AI Contribution: Generated test code and test cases.
- Decision: Integrated and executed the generated
  tests using Firebase and Android emulators.
- Verification:
  - Functional tests: 14/14 passed.
  - Security tests: 12/12 passed.
  - Total: 26/26 passed.
- Learning: Learned how to test concurrent requests,
  duplicate scoring, access permissions, and
  asynchronous profile synchronization.

### Known Limitations

- Testing was performed using local Firebase emulators.
- Production Cloud Functions deployment is pending.
- GPS spoofing prevention is not fully implemented.
- Multiple-account abuse prevention is incomplete.
- Existing historical scores have not been migrated.
- Privacy synchronization may have a short delay.
- Display name validation does not detect all PII.

## Entry 18 - Firebase Storage Implementation

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Help implement Firebase Storage for AR photos.
- AI Contribution:
  - Suggested the photo storage structure.
  - Generated PhotoModel, StorageService, and PhotoService.
  - Assisted with Firebase Storage emulator configuration.
- Decision: Accepted and integrated into the backend.
- Verification:
  - Flutter analyze passed.
  - Firebase Storage emulator started successfully.
  - Functional tests: 11/11 passed.

## Entry 19 - Photo Security and Privacy

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Help implement photo security rules and privacy controls.
- AI Contribution:
  - Generated Storage and Firestore security rules.
  - Assisted with photo ownership validation.
  - Implemented public/private visibility and deletion logic.
  - Suggested file size and content type restrictions.
- Decision: Accepted and integrated into the backend.
- Verification:
  - Security tests: 12/12 passed.
  - Unauthorized access and modification were blocked
    in the tested scenarios.

## Entry 20 - Firebase Storage Testing

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Create functional and security tests for photo storage.
- AI Contribution:
  - Generated photo_test.dart.
  - Generated photo_security_test.dart.
  - Assisted with test execution and troubleshooting.
- Decision: Accepted and tested using local Firebase emulators.
- Verification:
  - Functional tests: 11/11 passed.
  - Security tests: 12/12 passed.
  - Total: 23/23 tests passed.
- Limitations:
  - Production deployment has not been completed.
  - Actual AR camera integration requires further testing.
  - Download token security requires further verification.
  - File content validation and overwrite prevention
    require additional testing.
  - Cross-service consistency during network failures
    and concurrent requests is not guaranteed.


## Entry 21 - Hunt Completion Cloud Function

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Help implement a second Firestore trigger that automatically creates a notification when a hunt is completed.
- AI Assistance: Generated the Cloud Function and suggested a deterministic notification ID to prevent duplicate notifications.
- Accepted: Hunt completion trigger, notification data structure, and transaction-based duplicate prevention.
- Testing: Notification creation was tested using the Firebase Emulator Suite.
- Learning: Learned how Firestore triggers respond to document changes and how transactions can prevent duplicate records.

## Entry 22 - Notification Model, Service, and Security

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Help implement a notification model, notification service, and Firestore security rules.
- AI Assistance: Generated the model, service methods, and owner-only security rules.
- Changes: Updated the notification lookup method after encountering a Firestore permission-denied error when querying a nonexistent notification.
- Testing: Functional tests were rerun after the fix.
- Learning: Learned how Firestore queries interact with security rules and how to manage real-time notifications.

## Entry 23 - Notification Testing

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Generate functional and security tests for the notification system.
- AI Assistance: Generated manual test code covering automatic notification creation, real-time updates, read status, duplicate completion requests, and unauthorized access.
- Testing Results:
  - Functional Test: 12/12 passed.
  - Security Test: 12/12 passed.
  - Total: 24/24 passed, as reported by the student.
- Limitations: Testing was performed using the local Firebase Emulator Suite. Actual duplicate trigger event delivery, production deployment, and FCM push delivery have not been tested.
- Learning: Learned how to test asynchronous Cloud Functions, notification ownership, and unauthorized Firestore operations.


## Entry 24 - Firebase Cloud Messaging Setup

- Date: December 12, 2026
- Tool: ChatGPT
- Prompt: Help implement Firebase Cloud Messaging and notification permissions for ARQuest.
- AI Contribution: Generated the FCM service, Android configuration instructions, and registration test.
- Student Action: Installed dependencies, configured Android permissions, updated Firebase settings, and tested the implementation.
- Changes: Replaced deprecated FCM token methods with Firebase Installation ID registration methods.
- Validation: FCM registration test passed 5/5 on Android Emulator.
- Learning: Learned how notification permissions, Firebase Installation IDs, and foreground message listeners work.

## Entry 25 - Device Registration and Security

- Date: December 12, 2026
- Tool: ChatGPT
- Prompt: Implement device registration and protect device ownership using Cloud Functions and Firestore Security Rules.
- AI Contribution: Generated the device model, device service, registration function, security rules, and test code.
- Student Action: Added the generated code, updated Firebase Admin dependencies, and executed local emulator tests.
- Validation: Device registration tests passed 16/16. SDK regression tests passed 38/38.
- Learning: Learned how to manage multiple devices, prevent duplicate registration, and restrict unauthorized device access.
- Limitation: Actual FID possession verification and automatic device removal during logout are not implemented.

## Entry 26 - Push Notification Integration

- Date: December 12, 2026
- Tool: ChatGPT
- Prompt: Connect hunt completion notifications to Firebase Cloud Messaging and test push notification delivery.
- AI Contribution: Generated the push notification Cloud Function, integration test, and testing instructions.
- Student Action: Integrated the generated code, ran emulator tests, and sent a real test message using Firebase Console.
- Validation: Notification regression tests passed 12/12, push integration tests passed 16/16, and a real FCM test message was received on Android Emulator.
- Learning: Learned the difference between local notification integration testing and actual FCM message delivery.
- Limitations: Automatic production push delivery remains unverified because Cloud Functions are not deployed on the Spark plan. Server-side recipient logs, duplicate push handling, expired FIDs, iOS delivery, and dependency warnings require further verification.


## Entry 27 - AI Quest Generation

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Help implement rule-based AI quest generation using location metadata and bounded templates.
- AI Assistance: Generated location models, quest templates, a distance-based quest generator, and validation logic.
- Usage: Used the AI-generated implementation and formatted it in the Flutter project.
- Testing: Flutter analysis and AI evaluation tests.
- Learning: Rule-based generation can reduce travel distance while respecting predefined location constraints.

## Entry 28 - AI Evaluation and Random Baseline

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Implement a random baseline and evaluate safety, solvability, novelty, and travel distance.
- AI Assistance: Generated the baseline algorithm, synthetic location dataset, and evaluation test code.
- Usage: Used the generated code and added a file-level lint exception for console output in the manual test.
- Testing: Executed 600 generation attempts and passed 24 out of 24 checks.
- Results:
  - Easy distance reduction: 54.81%
  - Medium distance reduction: 42.85%
  - Hard distance reduction: 35.87%
  - Both methods achieved 100% fixture-based safety and constraint validation.
  - Rule-based novelty: 26%, 82%, and 97%.
  - Random baseline novelty: 91%, 100%, and 100%.
- Learning: Distance-based selection reduces travel distance but may also reduce quest diversity.
- Evidence: docs/testing/ai_evaluation_results.txt

## Entry 29 - AI Firestore Integration

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Connect AI-generated quests to the existing Firestore hunt and game progress services.
- AI Assistance: Generated the AI quest service and Firebase Emulator integration test.
- Usage: Reused the existing hunt and progress services without changing the Firestore schema.
- Testing: Reported 18 out of 18 integration checks passed.
- Learning: Generated quests can be validated, saved as drafts, published, and completed through the existing backend.

## AI Implementation Limitations

- The implementation uses rule-based generation instead of the external AI API proposed initially.
- The evaluation uses synthetic location metadata, not verified real-world locations.
- Travel distance is measured using straight-line distance.
- Novelty measures unique ordered location sequences.
- AI location safety validation is performed on the client.
- Firestore writes are sequential and may leave an incomplete draft if a write fails.
- Actual GPS sensor behavior and AR discovery were not tested by the AI integration test.
- Cloud Functions integration was tested locally using Firebase Emulator.
- Frontend integration and production deployment remain pending.


## Entry 30 - Firebase Remote Config

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Implement Firebase Remote Config for ARQuest feature flags and maintenance mode.
- AI Assistance: Generated the RemoteConfigService with default values, configuration fetching, real-time updates, and network error handling.
- Usage: Used the generated service and configured four Boolean parameters in Firebase Console.
- Testing: Flutter analysis passed and configuration values were successfully retrieved from Firebase.
- Learning: Remote Config allows application settings to change without releasing a new app version.

## Entry 31 - Remote Config Integration and Testing

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Integrate Remote Config with AI quest generation and test feature availability.
- AI Assistance: Generated feature availability checks and a manual Remote Config test application.
- Usage: Integrated RemoteConfigService into AiQuestService while preserving compatibility with existing emulator tests.
- Testing: Reported 9 out of 9 manual test scenarios passed, including AI activation, deactivation, game mode restrictions, maintenance mode, and offline fallback.
- Learning: Remote Config can control feature availability and retain previously activated settings during network failures.

## Remote Config Limitations

- Remote Config is a client-side feature control mechanism, not a replacement for backend security rules.
- Existing cached configuration was tested offline, but fresh-install offline behavior was not separately tested.
- The production frontend must initialize and pass RemoteConfigService to AiQuestService.
- General game mode restrictions and the maintenance screen still require frontend integration.
- Testing was performed on the Android emulator using the live Firebase Remote Config service.
- iOS behavior has not been tested.

## Entry 32 - Firebase Analytics Implementation

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Help implement Firebase Analytics and custom events for ARQuest.
- AI Contribution: Generated the AnalyticsService and suggested 11 custom events for authentication, gameplay, AI quests, photos, and leaderboard activity.
- Decision: Accepted the implementation while keeping the existing service structure.
- Testing: Flutter analyze passed. All 11 custom events were received in Firebase DebugView.
- Learning: Learned how to implement custom analytics events and verify them using Android Debug Mode.

## Entry 33 - Backend Analytics Integration

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Integrate Analytics into existing backend services and prevent duplicate events.
- AI Contribution: Generated updates for AuthService, HuntService, ProgressService, AiQuestService, and PhotoService, including integration test code.
- Decision: Used existing Cloud Functions response fields to prevent duplicate event logging.
- Testing: All 17 integration checks passed. Firebase DebugView received all 12 expected custom event occurrences.
- Learning: Learned how to record successful operations and prevent duplicate analytics events.
- Limitation: Backend testing used Firebase Emulators with the live Analytics service.

## Entry 34 - Analytics Funnel Configuration

- Date: December 12, 2026
- AI Tool: ChatGPT
- Prompt: Help configure a Google Analytics funnel for ARQuest user engagement.
- AI Contribution: Suggested a five-step funnel and provided configuration instructions.
- Decision: Configured login, game mode selection, hunt start, clue completion, and hunt completion as funnel steps.
- Testing: Funnel configuration was completed in Google Analytics.
- Learning: Learned how funnel exploration can measure user engagement and drop-off between gameplay stages.
- Limitation: Actual conversion rates have not been verified. Game mode selection and leaderboard viewing still require frontend integration.

## Entry 35 – Firebase Crashlytics Setup

- Date: December 12, 2026
- Tool: ChatGPT
- Prompt: Help configure Firebase Crashlytics for the ARQuest Flutter project.
- AI Assistance: Provided package installation commands, FlutterFire configuration guidance, and Firebase configuration verification steps.
- Changes: Restored the existing firebase.json configuration after an incorrect terminal command and enabled iOS debug symbol uploads.
- Verification: Confirmed that Firestore, Storage, Functions, and emulator settings were preserved.
- Learning: Learned how Crashlytics integrates with Flutter, Android Gradle, and iOS build settings.

## Entry 36 – Crashlytics Service Implementation

- Date: December 12, 2026
- Tool: ChatGPT
- Prompt: Generate a simple Crashlytics service for automatic error reporting, custom logs, custom keys, and non-fatal errors.
- AI Assistance: Generated the CrashlyticsService implementation and initialization code.
- Changes: Removed an unnecessary import and formatted the code.
- Verification: Flutter Analyze reported no issues.
- Learning: Learned how FlutterError and PlatformDispatcher handle framework and asynchronous errors.

## Entry 37 – Crashlytics Testing

- Date: December 12, 2026
- Tool: ChatGPT
- Prompt: Create a manual test application and provide instructions for verifying Crashlytics reports.
- AI Assistance: Generated the manual test application and testing checklist.
- Verification: Manually tested the Android application and confirmed all nine checklist items. Firebase Console displayed three fatal reports and one non-fatal report. Custom logs, custom keys, stack traces, and Analytics breadcrumbs were also verified.
- Learning: Learned how to generate, upload, and inspect crash reports using Firebase Console.
- Limitations: iOS runtime testing and final frontend integration have not been completed. Crashlytics collection is currently enabled for development testing.



## Entry 38 - Frontend and Backend Integration

- Date: December 13, 2026
- Tool: ChatGPT
- Prompt: Help merge the frontend and backend branches and resolve integration conflicts.
- AI Assistance: Provided Git commands, dependency conflict resolution, Firebase initialization code, Android permission configuration, and import corrections.
- Decision: Preserved both team members' branches and combined their work in a separate integration branch.
- Testing: Flutter analysis reported zero errors and zero warnings, with two map attribution deprecation notices.
- Learning: Learned how to resolve Git merge conflicts while preserving existing features and commit history.

## Entry 39 - Map Mode Integration Testing

- Date: December 13, 2026
- Tool: ChatGPT
- Prompt: Help test GPS-based clue discovery, scoring, and Firestore progress persistence.
- AI Assistance: Provided Android ADB location commands, Firestore Emulator queries, and step-by-step testing instructions.
- Usage: Used simulated GPS coordinates to test three generated clues.
- Testing: Completed all three clues through the Android application. Firestore confirmed a final score of 150, three completed clues, completed status, and completion timestamps.
- Learning: Learned how to test location-based applications using simulated GPS coordinates and verify backend data.
- Limitation: Testing used simulated GPS locations and local Firebase Emulators.

## Entry 40 - GitHub Pull Request and Final Integration

- Date: December 13, 2026
- Tool: ChatGPT
- Prompt: Help organize the final GitHub branches and create a pull request.
- AI Assistance: Provided Git commands, pull request title and description, branch backup instructions, and merge verification steps.
- Usage: Created the integration branch, pushed the merged code, opened Pull Request #1, and merged it into main.
- Testing: Verified that local main and remote main matched at commit 106f0d8.
- Learning: Learned how to use pull requests to integrate team contributions while preserving commit history.

## Entry 41 - Project Documentation

- Date: December 13, 2026
- Tool: ChatGPT
- Prompt: Help prepare the final README and update the AI usage documentation.
- AI Assistance: Generated documentation covering project features, architecture, installation, testing, AI evaluation, APK build instructions, and limitations.
- Usage: Documentation was prepared for review and inclusion in the final repository.
- Verification: Documentation must be reviewed against the implemented features and actual test results before submission.
- Learning: Learned the importance of reproducible setup instructions and documenting implementation limitations.

## Final Integration Limitations

- Production Cloud Functions deployment remains incomplete.
- Android gameplay was verified using local Firebase Emulators.
- Full AR discovery and overlay functionality remain incomplete.
- Some backend services still require frontend integration.
- The AI evaluation uses synthetic location metadata.
- iOS runtime testing remains incomplete.
- Two map attribution deprecation notices remain.
- Standalone production APK functionality has not been verified.
