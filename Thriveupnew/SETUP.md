# ThriveUp — New Laptop Setup

Quick steps to get ThriveUp running on a fresh machine after cloning from GitHub.

## 1. Clone the repo

```bash
git clone <your-repo-url>
cd Thriveupnew
```

## 2. Drop `GoogleService-Info.plist` back in

It's gitignored, so it won't be in the clone.

- Grab it from Drive
- Place it at: `Thriveupnew/GoogleService-Info.plist` (same folder as `ThriveUpApp.swift`)
- In Xcode, drag it into the project navigator, target = **Thriveupnew**, "Copy items if needed" ✓

Without this file the app crashes at launch — Firebase can't initialize.

## 3. Open the project in Xcode

```bash
open Thriveupnew.xcodeproj
```

If a `Podfile` exists, run `pod install` first and open `Thriveupnew.xcworkspace` instead.

## 4. Set your signing team

Xcode will scream about signing on first open.

- Select the **Thriveupnew** target
- Go to **Signing & Capabilities**
- Set Team to your Apple ID / Apple Developer team
- Provisioning profile will regenerate automatically

> **Note:** the bundle identifier must match the one registered in your Firebase project. If you change it, Firebase Auth and APNs stop working.

## 5. Let SPM resolve packages

Xcode does this automatically on first open (Firebase, etc.). Wait for "Resolving Package Graph" to finish before building.

## 6. Build & run

⌘B to build, ⌘R to run on simulator or device.

## What you do NOT need to copy manually

- **Firebase rules** (Firestore, Realtime DB, Storage) — they live on Firebase's servers and apply automatically once your app points at the same Firebase project via `GoogleService-Info.plist`.
- **Info.plist** + permission strings (camera, photo library, etc.) — already in the repo.
- **Push notification cert / APNs key** — uploaded to Firebase Console once, used forever.
- **App icons, assets** — in `Assets.xcassets`, already in the repo.

## Things to double-check

- [ ] `GoogleService-Info.plist` placed and added to target
- [ ] Signing team selected
- [ ] Bundle ID matches Firebase iOS app
- [ ] Internet connection (for SPM and Firebase init)
- [ ] Apple ID logged into Xcode (Xcode → Settings → Accounts)

## Common issues

| Symptom | Fix |
|---|---|
| Crash on launch with `Could not find configuration file` | `GoogleService-Info.plist` missing or not added to target |
| "No account for team" in build error | Sign in to Xcode → Settings → Accounts |
| Firestore "Permission denied" | Check Firestore rules in Firebase console |
| OTP email never arrives | Brevo API key / sender verification — see EmailService.swift |
| Build fails with "Cannot find type" | Wait for SPM to finish, then ⌘⇧K (Clean Build Folder) |

---
That's it. If everything's green, ⌘R should boot you straight to the splash screen.
