# ThriveUp SwiftUI - Testing Guide

## 🎉 What's Been Completed (Phase 0-3)

### ✅ Completed Features

#### **Phase 0: Project Setup (20 files)**
- ✅ App infrastructure (ThriveUpApp, AppDelegate, AppCoordinator)
- ✅ All core data models (User, Event, Chat, Notification, Groups, etc.)
- ✅ SwiftUI extensions and utilities
- ✅ App constants and theme colors

#### **Phase 1: Data Layer (12 files)**
- ✅ 10 Repository classes for data management
- ✅ Real-time notification services
- ✅ Event status listener
- ✅ Full Firebase integration

#### **Phase 2: Authentication (5 files)**
- ✅ Email/password authentication
- ✅ Apple Sign In support
- ✅ Login and signup flows
- ✅ 3-step onboarding (interests & tech stack)
- ✅ Terms and conditions view

#### **Phase 3: Event Discovery (5 files)**
- ✅ Tinder-style swipe cards
- ✅ Event filtering by category
- ✅ Event detail view with speakers
- ✅ Bookmark functionality
- ✅ Search events

#### **Additional: Placeholder Views (3 files)**
- ✅ Profile view with stats, interests, tech stack
- ✅ Chat list view with empty states
- ✅ Groups list view (event & user groups)

---

## 🚀 How to Run the App

### Step 1: Open the Project
1. Open `ThriveUp.xcworkspace` (NOT .xcodeproj - since you're using CocoaPods)
2. Make sure you're in the `Thriveupnew` scheme

### Step 2: Configure Firebase (Required)
The app needs Firebase for authentication and data. You have two options:

#### Option A: Use Mock Data (Quick Testing)
1. In Xcode, go to **Product** → **Scheme** → **Edit Scheme**
2. Select **Run** → **Arguments** tab
3. Add environment variable:
   - Name: `USE_MOCK_DATA`
   - Value: `true`
4. This will populate the event discovery with sample events

#### Option B: Configure Real Firebase
1. Make sure `GoogleService-Info.plist` is in the project
2. Verify Firebase SDK is added via Swift Package Manager:
   - Go to **File** → **Add Package Dependencies**
   - Add: `https://github.com/firebase/firebase-ios-sdk`
   - Select: FirebaseAuth, FirebaseFirestore, FirebaseStorage
3. Run the app - authentication will work with real Firebase

### Step 3: Build and Run
1. Select a simulator or device
2. Press **Cmd + R** or click the Run button
3. App should launch successfully!

---

## 📱 Testing the Completed Features

### 1. **Splash Screen** (Auto-loads)
- Shows ThriveUp logo with progress indicator
- Displays for 1.5 seconds

### 2. **Authentication Flow**

#### Test Login:
- On login screen, tap "Sign Up"
- Fill in email, password, confirm password
- Tap "Create Account"
- Should proceed to onboarding

#### Test Onboarding:
- **Step 1**: Welcome screen - tap "Next"
- **Step 2**: Select interests (Technology, Networking, etc.)
- **Step 3**: Select tech stack (Swift, SwiftUI, Firebase, etc.)
- Tap "Complete" to finish

#### Test Apple Sign In:
- Tap "Sign in with Apple" button
- Follow Apple authentication flow

### 3. **Event Discovery (Swipe Feature)**

Once authenticated, you land on the Discover tab:

#### Test Swipe Gestures:
- **Swipe Right**: Like/bookmark event
- **Swipe Left**: Skip event
- Cards animate smoothly with rotation

#### Test Category Filter:
- Tap filter icon (top right)
- Select a category (Technology, Workshop, etc.)
- Events filter to that category

#### Test Event Details:
- Tap on an event card
- See full event information:
  - Title, description, location, date
  - Organizer name
  - Event tags
  - Speakers (if available)
  - Register button (placeholder)

#### Test Search:
- Use search bar at top
- Filter events by title

### 4. **Chat Tab** (Placeholder with Real UI)

Features:
- Empty state message: "No Conversations Yet"
- Will load actual chats when Firebase data exists
- Shows chat type icons (event, group, direct)
- Filter menu (top right) for chat types

### 5. **Groups Tab** (Placeholder with Real UI)

Features:
- Segmented control: Event Groups vs User Groups
- Empty state messages
- Will load actual groups when data exists
- Create group button (top right, placeholder)

### 6. **Profile Tab** (Functional UI)

Features:
- Profile photo placeholder
- User name and email
- Stats: Events hosted, Bookmarked events
- Interests and tech stack (from onboarding)
- "My Bookmarked Events" button (placeholder)
- "My Events" button (placeholder)
- **Sign Out** button (fully functional)

#### Test Sign Out:
- Tap "Sign Out" button
- Should return to login screen
- Try logging back in

---

## 🧪 Mock Data Available

When using `USE_MOCK_DATA=true`, you'll see:

### Sample Events (8 events):
1. SwiftUI Workshop 2025
2. Startup Networking Night
3. AI & Machine Learning Conference
4. Design Thinking Workshop
5. Hackathon 2025
6. Wellness & Mindfulness Retreat
7. Food Festival Downtown
8. Career Development Workshop

### Sample User:
- Name: Test User
- Email: test@thriveup.com
- Interests: Technology, Networking, Education
- Tech Stack: Swift, SwiftUI, Firebase

---

## 🐛 Known Limitations (Expected)

### Not Yet Implemented:
- ❌ Event registration flow
- ❌ Actual chat messaging
- ❌ Group creation and management
- ❌ Event posting (for organizers)
- ❌ User profile editing
- ❌ Photo uploads
- ❌ Push notifications
- ❌ Social features (likes, comments)

### Placeholder Buttons:
These buttons exist but don't navigate anywhere yet:
- "Register" on event details
- "My Bookmarked Events"
- "My Events"
- "Edit Profile" (pencil icon)
- Chat filters
- Create Group button

---

## ✅ What Should Work

### Fully Functional:
1. ✅ App launches without crashes
2. ✅ Splash screen displays
3. ✅ Login/signup flows
4. ✅ Email validation
5. ✅ Apple Sign In
6. ✅ Onboarding flow (3 steps)
7. ✅ Event discovery swipe
8. ✅ Category filtering
9. ✅ Event detail view
10. ✅ Tab navigation (all 4 tabs)
11. ✅ Profile view with user data
12. ✅ Sign out functionality
13. ✅ Mock data integration

### Should NOT Crash:
- Navigating between tabs
- Swiping events
- Viewing event details
- Tapping placeholder buttons
- Signing in/out

---

## 📊 Migration Progress

**Files Created**: 46 / ~120 estimated
**Progress**: ~38%

### Completed Phases:
- ✅ Phase 0: Setup & Models
- ✅ Phase 1: Data Layer
- ✅ Phase 2: Authentication
- ✅ Phase 3: Event Discovery
- ✅ Bonus: Placeholder Views

### Upcoming Phases:
- ⏳ Phase 4: Event Registration & Ticketing
- ⏳ Phase 5: Chat & Messaging
- ⏳ Phase 6: Groups Management
- ⏳ Phase 7: Profile & Settings
- ⏳ Phase 8: Event Creation (Organizers)
- ⏳ Phase 9: Social Features
- ⏳ Phase 10: Notifications
- ⏳ Phase 11: Search & Explore
- ⏳ Phase 12: Final Polish

---

## 🎯 Testing Checklist

Use this to verify everything works:

- [ ] App builds successfully
- [ ] Splash screen shows
- [ ] Can create new account
- [ ] Email validation works
- [ ] Onboarding completes
- [ ] Can select interests
- [ ] Can select tech stack
- [ ] Main tab view loads
- [ ] Event cards appear
- [ ] Can swipe left/right
- [ ] Can filter by category
- [ ] Can view event details
- [ ] Can navigate to Chat tab
- [ ] Can navigate to Groups tab
- [ ] Can navigate to Profile tab
- [ ] Profile shows user data
- [ ] Can sign out
- [ ] Can sign back in

---

## 💡 Tips for Testing

1. **Use Mock Data First**: Set `USE_MOCK_DATA=true` for quickest testing
2. **Test Sign Out**: Always works, good for resetting state
3. **Check All Tabs**: Make sure navigation doesn't crash
4. **Try Different Categories**: Filter events by various categories
5. **Watch Animations**: Swipe gestures should be smooth

---

## 🎨 What You Should See

### Colors & Theme:
- Primary brand color: Blue/Purple gradient
- Clean, modern SwiftUI design
- Smooth animations and transitions

### Navigation:
- Tab bar at bottom with 4 tabs
- Navigation bars with titles
- Back buttons work correctly

### UI Components:
- Event cards with shadows
- Category filter chips
- Profile stats cards
- Empty state illustrations

---

## 📝 Next Steps

Once you've tested the current implementation:

1. **Verify all 4 tabs load** without crashes
2. **Test the event swipe feature** thoroughly
3. **Try the authentication flow** end-to-end
4. **Confirm profile displays correctly**

Then we can proceed to **Phase 4: Event Registration** which includes:
- Registration form
- Ticket selection
- Payment integration setup
- Registration confirmation

---

## 🆘 Troubleshooting

### If the app doesn't build:
1. Clean build folder: **Cmd + Shift + K**
2. Close and reopen Xcode
3. Make sure you opened `.xcworkspace` not `.xcodeproj`

### If Firebase errors appear:
1. Add `USE_MOCK_DATA=true` environment variable
2. Or verify `GoogleService-Info.plist` is included

### If you see "No events":
1. Make sure mock data is enabled
2. Or check Firebase for actual events

---

**Questions?** Let me know what works and what doesn't, and we'll fix any issues before moving to Phase 4!
