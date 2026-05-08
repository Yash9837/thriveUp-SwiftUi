# ThriveUp — App Store Submission Checklist

Specific to this codebase. Items grouped by **must-do** (Apple will reject), **should-do** (likely review issues), and **nice-to-have**.

---

## 🚨 Must do — App will be rejected without these

### 1. Account deletion (Apple guideline 5.1.1(v)) ✅ DONE

Any app where users create accounts **must let them delete their account in-app** since June 2022.

- [x] **Done** — Profile → Delete Account button with double-confirmation alert. Calls `authViewModel.deleteAccount()` which deletes Firestore + Auth user + clears state.

### 1.5. Privacy Manifest (`PrivacyInfo.xcprivacy`) ✅ DONE

- [x] **Done** — `PrivacyInfo.xcprivacy` lives at the project root. It declares all collected data types, their linkage to the user, and required-reason API codes for `UserDefaults`, file timestamps, disk space and system boot time. Open in Xcode → make sure Target Membership is checked for the main app target.

### 2. Privacy Policy + Terms of Service (live URLs) — partially done

- [x] **Privacy Policy markdown written** — `PRIVACY_POLICY.md` at project root
- [x] **Privacy Policy in-app screen** — `PrivacyPolicyView.swift`, opened from Profile footer
- [ ] **Host the markdown publicly** — push the repo to GitHub and enable GitHub Pages for the file (or paste into Termly/Notion). You need a live HTTPS URL to paste into App Store Connect → App Privacy.
- [ ] **Terms of Service** — `TermsAndConditionsView` still has placeholder text. Either delete the screen or fill it with real legal text.

### 3. App Privacy questionnaire (App Store Connect)

You must declare every type of data you collect. For ThriveUp:

- [ ] Contact Info: Email, Name, Phone Number
- [ ] Identifiers: User ID, Device ID
- [ ] User Content: Photos (profile, stories), Messages
- [ ] Usage Data: Event registrations
- [ ] Diagnostics: Crash data (if Crashlytics enabled)
- [ ] Location: Approximate (only if you use it for events)

### 4. Privacy Manifest (`PrivacyInfo.xcprivacy`)

Required by Apple since May 2024 for any app using "required reason" APIs.

- [ ] Add a `PrivacyInfo.xcprivacy` file to the project
- [ ] Declare data types collected (matches App Store Connect questionnaire)
- [ ] Declare reason codes for `UserDefaults`, file timestamps, disk space (Apple lists which APIs need this)
- [ ] Firebase SDKs already ship their own privacy manifests — nothing to do for those

### 5. Sign in with Apple (guideline 4.8) ✅ DONE

If you offer Google/Facebook/Brevo sign-in, **Sign in with Apple is mandatory**.

- [x] **Done** — `LoginView.handleAppleSignInResult(_:)` now wires the credential to `authViewModel.signInWithApple(credential:)` (which already existed in the view model). User-cancellation is silent; other errors surface via `authViewModel.showError`.

### 6. Hardcoded API keys must move

`Services/EmailService.swift` has Brevo + Resend keys hardcoded. **This is a security issue and Apple reviewers do flag it.**

- [ ] Move email sending to a Firebase Cloud Function
- [ ] Client only calls the Cloud Function; the function holds the secret
- [ ] At minimum, use `xcconfig` files + entries in `Info.plist` so the keys aren't in source

### 7. Block / report users (guideline 1.2) ✅ DONE

Any app with user-generated content (you have chat + stories) must offer:

- [x] **Block** — already in `FriendsRepository.blockUser(...)`. Now exposed in: friend profile menu, chat detail menu, story viewer menu.
- [x] **Report** — new method `FriendsRepository.reportContent(...)` writes to `/reports` collection. New `ReportContentSheet` with 8 categorized reasons + optional details. Surfaced from: friend profile, chat detail, story viewer.

**Backend follow-up**: add a Firestore Security Rule allowing authenticated writes to `/reports` (no read except by admins), and review reports periodically in the Firebase console.

### 8. Encryption export compliance

- [ ] In `Info.plist`, add `ITSAppUsesNonExemptEncryption = NO` (you only use HTTPS, which is exempt)
- [ ] If you skip this, every TestFlight upload prompts for a manual answer

---

## ⚠️ Should do — common rejection reasons

### 9. Real app icon (all sizes)

- [ ] 1024×1024 marketing icon (no transparency, no rounded corners — Apple adds those)
- [ ] All device sizes (Xcode generates from a single 1024 if you use the new asset format)
- [ ] No placeholder / stock-image icons

### 10. App Store screenshots

- [ ] 6.7" (iPhone 15 Pro Max) — required
- [ ] 6.5" (iPhone 14 Plus) — required
- [ ] 5.5" (iPhone 8 Plus) — required if you support iOS down to that device
- [ ] iPad Pro 12.9" — only if your app supports iPad
- [ ] At least 2 screenshots per device size, 10 max

### 11. Functioning bookmark

`EventDetailView.isBookmarked` is just `@State` — refreshes on relaunch. Apple often flags non-functional UI as misleading.

- [ ] Either persist bookmarks to Firestore + a "My Bookmarks" view
- [ ] Or remove the button entirely

### 12. Working OTP delivery

Right now Brevo silently fails for many users. Reviewers test the signup flow.

- [ ] Confirm OTP actually arrives (or move to Firebase Auth's built-in email verification)
- [ ] Add a visible error if `sendOTP` fails (the current `try?` swallows errors)

### 13. Demo account — REQUIRED

Reviewers can't test ThriveUp without a working college email — your `isCollegeEmail` check requires `.edu` / `.ac` / `srm` / `vit` substrings, and event registration enforces `.edu.in`.

**Create a real test account in Firebase, then provide its credentials to App Store reviewers:**

1. **Create the account in Firebase Auth manually** (Console → Authentication → Add user):
   - Email: `appreview@srmist.edu.in`
   - Password: choose something strong; document it
2. **Pre-fill the Firestore profile** at `users/{uid}`:
   - `name: "App Review"`
   - `email: "appreview@srmist.edu.in"`
   - `college: "SRM Institute of Science and Technology"`
   - `collegeId: "SRMIST"`
   - `phoneNumber: "9999999999"`
   - `interests: ["Tech", "Hackathons", "Cultural"]`
   - `techStack: ["Swift", "React"]`
   - `isOrganizer: false` (or `true` to test organizer flows)
3. **Register them for at least one upcoming event** so reviewers see the My Tickets flow with a QR code
4. **Add them as a friend of one or two existing test users** so the chat / people flow has data
5. **In App Store Connect → App Information → App Review Information**, paste:
   - Sign-in required: **Yes**
   - Username: `appreview@srmist.edu.in`
   - Password: (the one you set)
   - Notes: "ThriveUp validates college email domains (`.edu`, `.ac`, `srmist`, `vit`). The provided account is pre-registered with sample events for review."

### 14. App Tracking Transparency (only if you track across apps)

- [ ] If Firebase Analytics has cross-app/site tracking enabled, add `NSUserTrackingUsageDescription` and call `ATTrackingManager.requestTrackingAuthorization`
- [ ] If you don't track across apps (default Firebase setup), **skip this** — you don't need it

### 15. Bundle ID + version

- [ ] Bundle ID matches the one in App Store Connect
- [ ] `CFBundleShortVersionString` (e.g., `1.0`) — what users see
- [ ] `CFBundleVersion` (build number) — must increment on every TestFlight upload

### 16. Test on a real device

Simulator-only testing misses camera, push, biometrics, performance issues.

- [ ] Test signup, login, event creation, registration, chat, QR scan on a real device
- [ ] Test on slow network (Settings → Developer → Network Link Conditioner)

---

## ✅ Nice to have

### 17. Crashlytics

You're using Firebase. Add Crashlytics to catch production crashes.

- [ ] Add `firebase-ios-sdk/FirebaseCrashlytics` via SPM
- [ ] Initialize in `ThriveUpApp.swift`
- [ ] Symbol upload script in build phases

### 18. Analytics events

- [ ] Track key flows: signup completed, event registered, message sent
- [ ] Helps measure adoption post-launch

### 19. Dark mode polish

- [ ] Already partial — most views use `Color(uiColor: .systemGroupedBackground)` etc. which adapt
- [ ] Check the auth flow + organizer dashboard in dark mode, fix any pure-`white` backgrounds
- [ ] The new doodle illustrations have white backgrounds that may look stark in dark mode

### 20. Accessibility

- [ ] Run Accessibility Inspector
- [ ] Add `.accessibilityLabel` to icon-only buttons (close, bookmark, scan QR, etc.)
- [ ] Test with VoiceOver

### 21. App Store metadata

- [ ] Name (30 char limit)
- [ ] Subtitle (30 char limit) — e.g. "Live campus events"
- [ ] Description (4000 chars) — what the app does
- [ ] Keywords (100 chars, comma-separated, no spaces)
- [ ] Promotional text (170 chars, can be updated without resubmit)
- [ ] Category: Social Networking or Education
- [ ] Age rating: likely 12+ or 17+ given UGC

---

## Build & submit flow

```
1. Bump build number in Xcode
2. Product → Archive (Release config, signed)
3. Window → Organizer → Distribute App → App Store Connect
4. Upload, wait for processing
5. In App Store Connect:
   - Add screenshots, description, metadata
   - Fill App Privacy
   - Add review notes + demo account
   - Submit for Review
6. Apple takes 24h–7 days
```

---

## Priority order if time is tight

1. ~~**Account deletion**~~ ✅ done in code
2. ~~**Apple Sign-In wired up**~~ ✅ done in code
3. **Privacy Policy URL** — markdown written, you still need to host it publicly
4. ~~**Block/report user features**~~ ✅ done in code
5. ~~**Privacy Manifest**~~ ✅ done — App Privacy questionnaire in App Store Connect still TODO
6. **Move API keys server-side** — Brevo / Resend keys still in `EmailService.swift`
7. **Demo account for reviewers** — manual Firebase setup, see section 13
8. Everything else (icons, screenshots, metadata)

---

That's the realistic list. Items 1–5 alone will take a few days of work. Once those are done you'll get through review on first try most of the time.
