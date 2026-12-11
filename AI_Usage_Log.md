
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
