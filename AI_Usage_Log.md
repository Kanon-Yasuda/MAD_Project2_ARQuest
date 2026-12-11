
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
