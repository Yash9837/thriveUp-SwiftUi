# ThriveUp - Flutter Android Development Guide

> **Complete reference for building the Android version with UI matching the iOS app.**
> Each phase is standalone and can be given to an LLM for implementation.

---

# TABLE OF CONTENTS

1. **Phase 1**: Project Setup & Core Architecture
2. **Phase 2**: Authentication & Onboarding
3. **Phase 3**: Event Discovery & Details
4. **Phase 4**: Event Registration & Tickets
5. **Phase 5**: Flicked (Swipe) Feature
6. **Phase 6**: Messaging & Chats
7. **Phase 7**: People & Friends System
8. **Phase 8**: Groups & Communities
9. **Phase 9**: Profile & Settings
10. **Phase 10**: Organizer Dashboard
11. **Phase 11**: Event Creation & Management
12. **Phase 12**: QR Scanner & Check-ins

---

# PHASE 1: Project Setup & Core Architecture

## 1.1 Project Initialization

```
Create a Flutter project for ThriveUp with clean architecture.

**Project Structure:**
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── routes.dart
│   └── theme.dart
├── core/
│   ├── constants/
│   │   ├── app_constants.dart
│   │   └── firestore_paths.dart
│   ├── utils/
│   │   └── validators.dart
│   └── extensions/
├── data/
│   ├── models/
│   ├── repositories/
│   └── services/
├── domain/
│   └── entities/
└── presentation/
    ├── screens/
    ├── widgets/
    └── providers/

**Dependencies (pubspec.yaml):**
- firebase_core, firebase_auth, cloud_firestore, firebase_storage
- flutter_riverpod (state management)
- go_router (navigation)
- cached_network_image
- image_picker
- mobile_scanner (QR scanning)
- flutter_animate
- intl (date formatting)

**Firebase Setup:**
- Configure for Android
- Enable Authentication (Email, Google, Apple)
- Enable Firestore with security rules
- Enable Storage for images
```

---

## 1.2 Theme & Design System

```
Create the ThriveUp design system matching iOS "Quirky & Lively" aesthetic.

**Colors:**
- Primary/Brand Orange: #FF6B35 (thriveOrange)
- Background: SystemGroupedBackground equivalent
- Card: White with subtle shadows
- Text Primary: Black
- Text Secondary: Gray

**Typography:**
- Headlines: System font, heavy weight, rounded
- Body: System font, medium weight
- Labels: System font, bold, letter-spacing 1-2

**Component Styles:**

1. **Cards (Bento Style):**
   - Rounded corners: 24-32px
   - Subtle shadow: 0.05 opacity, 15px blur
   - White background
   
2. **Buttons:**
   - Primary: Black background, white text, capsule shape
   - Secondary: White background, black text
   - FAB: Black with white icon
   
3. **Input Fields:**
   - Pill-shaped label badges (gray background)
   - Clean text fields with minimal borders
   - Capsule-shaped containers

4. **Tab Bars:**
   - Custom segmented control (capsule pills)
   - Animated selection indicator
   - matchedGeometryEffect equivalent animations

**Animations:**
- Spring animations (response: 0.6, damping: 0.7)
- Entry animations with staggered offsets
- Scale button press effects
```

---

## 1.3 Data Models

```
Create all data models with Firestore serialization.

**UserModel:**
Fields:
- id (uid in Firestore)
- name: String
- email: String
- profileImageURL: String?
- bio: String?
- techStack: List<String>
- interests: List<String>
- userType: String ("user" or "host")
- role: String?
- phoneNumber: String? (maps from "phone", "ContactDetails", "phoneNumber")
- college: String? (legacy)
- university: String? (primary)
- collegeId: String? (maps from "collegeId" or "college_id")
- collegeEmail: String?
- personalEmail: String?
- isApproved: bool (default: true)
- isEmailVerified: bool (from OTP verification)
- yearOfStudy: String?
- course: String?
- department: String?
- specialization: String?
- githubUrl: String?
- linkedinUrl: String?
- poc: String? (from "POC" in DB)
- description: String? (from "Description" in DB)
- eventGroups: List<String>
- groups: List<String>
- clubName: String? (for organizers)
- clubPhotoURL: String? (for organizers)
- createdAt: DateTime
- updatedAt: DateTime?
- lastActive: DateTime?

Computed:
- isOrganizer: bool => userType == "host"

Methods:
- toFirestore() → Map<String, dynamic>
- fromFirestore(DocumentSnapshot) → UserModel
- IMPORTANT: Handle backward compatibility for field variations

**EventModel:**
Fields:
- eventId: String
- title: String
- category: String
- attendanceCount: int
- organizerName: String
- date: String
- time: String
- location: String
- locationDetails: String
- imageName: String (URL)
- speakers: List<Speaker>
- userId: String? (legacy organizer ID)
- organizerUid: String? (new organizer ID)
- description: String?
- latitude: double?
- longitude: double?
- tags: List<String>
- collegeId: List<String> (eligible colleges)
- deadlineDate: DateTime?
- createdAt: DateTime?
- updatedAt: DateTime?
- status: String? (inprocess, accepted, approved)

Computed:
- organizerId: String => organizerUid ?? userId

**RegistrationModel:**
Fields:
- id: String
- eventId: String
- uid: String (user ID)
- name: String
- collegeEmailID: String
- personalEmailID: String?
- contactNumber: String
- registrationNo: String?
- course: String?
- department: String?
- section: String?
- specialization: String?
- yearOfStudy: String?
- facultyAdvisor: String?
- faNumber: String?
- notes: String?
- registeredAt: DateTime
- hasCheckedIn: bool
- checkedInAt: DateTime?
- ticketId: String?
- ticketUrl: String?

**Speaker Model:**
- name: String
- designation: String
- photoURL: String?

**ChatModel, FriendRequest, Friendship models** (see Phase 6-7)
```

---

# PHASE 2: Authentication & Onboarding

## 2.1 Auth Repository & Service

```
Create the authentication layer with Firebase.

**AuthRepository:**
Methods:
- signInWithEmail(email, password) → Future<User>
- signUpWithEmail(email, password) → Future<User>
- signInWithGoogle() → Future<User>
- signInWithApple() → Future<User>
- signOut() → Future<void>
- sendPasswordReset(email) → Future<void>
- getCurrentUser() → User?
- authStateChanges() → Stream<User?>

**UserRepository:**
Methods:
- createUser(UserModel) → Future<void>
- getUser(userId) → Future<UserModel?>
- updateUser(UserModel) → Future<void>
- uploadProfileImage(userId, File) → Future<String>
- searchUsers(query, currentUserId) → Future<List<UserModel>>

**Email OTP Service (Brevo API):**
- API Endpoint: https://api.brevo.com/v3/smtp/email
- Generates 6-digit OTP
- Sends styled HTML email
- Validates OTP input
```

---

## 2.2 Login Screen

```
Create the login screen matching iOS design.

**Layout:**
1. Header Section:
   - "Welcome Back" + "to" (horizontal)
   - App Icon (48x48) + "ThriveUp" (large, bold)
   
2. Input Card (white, rounded):
   - EMAIL label (pill-shaped gray badge)
   - Email text field
   - Divider
   - PASSWORD label (pill badge)
   - Password field with show/hide toggle
   
3. Forgot Password Link:
   - Text button, right-aligned
   
4. Sign In Button:
   - Black background, full width
   - Two-line text: "READY?" small + "Sign In" large
   - Right arrow icon
   
5. Social Sign-in Section:
   - "or continue with" divider
   - Google button (white card, icon + text)
   - Apple button (black card, icon + text)
   
6. Sign Up Link:
   - "Don't have an account?" + "Sign Up" button

**Animations:**
- Fade and slide in on appear
- Button scale on press
```

---

## 2.3 Sign Up Screen (3-Step Flow)

```
Create multi-step registration with OTP verification.

**Step Indicator:**
- Progress dots or bar showing current step

**Step 1 - Basic Info:**
Header: "Let's Get" (small) + "Started!" (large)

Fields:
- Profile Photo picker (circular)
- Name input
- Email input
- Password + Confirm Password (with show/hide)

Action: "VERIFY" → "Verify Email" button
→ Triggers OTP email via Brevo API
→ Shows OTP verification modal

OTP Modal:
- 6 digit input boxes
- Countdown timer (60s)
- Resend button
- On success: isEmailVerified = true, proceed to Step 2

**Step 2 - Contact & Profile:**
Header: "Complete" (small) + "Profile!" (large)

Fields:
- Phone Number
- University (dropdown with top colleges)
- Description/Bio (multiline)
- GitHub URL
- LinkedIn URL

Action: "READY?" → "Next Step"

**Step 3 - Interests:**
Header: "Pick Your" (small) + "Interests!" (large)

Selection Grids:
- Interests: Cultural, Fun & Ent., Hackathons, Tech, Sports, Education, Social
- Tech Stack: Backend, Frontend, Data Science, UI/UX, Mobile, DevOps, AI/ML, Web3

Terms checkbox + link

Action: "ALL SET?" → "Sign Up"
→ Creates Firebase Auth user
→ Uploads profile image to Storage
→ Creates Firestore user document with isEmailVerified status

**Fields saved to Firestore:**
uid, name, email, phone, role: "user", userType: "user",
isApproved: true, isEmailVerified: (from OTP),
university, collegeId (extracted from email domain),
collegeEmail, profileImageURL, linkedinUrl, githubUrl,
interests, techStack, createdAt, updatedAt
```

---

## 2.4 Auth State & Routing

```
Create role-based navigation after authentication.

**AuthProvider (Riverpod):**
- currentUser: UserModel?
- isAuthenticated: bool
- isLoading: bool
- Listen to Firebase auth state changes
- Load user profile on authentication

**GoRouter Configuration:**
Routes:
- /onboarding → OnboardingScreen
- /login → LoginScreen  
- /signup → SignUpScreen
- /home → MainTabView (for users)
- /organizer → OrganizerMainView (for hosts)

Redirect Logic:
1. If not authenticated → /login
2. If authenticated:
   - If userType == "host" → /organizer
   - Else → /home

**Regular User Tabs:**
1. Discover (EventDiscoveryView)
2. Flicked (FlickedView - swipe)
3. Engage (ChatListView)
4. People (PeopleView)
5. Profile (ProfileView)

**Organizer Tabs:**
1. Dashboard (OrganizerEventsView)
2. Create (CreateEventView)
3. Messages (OrganizerChatListView)
4. Profile (ProfileView with organizer badge)
```

---

# PHASE 3: Event Discovery & Details

## 3.1 Event Repository

```
Create the event data layer.

**EventRepository:**
Methods:
- createEvent(EventModel) → Future<String>
- fetchEvent(eventId) → Future<EventModel?>
- updateEvent(EventModel) → Future<void>
- deleteEvent(eventId) → Future<void>
- fetchAllEvents({limit}) → Future<List<EventModel>>
- fetchEventsByCategory(category) → Future<List<EventModel>>
- fetchEventsByOrganizer(userId) → Future<List<EventModel>>
- fetchEventsByStatus(status) → Future<List<EventModel>>
- fetchUpcomingEvents() → Future<List<EventModel>>
- searchEvents(query) → Future<List<EventModel>>
- bookmarkEvent(userId, eventId) → Future<void>
- unbookmarkEvent(userId, eventId) → Future<void>
- getBookmarkedEvents(userId) → Future<List<EventModel>>

**Firestore Queries:**
- Order by createdAt descending
- Filter by category, status, organizer
- Backward compatible: read both collegeId and college_id
```

---

## 3.2 Event Discovery Screen

```
Create the main event feed for users.

**Layout Structure:**

1. **Header:**
   - "Discover" title (large, bold)
   - Right actions: Bookmarks, Notifications, Tickets
   - Each action: circular white button with icon

2. **Collapsible Search:**
   - Expands on scroll up
   - White pill with magnifying glass
   - Filter/clear buttons

3. **Category Filter (Bento Style):**
   - Horizontal scrolling chips
   - Categories: Tech, Cultural, Fun, Hackathons, Sports, etc.
   - Selected state: black background, white text
   - Unselected: white background, black text

4. **Content (when no filter/search):**
   
   a. **Trending Section:**
      - "TRENDING" badge header
      - Horizontal scroll of event cards
      - Large image, title, date overlay
      
   b. **Category Sections:**
      - For each category with events:
        - Category header with "View All" button
        - Horizontal scroll of event cards
      
5. **Content (with filter/search):**
   - Vertical list of filtered events
   - Same card style as discovery

**Event Card Design:**
- Tall aspect ratio (3:4)
- Full-bleed image
- Gradient overlay at bottom
- Category badge (top-left, orange pill)
- Title (bold, white)
- Date & Location (smaller, white)
- Bookmark button (top-right)

**Pull to Refresh:**
- RefreshIndicator
- Reload events from Firestore
```

---

## 3.3 Event Detail Screen

```
Create the full event detail view.

**Layout:**

1. **Hero Section (450pt height):**
   - Full-width event image
   - Gradient overlay (bottom to center)
   - Close button (top-right, blur circle)
   - Category badge (bottom-left, orange capsule)
   - Title (large, white, bold)
   - Location with icon (white)

2. **Schedule Row (Bento Cards):**
   - Date card (icon + formatted date)
   - Time card (icon + time)
   - Horizontal layout

3. **About Section (White Card):**
   - "ABOUT" label badge
   - Description text
   - Tags as chips (horizontal flow)

4. **Organizer Section (White Card):**
   - "ORGANIZER" label badge
   - Profile photo + Name + Club
   - "Message" button

5. **Speakers Section (if any):**
   - "SPEAKERS" label badge
   - Horizontal scroll of speaker cards
   - Photo, name, designation

6. **Location Section (White Card):**
   - "LOCATION" label badge
   - Map snapshot (if coordinates)
   - Address text
   - "Open in Maps" button

7. **Bottom Action Bar (Fixed):**
   - Bookmark button (left)
   - Share button
   - "Register Now" button (black, large)
   - Or "Already Registered" / "View Ticket" if registered

**Registration Check:**
- On appear, check if user is registered
- Show appropriate button state
- Navigate to registration or ticket view
```

---

# PHASE 4: Event Registration & Tickets

## 4.1 Registration Repository

```
Create registration data layer.

**RegistrationRepository:**
Methods:
- createRegistration(RegistrationModel) → Future<String>
- fetchRegistration(registrationId) → Future<RegistrationModel?>
- fetchUserRegistrations(userId) → Future<List<RegistrationModel>>
- fetchEventRegistrations(eventId) → Future<List<RegistrationModel>>
- checkUserRegistration(eventId, userId) → Future<RegistrationModel?>
- updateCheckIn(registrationId, checkedIn) → Future<void>
- getRegistrationStats(eventId) → Future<Map>

On registration create:
- Auto-add user to event group chat
- Generate ticket ID
```

---

## 4.2 Registration Form Screen

```
Create event registration form (CreateEventView style).

**Header:**
- "Event" (small, gray) + "Registration" (large, black)
- Close button (red capsule with X)

**Event Hero Card:**
- Event image (rounded)
- Title, Date, Location overlaid

**Form Sections (White Cards):**

1. **Your Name:**
   - Pre-filled from user profile
   - Large text input

2. **Contact Details Card:**
   - College Email (pre-filled, required)
   - Personal Email (optional)
   - Contact Number (pre-filled, required)
   - Registration Number

3. **Year of Study (Expanding Black Card):**
   - Tap to expand options
   - 1st Year through 5th Year + Alumni
   - Animated expand/collapse

4. **Academic Info Card:**
   - Course
   - Department  
   - Section
   - Specialization
   - Faculty Advisor
   - FA Number

5. **Notes (Optional):**
   - Multiline text area

**Register Button:**
- Black, full width
- "REGISTER" small + "Confirm Registration" large
- Loading state during submission

**Success Popup:**
- Full-screen overlay
- Success animation (checkmark)
- Ticket ID display
- QR Code preview
- "View Ticket" button
- "Done" to dismiss

**Pre-fill Logic:**
- Load user profile data
- Fill name, email, phone, course, department, year
```

---

## 4.3 Event Ticket Screen

```
Create the digital ticket with QR code.

**Layout:**

1. **Ticket Header (Gradient):**
   - Ticket icon
   - "Your Event Ticket"
   - Ticket ID badge

2. **QR Code Section:**
   - "Scan to Check In" label
   - Large QR code (250x250)
   - QR data format: "THRIVEUP:{registrationId}:{eventId}:{userId}"
   - Help text

3. **Event Details Section:**
   - Event title
   - Date and time
   - Location

4. **User Details Section:**
   - Attendee name
   - Email
   - Registration timestamp

5. **Important Notes:**
   - Instructions for check-in
   - Contact information

**Actions:**
- Share ticket (generate text/image)
- Add to wallet (optional)
- Done button

**QR Code Generation:**
- Use qr_flutter package
- Encode registration details
- High error correction
```

---

## 4.4 My Tickets & Registered Events

```
Create user's registration history views.

**MyTicketsScreen:**

1. **Header:**
   - "My Tickets" title
   - Filter tabs: Upcoming, Past, All

2. **Tickets List:**
   - Visual ticket cards (mini version)
   - Event thumbnail + title
   - Date + ticket number
   - Status badge (upcoming/past/checked-in)
   - Tap opens full EventTicketScreen

3. **Empty State:**
   - Ticket icon
   - "No tickets yet"
   - "Browse events" CTA button

**MyRegisteredEventsScreen:**

1. **Tabs:**
   - Upcoming
   - Past

2. **Events List:**
   - Event cards with registration status
   - Check-in badge if applicable
   - Tap opens RegisteredEventDetailScreen

3. **RegisteredEventDetailScreen:**
   - Full event details
   - Registration info section
   - "View My Ticket" button
   - Event group chat access
```

---

# PHASE 5: Flicked (Swipe) Feature

## 5.1 Flicked View

```
Create Tinder-style event discovery with swipe.

**Layout:**

1. **Header:**
   - "Flick" title (large) + orange dot
   - Filter button (white circle)

2. **Card Stack:**
   - Stack of 3 visible cards (scaled/offset)
   - Top card is interactive
   - Swipe gestures enabled

3. **Swipe Actions:**
   - Right swipe → Bookmark event
   - Left swipe → Skip event
   - Tap → Open event detail

**SwipeableEventCard:**

Design:
- Full card with event image
- Gradient overlay at bottom
- Category badge (top-left)
- Title (large, white)
- Date, time, location (white)
- Organizer badge (bottom)

Swipe Mechanics:
- Drag gesture detection
- Rotation based on drag offset
- Threshold for action trigger (150px)
- Color overlay on drag (green/red)
- Like/Nope indicator badges

Stack Animation:
- Removed card animates out
- Next card scales up to front
- New card added to back

**Category Filter Modal:**
- Full-screen overlay
- Grid of category options
- Apply/Reset buttons
- Filters event list

**Empty State:**
- "No more events!"
- "Check back later" message
- Refresh button

**Loading State:**
- Spinning animation
- "LOADING" text

**Events Loading:**
- Load events matching user interests
- Paginate as user swipes through
```

---

# PHASE 6: Messaging & Chats

## 6.1 Chat Repository

```
Create the messaging data layer.

**ChatModel:**
Fields:
- id: String
- participantIds: List<String>
- participantNames: List<String>
- lastMessage: String?
- lastMessageTime: DateTime?
- unreadCount: int
- type: String ("direct" or "group")
- groupName: String?
- groupImageURL: String?
- eventId: String? (for event groups)
- creatorId: String?
- onlyOrganizerMessaging: bool

Methods:
- otherParticipantName(currentUserId) → String

**ChatMessage Model:**
- id: String
- chatId: String
- senderId: String
- senderName: String
- senderImageURL: String?
- content: String
- timestamp: DateTime
- type: MessageType (text, image)
- isRead: bool

**ChatRepository:**
Methods:
- fetchUserChats(userId) → Future<List<ChatModel>>
- getChatById(chatId) → Future<ChatModel?>
- getMessages(chatId, {limit}) → Stream<List<ChatMessage>>
- sendMessage(chatId, ChatMessage) → Future<void>
- findOrCreateDirectChat(userId1, userId2, names) → Future<String>
- createGroupChat(name, participantIds, eventId?) → Future<String>
- markAsRead(chatId, userId) → Future<void>
- deleteChat(chatId) → Future<void>
```

---

## 6.2 Chat List Screen

```
Create the conversations list (Engage tab).

**Layout:**

1. **Navigation Title:**
   - "Messages"

2. **Empty State:**
   - Chat bubble icon (orange tint)
   - "No Conversations Yet"
   - "Join event groups or find friends to start chatting."

3. **Search Bar:**
   - White pill container
   - Search icon + text field
   - Clear button

4. **Chat List:**
   - Sorted by lastMessageTime (recent first)
   
   Each Row:
   - Avatar (circular, 50px)
   - Name (bold if unread)
   - Last message preview (truncated)
   - Timestamp (relative: "2m", "1h", "Yesterday")
   - Unread count badge (if any)
   
   Tap → ChatDetailScreen

5. **Menu Options:**
   - Refresh names
   - Clean duplicates
```

---

## 6.3 Chat Detail Screen

```
Create the conversation view with real-time messaging.

**Layout:**

1. **App Bar:**
   - Back button
   - Avatar
   - Chat/group name
   - "Typing..." subtitle when active
   - Menu (View profile, Mute, Delete)

2. **Messages List:**
   - Reverse list (newest at bottom)
   - Load more on scroll up
   - Date separators

3. **Message Bubbles:**

   Sent (right side):
   - Orange/black background
   - White text
   - Time below
   - Read receipt (✓✓)

   Received (left side):
   - Light gray background
   - Dark text
   - Sender name above (in groups)
   - Avatar to left (in groups)
   - Time below

4. **Input Area (fixed bottom):**
   - Text field with placeholder
   - Attachment button (images)
   - Send button (disabled when empty)

**Features:**
- Real-time updates via Firestore listener
- Auto-scroll on new message
- Image message support
- Typing indicator
- Message pagination (20 per load)
```

---

# PHASE 7: People & Friends System

## 7.1 Friends Repository

```
Create the social connections layer.

**FriendRequest Model:**
- id: String
- fromUserId: String
- fromUserName: String
- fromUserImageUrl: String?
- fromUserCollegeId: String?
- toUserId: String
- toUserName: String?
- status: String (pending, accepted, rejected, blocked)
- createdAt: DateTime
- respondedAt: DateTime?

**Friendship Model:**
- id: String
- oderId: String
- friendId: String
- friendName: String
- friendImageUrl: String?
- friendCollegeId: String?
- createdAt: DateTime

**FriendsRepository:**
Methods:
- sendFriendRequest(fromUser, toUserId) → Future<void>
- acceptRequest(requestId) → Future<void>
- rejectRequest(requestId) → Future<void>
- cancelRequest(requestId) → Future<void>
- removeFriend(userId, friendId) → Future<void>
- blockUser(userId, blockedUserId) → Future<void>
- getFriends(userId) → Stream<List<Friendship>>
- getIncomingRequests(userId) → Stream<List<FriendRequest>>
- getSentRequests(userId) → Stream<List<FriendRequest>>
- searchUsers(query, currentUserId) → Future<List<UserModel>>
- getFriendshipStatus(userId, otherUserId) → Future<String?>

IMPORTANT: Query both college_id and collegeId for compatibility
```

---

## 7.2 People View (3 Segments)

```
Create the People tab with segmented content.

**Header:**
- Floating tab switcher (capsule pills)
- Segments: "Explore", "Requests", "Friends"
- Animated selection with matchedGeometryEffect

**Explore Segment (UserSearchView):**

1. Search bar (white pill)
2. Search results list:
   - User avatar
   - Name
   - College badge
   - Action button:
     - "Add Friend" if not connected
     - "Request Sent" if pending
     - "Friends ✓" if connected

**Requests Segment (FriendRequestsView):**

1. "Incoming Requests" section:
   - User avatar + name + college
   - Accept button (green)
   - Reject button (red)

2. "Sent Requests" section:
   - User avatar + name
   - "Pending" badge
   - Cancel button

**Friends Segment (FriendsListView):**

1. Header:
   - "Friends" title
   - Count badge

2. Search bar

3. Friends Grid (2 columns):
   - Friend card with:
     - Avatar
     - Name
     - Message button
     - Profile button
     - Remove option (context menu)

Tap message → Start chat
Tap profile → FriendProfileSheet
```

---

# PHASE 8: Groups & Communities

## 8.1 Groups Repository

```
Create groups data layer.

**EventGroupModel:**
- id: String
- eventId: String
- eventName: String
- eventImageUrl: String?
- memberIds: List<String>
- memberCount: int
- createdAt: DateTime
- chatId: String?
- onlyOrganizerMessaging: bool

**UserGroupModel:**
- id: String
- name: String
- description: String?
- imageUrl: String?
- creatorId: String
- memberIds: List<String>
- isPublic: bool
- createdAt: DateTime
- chatId: String?

**GroupRepository:**
Methods:
- getEventGroups(userId) → Stream<List<EventGroupModel>>
- getUserGroups(userId) → Stream<List<UserGroupModel>>
- createUserGroup(name, description, members) → Future<String>
- joinGroup(groupId, userId) → Future<void>
- leaveGroup(groupId, userId) → Future<void>
- deleteGroup(groupId) → Future<void>
```

---

## 8.2 Groups List Screen

```
Create the Groups tab view.

**Layout:**

1. **Tabs:**
   - Event Groups
   - User Groups (if implemented)

2. **Event Groups Tab:**
   - Search bar
   - List of event group cards:
     - Event image as avatar
     - Event/group name
     - Member count
     - Last activity
   - Tap → Group detail / chat

3. **Empty State:**
   - Calendar icon
   - "No Event Groups"
   - "Register for events to join their group chats"

**GroupDetailScreen:**

1. Header:
   - Group image (large)
   - Group name
   - Member count badge

2. Event Details:
   - Linked event info
   - Event date

3. Members Section:
   - First 5 avatars
   - "See All" for full list

4. Actions:
   - "Open Chat" button
   - "Leave Group" button

5. Admin Controls (for creator):
   - Edit settings
   - Remove members
   - Toggle messaging permissions
```

---

# PHASE 9: Profile & Settings

## 9.1 Profile View

```
Create the user profile screen.

**Layout:**

1. **Header:**
   - "Profile" title (large)
   - Edit button (black circle, pencil icon)

2. **Bento Row 1 - Identity:**

   Left (2/3 width) - Avatar Card:
   - Full profile image
   - Gradient overlay at bottom
   - Name (large, white)
   - Bio (smaller, white)
   - Organizer badge (if host)
   
   Right (1/3 width) - Stats Stack:
   - Events count (orange card)
   - Friends count (blue card, tappable)
   - For organizers: Completed + Upcoming

3. **Quick Links Card:**
   - GitHub button (if set)
   - LinkedIn button (if set)
   - Opens external URLs

4. **Interests Section:**
   - Horizontal chip list
   - Colored interest badges

5. **Tech Stack Section:**
   - Horizontal chip list
   - Tech skill badges

6. **Academic Info Card:**
   - University/College
   - Course
   - Department
   - Year of Study
   - Specialization

7. **My Events Card (Black):**
   - "MY EVENTS" label
   - Arrow icon
   - Tap → MyRegisteredEventsScreen
   
8. **My Tickets Card (Orange):**
   - "MY TICKETS" label
   - Ticket icon
   - Tap → MyTicketsScreen

9. **Organizer Section (if host):**
   - QR Scanner button (expandable)
   - Event selector
   - Stats preview

10. **Sign Out Button:**
    - Red outline
    - Confirmation dialog
```

---

## 9.2 Edit Profile Screen

```
Create profile editing form.

**Header:**
- "Edit Profile" title
- Cancel button (left)
- Save button (right)

**Profile Photo:**
- Current photo (large, circular)
- "Change Photo" button
- Image picker integration

**Form Sections:**

1. Basic Info:
   - Name (text input)
   - Bio (multiline)

2. Contact:
   - Phone Number
   - Personal Email

3. Academic:
   - Year of Study (dropdown)
   - Course
   - Department
   - Specialization

4. Social Links:
   - GitHub URL
   - LinkedIn URL

5. Interests (grid selection):
   - Toggle chips on/off
   - At least 1 required

6. Tech Stack (grid selection):
   - Toggle chips on/off

**For Organizers:**
- Club Name field
- Club Photo picker
- POC field

**Save Flow:**
- Validation
- Upload new photo if changed
- Update Firestore
- Pop back on success
```

---

# PHASE 10: Organizer Dashboard

## 10.1 Organizer Main View

```
Create the organizer's main navigation.

**Tab Structure:**
1. Dashboard (OrganizerEventsView)
2. Create (CreateEventView)
3. Messages (OrganizerChatListView)
4. Profile (ProfileView)

**Profile Tab Override:**
- Show profile image in tab bar
- Blue ring when selected
- Tap opens ProfileView

**OrganizerEventsView:**

1. Header:
   - "My Events" or "Dashboard" title
   - Tilted background decorative icons

2. Status Filter (Black Card Selector):
   - Tap to expand
   - Options: All Events, Reviewing, Live
   - Icon + label for each
   - Animated expand/collapse

3. Events List:
   - Quirky card design
   - Event image + title
   - Date + status badge
   - Registration count
   - Action menu (edit, delete, view insights)

4. Empty State:
   - Illustration
   - "No events yet"
   - "Create your first event!" CTA

**Card Actions:**
- Tap → OrganizerEventDetailScreen
- Context menu: Delete with confirmation
```

---

## 10.2 Organizer Registrations View

```
Create registration management interface.

**Modes:**
1. Global (all events) - from Insights tab
2. Single Event - from event detail

**Layout:**

1. **Header:**
   - Title ("Registrations" or "Insights")
   - Event image (single event mode)
   - Export button
   - Edit button

2. **Event Selector (global mode):**
   - Dropdown black card
   - List of organizer's events
   - Auto-selects most recent

3. **Stats Section:**
   - Total registrations
   - Checked in count
   - Pending count
   - Visual cards with icons

4. **Filter Section:**
   - Year of Study filter (horizontal chips)
   - Department filter (horizontal chips)
   - Clear all option

5. **Search Bar:**
   - Search by name, email, registration number

6. **Registrations List:**
   - Each row:
     - Avatar
     - Name (bold if not checked in)
     - Course + Year badge
     - Department
     - Check-in status icon
   - Tap → RegistrationDetailScreen

7. **FAB (single event mode):**
   - "CHECK-IN" + "Scan QR Code"
   - Opens QRCodeScannerView

**Export Feature:**
- Generate CSV with all registration data
- Share sheet to save/send file
```

---

## 10.3 Registration Detail View

```
Create individual registration detail.

**Header:**
- Attendee photo (large)
- Name
- Status badge (Registered / Checked In)

**Info Sections:**

1. Contact Info:
   - Email
   - Phone
   - Registration Number

2. Academic Info:
   - Course
   - Department
   - Year of Study
   - Section
   - Specialization

3. Faculty Info:
   - Faculty Advisor
   - FA Number

4. Registration Info:
   - Registered at (timestamp)
   - Ticket ID
   - Notes (if any)

5. Check-in Section:
   - Check-in status toggle
   - Checked in timestamp (if applicable)
   - Manual check-in button

**Actions:**
- Check In / Undo Check-in button
- Contact attendee (email/phone)
```

---

# PHASE 11: Event Creation & Management

## 11.1 Create Event Screen

```
Create the event creation form (premium design).

**Layout (Scrollable):**

1. **Header:**
   - "Create" (small) + "Event" (large)
   - Reset button (red capsule)

2. **Image Picker (Tall Poster):**
   - 3:4 aspect ratio placeholder
   - Tap to select image
   - Upload progress indicator
   - Preview with remove option

3. **Essentials Section (White Card):**
   - "TITLE" label
   - Title text field (large)
   - "DESCRIPTION" label  
   - Description multiline field

4. **Category Section (Expanding Black Card):**
   - Current category display
   - Tap to expand options
   - Grid of category chips
   - Animated expand/collapse

5. **Schedule Section (Visual Cards):**
   - Date card → Date picker sheet
   - Time card → Time picker sheet
   - Deadline card → Deadline picker
   - Black text, premium sheet styling

6. **Location Section:**
   - Map snapshot preview (if coordinates set)
   - Location text field
   - "Pick on Map" button → MapLocationPicker
   - Auto-fill from map selection

7. **Extras Section:**
   
   Speakers:
   - List of added speakers
   - Each: photo, name, designation, remove
   - "Add Speaker" button → AddSpeakerSheet
   
   Target Audience:
   - College selector chips
   - Multi-select (SRM, VIT, BITS, etc.)
   - "All Colleges" option

8. **Publish Button:**
   - Black, full width
   - "ALL SET?" + "Publish Event"
   - Loading state during publish
   - Success animation

**On Publish:**
- Upload image to Firebase Storage
- Create event document in Firestore
- Auto-create event group chat
- Navigate back with success

**Edit Mode:**
- Pre-fill all fields from existing event
- "Save Changes" instead of "Publish"
- Update document on save
```

---

## 11.2 Map Location Picker

```
Create the location selection interface.

**Layout:**

1. **Header:**
   - Search bar at top
   - Close button (right)

2. **Map View:**
   - Full screen map
   - Center marker pin
   - Current location button

3. **Search Suggestions:**
   - Overlay list on search
   - Location autocomplete
   - Tap to select and center map

4. **Bottom Sheet:**
   - Selected address display
   - Confirm button
   - Cancel button

**Features:**
- Google Maps or MapKit integration
- Reverse geocoding for address
- Save coordinates + address string
- Dark mode support
```

---

# PHASE 12: QR Scanner & Check-ins

## 12.1 QR Code Scanner Screen

```
Create the organizer check-in scanner.

**Layout:**

1. **Header (Overlay on camera):**
   - "Scan" (small) + "QR Code" (large, white)
   - Close button (red capsule)

2. **Camera View:**
   - Full screen camera preview
   - Semi-transparent dark overlay
   - Clear scanning window (rounded rect)
   - Animated frame corners
   - Pulsing glow effect

3. **Event Info Card (Bottom):**
   - Event thumbnail + title + date
   - Stats row:
     - Registered count
     - Checked in count
     - Remaining count

**Scan Result Handling:**

**Valid & Not Checked In:**
- Success haptic
- Green overlay flash
- "✓ Checked In" message
- Attendee name display
- Auto-mark in Firestore
- Auto-dismiss after 2 seconds
- Ready for next scan

**Already Checked In:**
- Yellow/warning overlay
- "Already Checked In" message
- Show check-in timestamp
- Dismiss to continue

**Invalid QR:**
- Red error overlay
- "Invalid QR Code" message
- "Not registered for this event"
- Dismiss to continue

**Wrong Event:**
- Warning overlay
- Show which event ticket is for
- Option to switch events

**Manual Lookup:**
- Text input for registration ID
- Search by name option
- Fallback when QR won't scan

**QR Data Format:**
"THRIVEUP:{registrationId}:{eventId}:{userId}"

**Technical:**
- Use mobile_scanner package
- Decode and validate format
- Query Firestore for registration
- Update hasCheckedIn field
- Increment check-in counter
```

---

# APPENDIX: Firestore Collections Reference

```
**Collections Structure:**

users/{userId}
├── uid: String
├── name: String
├── email: String
├── phone / ContactDetails / phoneNumber: String
├── profileImageURL: String?
├── bio: String?
├── userType: String ("user" | "host")
├── role: String?
├── college / university: String?
├── collegeId / college_id: String?
├── collegeEmail: String?
├── personalEmail: String?
├── isApproved: bool
├── isEmailVerified: bool
├── yearOfStudy: String?
├── course: String?
├── department: String?
├── specialization: String?
├── interests: [String]
├── techStack: [String]
├── githubUrl: String?
├── linkedinUrl: String?
├── POC: String?
├── Description: String?
├── eventGroups: [String]
├── groups: [String]
├── clubName: String?
├── clubPhotoURL: String?
├── createdAt: Timestamp
├── updatedAt: Timestamp?
└── lastActive: Timestamp?

events/{eventId}
├── eventId: String
├── title: String
├── category: String
├── attendanceCount: int
├── organizerName: String
├── userId / organizerUid: String
├── date: String
├── time: String
├── location: String
├── locationDetails: String
├── imageName: String (URL)
├── description: String?
├── latitude: double?
├── longitude: double?
├── tags: [String]
├── collegeId / college_id: [String]
├── speakers: [Speaker]
├── deadlineDate: Timestamp?
├── status: String?
├── createdAt: Timestamp
└── updatedAt: Timestamp?

registrations/{registrationId}
├── id: String
├── eventId: String
├── uid: String
├── name: String
├── collegeEmailID: String
├── personalEmailID: String?
├── contactNumber: String
├── registrationNo: String?
├── course: String?
├── department: String?
├── section: String?
├── specialization: String?
├── yearOfStudy: String?
├── facultyAdvisor: String?
├── faNumber: String?
├── notes: String?
├── registeredAt: Timestamp
├── hasCheckedIn: bool
├── checkedInAt: Timestamp?
├── ticketId: String?
└── ticketUrl: String?

chats/{chatId}
├── id: String
├── participantIds: [String]
├── participantNames: [String]
├── lastMessage: String?
├── lastMessageTime: Timestamp?
├── type: String ("direct" | "group")
├── groupName: String?
├── groupImageURL: String?
├── eventId: String?
├── creatorId: String?
├── onlyOrganizerMessaging: bool
└── messages/{messageId} (subcollection)
    ├── id: String
    ├── senderId: String
    ├── senderName: String
    ├── content: String
    ├── timestamp: Timestamp
    ├── type: String
    └── isRead: bool

friendRequests/{requestId}
├── id: String
├── fromUserId: String
├── fromUserName: String
├── fromUserImageUrl: String?
├── fromUserCollegeId: String?
├── toUserId: String
├── toUserName: String?
├── status: String
├── createdAt: Timestamp
└── respondedAt: Timestamp?

friendships/{friendshipId}
├── id: String
├── oderId: String
├── friendId: String
├── friendName: String
├── friendImageUrl: String?
├── friendCollegeId: String?
└── createdAt: Timestamp

eventGroups/{groupId}
├── id: String
├── eventId: String
├── eventName: String
├── memberIds: [String]
├── chatId: String?
└── createdAt: Timestamp
```

---

# APPENDIX: User vs Organizer Feature Matrix

| Feature | Regular User | Organizer (Host) |
|---------|-------------|------------------|
| **Bottom Tabs** | Discover, Flicked, Engage, People, Profile | Dashboard, Create, Messages, Profile |
| **Event Discovery** | ✅ Full access | Limited (own events) |
| **Event Creation** | ❌ | ✅ |
| **QR Scanner** | ❌ | ✅ |
| **Registration View** | Own registrations | All event registrations |
| **Analytics** | ❌ | ✅ Event insights |
| **Profile Badge** | None | "Organizer" badge |
| **Extra Profile Fields** | None | clubName, clubPhotoURL, POC |
| **Chat Permissions** | Standard | Can restrict group messaging |

---

# Implementation Notes

1. **State Management:** Use Riverpod for reactive state across the app.

2. **Navigation:** Use go_router with role-based redirects.

3. **Backward Compatibility:** Always handle multiple field name variations when reading from Firestore.

4. **Performance:**
   - Paginate all lists (20 items)
   - Lazy load images with cached_network_image
   - Use const constructors

5. **Animations:**
   - Use flutter_animate for entry animations
   - Spring physics for interactions
   - Staggered delays for list items

6. **Offline Support:**
   - Enable Firestore persistence
   - Cache images locally
   - Queue writes for later

7. **Error Handling:**
   - User-friendly error messages
   - Retry mechanisms
   - Graceful degradation

---

**End of Flutter Android Development Guide**
