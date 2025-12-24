# Authentication & Role-Based Routing System

## 🔐 Overview
ThriveUp uses Firebase Authentication with role-based routing to provide different experiences for regular users and event organizers (hosts).

---

## 📊 Database Structure

### User Document in Firestore (`users` collection)

```json
{
  "uid": "uprDvzjLR9hGIza4KkDHcu6fBbd2",
  "name": "Yash Gupta",
  "email": "yash@gmail.com",
  "userType": "host",           // ⭐ KEY FIELD: "user" or "host"
  "role": "user",               // Additional role field
  "ContactDetails": "9643734098",
  "Description": "Hey! This side Yash...",
  "POC": "Palakseth | Shiv rastogi",
  "profileImageURL": "https://...",
  "techStack": ["iOS", "Android"],
  "interests": ["Education", "Food & Drink", "Sports & Fitness"],
  "eventGroups": ["4B171236-...", "8D8E971A-..."],
  "groups": ["3749A998-..."],
  "githubUrl": "Http//:github.com/Yash9837",
  "linkedinUrl": "Http//:github.com/Yash",
  "lastActive": Timestamp,
  "updatedAt": Timestamp,
  "createdAt": Timestamp
}
```

---

## 🎯 UserModel Structure

```swift
struct UserModel {
    let id: String
    var name: String
    var email: String
    var profileImageURL: String?
    var bio: String?
    var techStack: [String]
    var interests: [String]
    
    // 🔑 Role Fields
    var userType: String          // "user" or "host"
    var role: String?             // Additional role field
    
    // Contact & Academic
    var phoneNumber: String?      // From "ContactDetails" in DB
    var college: String?
    var yearOfStudy: String?
    var course: String?
    var department: String?
    var specialization: String?
    
    // Social Links
    var githubUrl: String?
    var linkedinUrl: String?
    
    // Additional Fields
    var poc: String?              // From "POC" in DB
    var description: String?      // From "Description" in DB
    var eventGroups: [String]
    var groups: [String]
    
    // Timestamps
    var lastActive: Date?
    var updatedAt: Date?
    let createdAt: Date
    
    // 🎭 Computed Property for Role Check
    var isOrganizer: Bool {
        return userType == "host"
    }
}
```

---

## 🔄 Authentication Flow

### 1. **User Login**
```
User enters credentials
    ↓
Firebase Auth validates
    ↓
AuthViewModel.signIn() called
    ↓
loadCurrentUser(userId) fetches from Firestore
    ↓
UserModel populated with userType field
    ↓
isAuthenticated = true
```

### 2. **Role-Based Routing**
```swift
// In AppCoordinator.swift
if authViewModel.isAuthenticated {
    if authViewModel.currentUser?.isOrganizer == true {  // userType == "host"
        OrganizerMainView()  // 5-tab organizer dashboard
    } else {
        MainTabView()  // Regular user interface
    }
}
```

### 3. **User Registration** (Default Role)
```swift
// New users are created with userType = "user"
let newUser = UserModel(
    id: result.user.uid,
    name: name,
    email: email,
    userType: "user",  // ⬅️ Default
    role: "user",
    ...
)
```

---

## 🎭 Role Determination

### **Regular User (userType = "user")**
- Sees: MainTabView with Discover, Flicked, Profile, etc.
- Can: Browse events, register, view tickets, swipe events
- Cannot: Create events, view insights, manage registrations

### **Host/Organizer (userType = "host")**
- Sees: OrganizerMainView with Events, Insights, Registrations, etc.
- Can: Create events, view analytics, manage registrations, scan QR codes
- Can: Check-in attendees, view detailed insights

---

## 🔧 How to Change User Role

### **Option 1: Firebase Console (Quick)**
1. Open [Firebase Console](https://console.firebase.google.com)
2. Navigate to Firestore Database
3. Open `users` collection
4. Find user document by email or uid
5. Edit `userType` field:
   - Set to `"host"` for organizer access
   - Set to `"user"` for regular user access
6. User must re-login to see changes

### **Option 2: Programmatically (Admin Panel)**
```swift
func promoteToOrganizer(userId: String) async throws {
    let db = Firestore.firestore()
    try await db.collection("users").document(userId).updateData([
        "userType": "host",
        "updatedAt": FieldValue.serverTimestamp()
    ])
}
```

---

## 📱 UI Differences

### **Regular User Interface**
```
MainTabView
├── Discover Tab (EventDiscoveryView) - Browse events
├── Flicked Tab (FlickedView) - Swipe events
├── Engage Tab (EngageView) - Social networking & messaging
│   ├── Chats - Direct messages with friends
│   ├── Friends - View and manage friends list
│   ├── Requests - Accept/reject friend requests
│   └── Search - Find and connect with new people
├── Groups Tab (GroupsListView) - Event and user groups
└── Profile Tab (ProfileView) - User profile
```

### **Organizer Interface**
```
OrganizerMainView
├── Events (OrganizerEventsView) - List of created events
├── Insights (OrganizerInsightsView) - Overall analytics
├── Registrations (OrganizerRegistrationsView) - All registrations
├── Create (CreateEventView) - Post new events
└── Profile (ProfileView) - Same as regular users
```

---

## 🔒 Security Rules (Firestore)

**Recommended rules for role-based access:**

```javascript
match /users/{userId} {
  // Anyone can read user profiles
  allow read: if true;
  
  // Only authenticated users can update their own profile
  allow write: if request.auth != null && request.auth.uid == userId;
}

match /events/{eventId} {
  // Anyone can read events
  allow read: if true;
  
  // Only hosts can create/update events
  allow create: if request.auth != null && 
                   get(/databases/$(database)/documents/users/$(request.auth.uid)).data.userType == 'host';
  allow update, delete: if request.auth != null && 
                           resource.data.organizerId == request.auth.uid;
}

match /registrations/{registrationId} {
  // Users can read their own registrations
  allow read: if request.auth != null && 
                 (resource.data.userId == request.auth.uid ||
                  get(/databases/$(database)/documents/events/$(resource.data.eventId)).data.organizerId == request.auth.uid);
  
  // Anyone can create registrations
  allow create: if request.auth != null;
  
  // Only event organizers can update/delete
  allow update, delete: if request.auth != null && 
                           get(/databases/$(database)/documents/events/$(resource.data.eventId)).data.organizerId == request.auth.uid;
}
```

---

## 🎯 Key Files

| File | Purpose |
|------|---------|
| `UserModel.swift` | User data model with `userType` field |
| `AuthViewModel.swift` | Handles login, signup, auth state |
| `AppCoordinator.swift` | Routes users based on `isOrganizer` |
| `OrganizerMainView.swift` | Main interface for hosts |
| `MainTabView.swift` | Main interface for regular users |

---

## ✅ Testing Different Roles

### **Test as Regular User**
1. Create account via sign up
2. Complete onboarding
3. You'll see user interface with Discover/Flicked tabs
4. Can register for events and get tickets

### **Test as Organizer**
1. Log in with existing account
2. In Firebase Console, change `userType` to `"host"`
3. Force close app and re-login
4. You'll see organizer interface with Events/Insights tabs
5. Can create events and manage registrations

---

## 🔄 Migration Notes

### **Changed Fields:**
- `isOrganizer` (Bool) → `userType` (String)
- Added `role` field for additional granularity
- `phoneNumber` → mapped from `ContactDetails` in DB
- Added `poc`, `description`, `eventGroups`, `groups`
- Added `lastActive`, `updatedAt` timestamps

### **Backward Compatibility:**
```swift
// isOrganizer computed property maintains compatibility
var isOrganizer: Bool {
    return userType == "host"
}
```

All existing code using `isOrganizer` continues to work! ✅

---

## 📝 Summary

**Role Check Logic:**
```swift
if user.userType == "host" {
    // Show organizer features
} else {
    // Show regular user features
}

// OR using computed property
if user.isOrganizer {
    // Show organizer features
}
```

**Database Structure:**
- `userType: "user"` → Regular user → MainTabView
- `userType: "host"` → Organizer → OrganizerMainView

**Default Role:**
- New signups get `userType = "user"`
- Must be manually promoted to `"host"` via Firebase Console or admin panel
