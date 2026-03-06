# ThriveUp - Host Events & Registrations Flow

This document explains how a **host (organizer)** finds their posted events, views event details, and manages registrations in the ThriveUp iOS application.

---

## Table of Contents
1. [Overview](#overview)
2. [Data Architecture](#data-architecture)
3. [Organizer Dashboard Flow](#organizer-dashboard-flow)
4. [Event Card Details](#event-card-details)
5. [Event Insights & Registrations](#event-insights--registrations)
6. [Firestore Queries](#firestore-queries)
7. [Key Files Reference](#key-files-reference)

---

## Overview

When a user is logged in as a **host** (`userType = "host"`), they have access to the **Organizer Dashboard**. This dashboard displays all events they have created and allows them to:

- View all their posted events
- Filter events by status (All, Reviewing, Live)
- View detailed registration statistics for each event
- See the list of registered participants
- Filter participants by year of study and department
- Export registrations to CSV
- Scan QR codes for event check-in
- Edit or delete their events

---

## Data Architecture

### User Types
```swift
// UserModel.swift
var userType: String  // "user" or "host"

// Computed property
var isOrganizer: Bool {
    return userType == "host"
}
```

### Event Ownership
Each event stores the creator's user ID:
```swift
// EventModel fields
var userId: String       // The organizer's user ID (owner)
var eventId: String      // Unique event identifier
var status: String?      // "inprocess", "accepted", "approved", "rejected"
```

### Registration Data
```swift
// RegistrationModel fields
var id: String           // Registration document ID
var eventId: String      // Associated event ID
var uid: String          // Registered user's ID
var name: String         // User's name
var collegeEmailID: String?
var contactNumber: String?
var department: String?
var yearOfStudy: String?
// ... more fields
```

---

## Organizer Dashboard Flow

### Step 1: Loading Host's Events

When the organizer opens their dashboard, the app fetches all events where `userId` matches their user ID.

**File:** `OrganizerEventsView.swift`

```swift
// 1. Get current user ID from AuthViewModel
guard let userId = authViewModel.currentUser?.id else { return }

// 2. Fetch events created by this user
let fetchedEvents = try await eventRepository.fetchEventsByOrganizer(userId: userId)

// 3. Sort by creation date (newest first)
myEvents = fetchedEvents.sorted {
    if let d1 = $0.createdAt, let d2 = $1.createdAt { return d1 > d2 }
    return $0.eventId > $1.eventId
}
```

**Repository Method:** `EventRepository.swift`

```swift
func fetchEventsByOrganizer(userId: String) async throws -> [EventModel] {
    print("🔍 Fetching events for organizer: \(userId)")
    
    // Query events where userId matches the organizer's ID
    let snapshot = try await db.collection("events")
        .whereField("userId", isEqualTo: userId)
        .getDocuments()
    
    let events = snapshot.documents.compactMap { EventModel.fromFirestore($0) }
    
    // Sort by createdAt if available
    let sortedEvents = events.sorted { event1, event2 in
        if let date1 = event1.createdAt, let date2 = event2.createdAt {
            return date1 > date2
        }
        return event1.date > event2.date
    }
    
    return sortedEvents
}
```

### Step 2: Status Filtering

The dashboard allows filtering events by their approval status:

| Filter | Matches Status Values |
|--------|----------------------|
| **All Events** | Shows all events |
| **Reviewing** | `status == "inprocess"` |
| **Live Events** | `status == "accepted"` or `status == "approved"` |

```swift
enum StatusFilter: String, CaseIterable {
    case all = "All Events"
    case reviewing = "Reviewing"
    case live = "Live Events"
}

private var filteredEvents: [EventModel] {
    switch selectedStatusFilter {
    case .all:
        return myEvents
    case .reviewing:
        return myEvents.filter { ($0.status?.lowercased() ?? "") == "inprocess" }
    case .live:
        return myEvents.filter { ["accepted", "approved"].contains($0.status?.lowercased() ?? "") }
    }
}
```

---

## Event Card Details

Each event is displayed as a **Quirky Card** showing:

| Element | Description |
|---------|-------------|
| **Event Image** | Full-bleed thumbnail image |
| **Status Badge** | Color-coded pill (Green=Live, Orange=Reviewing, Red=Rejected) |
| **Event Title** | Large, bold title text |
| **Event Date** | Calendar icon with date |
| **Attendance Count** | `"X Going"` with person icon |
| **Action Button** | Arrow button to view details |

**Status Colors:**
```swift
private func statusColor(for status: String) -> Color {
    switch status.lowercased() {
    case "accepted", "approved": return .green
    case "inprocess": return .thriveOrange
    case "rejected": return .red
    default: return .blue
    }
}
```

---

## Event Insights & Registrations

When the organizer taps on an event card, a sheet opens with the **Event Insights View** showing:

### Header Section
- **Hero Image** - Event thumbnail as background
- **Event Title** - Large white text
- **Event Date** - With calendar icon
- **Back Button** - Dismiss the sheet
- **Options Menu** - Edit/Delete event

### Stats Section
Shows the total registration count:
```swift
private var statsSection: some View {
    HStack(spacing: 0) {
        HStack(spacing: 8) {
            Image(systemName: "chart.bar.doc.horizontal.fill")
            Text("Total Registrations")
        }
        Spacer()
        Text("\(filteredRegistrations.count)")
            .font(.system(size: 24, weight: .black))
    }
}
```

### Loading Registrations

**File:** `OrganizerRegistrationsView.swift`

```swift
private func loadRegistrations() async {
    guard let userId = authViewModel.currentUser?.id else { return }
    
    // 1. Fetch all events for organizer
    let fetchedEvents = try await eventRepository.fetchEventsByOrganizer(userId: userId)
    
    // 2. Map event titles for display
    var titles: [String: String] = [:]
    for event in sortedEvents { titles[event.id] = event.title }
    self.eventTitles = titles
    
    // 3. Fetch all registrations for all events
    var allRegs: [RegistrationModel] = []
    for event in sortedEvents {
        let regs = try await registrationRepository.fetchEventRegistrations(eventId: event.id)
        allRegs.append(contentsOf: regs)
    }
    
    // 4. Fetch user profiles for registered users
    let userIds = Array(Set(allRegs.map { $0.uid }))
    let users = try await userRepository.fetchMultipleUsers(userIds: userIds)
    
    // 5. Store everything in state
    self.events = sortedEvents
    self.userProfiles = profiles
    self.allRegistrations = allRegs.sorted(by: { $0.registeredAt > $1.registeredAt })
}
```

**Repository Method:** `RegistrationRepository.swift`

```swift
func fetchEventRegistrations(eventId: String) async throws -> [RegistrationModel] {
    let snapshot = try await db.collection("registrations")
        .whereField("eventId", isEqualTo: eventId)
        .getDocuments()
    
    var registrations: [RegistrationModel] = []
    
    // For each registration, fetch user details from users collection
    for document in snapshot.documents {
        guard let baseRegistration = RegistrationModel.fromFirestore(document) else { continue }
        
        // Fetch user details
        let userDoc = try await db.collection("users").document(baseRegistration.uid).getDocument()
        
        if let userData = userDoc.data() {
            // Enrich registration with user data
            let enrichedRegistration = RegistrationModel(
                id: baseRegistration.id,
                eventId: baseRegistration.eventId,
                uid: baseRegistration.uid,
                name: userData["name"] as? String ?? baseRegistration.name,
                // ... merge more fields
            )
            registrations.append(enrichedRegistration)
        }
    }
    
    return registrations.sorted { $0.timestamp ?? Date() > $1.timestamp ?? Date() }
}
```

### Filtering Registrations

Organizers can filter the registration list by:

1. **Search** - Search by name or email
2. **Year of Study** - Filter pills (1st Year, 2nd Year, etc.)
3. **Department** - Filter pills (CSE, ECE, etc.)

```swift
private func applyFilters() {
    guard let currentEvent = selectedEvent else { return }
    
    // Start with regs for this event
    var results = allRegistrations.filter { $0.eventId == currentEvent.id }
    
    // Year Filter
    if let year = selectedYear {
        results = results.filter { $0.yearOfStudy == year }
    }
    
    // Department Filter
    if let dept = selectedDept {
        results = results.filter { $0.department == dept }
    }
    
    // Search Filter
    if !searchText.isEmpty {
        results = results.filter {
            $0.userName.localizedCaseInsensitiveContains(searchText) ||
            $0.userEmail.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    filteredRegistrations = results
}
```

### Registration Card Display

Each registered person is shown with:
- Profile picture (if available)
- Name
- Email
- Contact number
- Course/Department
- Year of Study
- Registration status

---

## Firestore Queries

### Query 1: Fetch Organizer's Events
```
Collection: events
Query: .whereField("userId", isEqualTo: organizerUserId)
```

### Query 2: Fetch Event Registrations
```
Collection: registrations
Query: .whereField("eventId", isEqualTo: eventId)
```

### Query 3: Fetch User Profile (for enriching registration)
```
Collection: users
Document: userId
```

### Firestore Collections Structure

```
├── users/
│   └── {userId}
│       ├── uid: String
│       ├── name: String
│       ├── email: String
│       ├── userType: "user" | "host"
│       └── ...
│
├── events/
│   └── {eventId}
│       ├── eventId: String
│       ├── userId: String (organizer's ID)
│       ├── title: String
│       ├── status: String ("inprocess", "accepted", "rejected")
│       ├── attendanceCount: Int
│       └── ...
│
├── registrations/
│   └── {registrationId}
│       ├── id: String
│       ├── eventId: String
│       ├── uid: String (registered user's ID)
│       ├── name: String
│       ├── status: String
│       ├── timestamp: Timestamp
│       └── ...
```

---

## Key Files Reference

| File | Purpose |
|------|---------|
| `OrganizerEventsView.swift` | Main dashboard showing all host's events |
| `OrganizerRegistrationsView.swift` | Event insights with registration list |
| `EventRepository.swift` | Firestore operations for events |
| `RegistrationRepository.swift` | Firestore operations for registrations |
| `EventModel.swift` | Event data model with Firestore serialization |
| `RegistrationModel.swift` | Registration data model |
| `OrganizerMainView.swift` | Tab bar container for organizer views |

---

## Flow Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                      HOST LOGIN                                  │
│                  (userType == "host")                           │
└─────────────────────────┬───────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────────┐
│                  ORGANIZER DASHBOARD                             │
│                  (OrganizerEventsView)                          │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  Query: events.whereField("userId", == currentUser.id)   │   │
│  └──────────────────────────────────────────────────────────┘   │
│                          │                                       │
│                          ▼                                       │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  STATUS FILTER: [All Events] [Reviewing] [Live Events]   │   │
│  └──────────────────────────────────────────────────────────┘   │
│                          │                                       │
│                          ▼                                       │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  EVENT CARDS (for each event):                            │   │
│  │  ┌─────────────────────────────────────────────────────┐ │   │
│  │  │ [Image]                              [Status Badge] │ │   │
│  │  │                                                     │ │   │
│  │  │ Event Title                                         │ │   │
│  │  │ 📅 Date           👥 X Going          [→ Button]   │ │   │
│  │  └─────────────────────────────────────────────────────┘ │   │
│  └──────────────────────────────────────────────────────────┘   │
└─────────────────────────┬───────────────────────────────────────┘
                          │
                          │ TAP on Event Card
                          ▼
┌─────────────────────────────────────────────────────────────────┐
│                  EVENT INSIGHTS SHEET                            │
│                (OrganizerRegistrationsView)                     │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  [← Back]  Event Title  📅 Date              [⋮ Menu]   │   │
│  │  ───────────────────────────────────────────────────────  │   │
│  │  [Hero Image Background]                                  │   │
│  └──────────────────────────────────────────────────────────┘   │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  📊 Total Registrations                              42  │   │
│  └──────────────────────────────────────────────────────────┘   │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  🔍 Search candidates...                                  │   │
│  │  [1st Year] [2nd Year] [CSE] [ECE] [Clear]               │   │
│  └──────────────────────────────────────────────────────────┘   │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  REGISTRATION CARDS (for each registration):              │   │
│  │  ┌─────────────────────────────────────────────────────┐ │   │
│  │  │ [Avatar]  Name                                      │ │   │
│  │  │           email@college.edu                         │ │   │
│  │  │           📞 Phone  |  🎓 Department, Year         │ │   │
│  │  └─────────────────────────────────────────────────────┘ │   │
│  └──────────────────────────────────────────────────────────┘   │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │      [CHECK-IN - Scan QR Code]     (Floating Button)     │   │
│  └──────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

---

## Additional Features

### 1. CSV Export
Organizers can export all registration data to a CSV file:
```swift
private func exportToCSV() {
    var csvString = "Event Name,User Name,User Email,Contact Number,..."
    
    for reg in filteredRegistrations {
        csvString += "\(eventName),\(name),\(email),..."
    }
    
    // Write to temp file and share
    let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
    try csvString.write(to: tempURL, atomically: true, encoding: .utf8)
}
```

### 2. QR Code Check-In
The floating "CHECK-IN" button opens a QR scanner to validate attendee tickets:
```swift
Button {
    showScanner = true
} label: {
    HStack {
        VStack(alignment: .leading) {
            Text("CHECK-IN")
            Text("Scan QR Code")
        }
        Image(systemName: "qrcode.viewfinder")
    }
}
.sheet(isPresented: $showScanner) {
    QRCodeScannerView(event: event)
}
```

### 3. Edit/Delete Event
From the options menu, organizers can:
- **Edit Details** - Opens `CreateEventView` in edit mode
- **Delete Event** - Removes the event from Firestore

```swift
Menu {
    Button {
        showEditSheet = true
    } label: {
        Label("Edit Details", systemImage: "pencil")
    }
    
    Button(role: .destructive) {
        Task { await deleteCurrentEvent(event) }
    } label: {
        Label("Delete Event", systemImage: "trash")
    }
}
```

---

## Profile View Design

The Profile View uses a **Bento Grid Layout** - a modern design pattern with cards of varying sizes arranged in a visually appealing grid. The layout differs based on user type (regular user vs organizer).

### Design Philosophy: "Premium Quirky & Lively"
- **Bento Grid Layout** - Cards of varying sizes
- **Bold Typography** - Heavy/Black font weights
- **Rounded Corners** - 24-32pt corner radius
- **Soft Shadows** - Subtle depth with `.shadow()`
- **Entry Animations** - Staggered fade-in effects

---

### Profile Layout Structure

```
┌─────────────────────────────────────────────────────────────────┐
│  Profile                                            [✏️ Edit]   │
│  (42pt Black Font)                                              │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────┬───────────────────────┐
│                                         │  ┌─────────────────┐  │
│                                         │  │      42         │  │
│         PROFILE IMAGE                   │  │    EVENTS       │  │
│         (2/3 width)                     │  │   (Orange)      │  │
│                                         │  └─────────────────┘  │
│  ┌─────────────────────────────────┐   │  ┌─────────────────┐  │
│  │ Name                            │   │  │      12         │  │
│  │ Bio text here...                │   │  │    FRIENDS      │  │
│  └─────────────────────────────────┘   │  │    (Blue)       │  │
│  (Gradient overlay at bottom)          │  └─────────────────┘  │
└─────────────────────────────────────────┴───────────────────────┘
                    (1/3 width stats column)

┌─────────────────────────────────────────────────────────────────┐
│  MY TICKETS                                                     │
│  Event Passes                                        [→ Arrow]  │
│  (Black Card - Full Width)                                      │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│  CAMPUS                                                         │
│  🏛️ SRM University                                              │
│  (White Card with Purple accent)                                │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│  INTERESTS                                                      │
│  [Music] [Tech] [Sports] [Art] [Travel]                        │
│  (White Card with Orange accent - Flow Layout)                  │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│  TECH STACK                                                     │
│  [Swift] [Python] [React] [Firebase]                           │
│  (White Card with Blue accent - Flow Layout)                    │
└─────────────────────────────────────────────────────────────────┘

                        Log Out
```

---

### Regular User Profile

| Section | Description |
|---------|-------------|
| **Header** | "Profile" title (42pt black) + Edit button (black circle) |
| **Avatar Card** | Large profile image with gradient overlay, name & bio at bottom |
| **Stats Column** | Events count (orange) + Friends count (blue, tappable) |
| **My Tickets** | Black card linking to registered events |
| **Campus** | White card showing college/university |
| **Interests** | Flow layout of interest tags (orange accent) |
| **Tech Stack** | Flow layout of tech skills (blue accent) |
| **Logout** | Red text button at bottom |

**Code Structure:**
```swift
// Row 1: Avatar + Stats
HStack(alignment: .top, spacing: 16) {
    // Big Avatar Card (2/3 width)
    ZStack(alignment: .bottomLeading) {
        // Profile Image
        AsyncImage(url: url) { ... }
        
        // Gradient Overlay
        LinearGradient(colors: [.black.opacity(0.7), .clear], ...)
        
        // Name & Bio
        VStack(alignment: .leading) {
            Text(name).font(.system(size: 28, weight: .bold))
            Text(bio).font(.system(size: 14))
        }
    }
    .frame(height: 280)
    .clipShape(RoundedRectangle(cornerRadius: 32))
    
    // Stats Column (1/3 width)
    VStack(spacing: 16) {
        BentoStatCard(value: "42", label: "EVENTS", bgColor: .thriveOrange)
        BentoStatCard(value: "12", label: "FRIENDS", bgColor: .blue)
    }
    .frame(width: 110)
}
```

---

### Organizer Profile

The organizer profile has key differences:

| Section | Difference from User |
|---------|---------------------|
| **Organizer Badge** | Gold checkmark badge on avatar card |
| **Stats** | "COMPLETED" + "UPCOMING" events (not Friends) |
| **Black Card** | "MY EVENTS" selector with QR scanner access |
| **Club Affiliation** | Shows affiliated club name & logo |

**Layout:**
```
┌─────────────────────────────────────────┬───────────────────────┐
│  [✓ Organizer Badge]                    │  ┌─────────────────┐  │
│                                         │  │      15         │  │
│         PROFILE IMAGE                   │  │   COMPLETED     │  │
│                                         │  │   (Orange)      │  │
│                                         │  └─────────────────┘  │
│  ┌─────────────────────────────────┐   │  ┌─────────────────┐  │
│  │ Organizer Name                  │   │  │       8         │  │
│  │ Bio...                          │   │  │   UPCOMING      │  │
│  └─────────────────────────────────┘   │  │    (Blue)       │  │
└─────────────────────────────────────────┴───────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│  MY EVENTS                                                      │
│  SELECT EVENT                              [QR] [▼ Chevron]    │
│  ─────────────────────────────────────────────────────────────  │
│  (Expandable: shows list of events to scan QR for)              │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│  AFFILIATED CLUB                                                │
│  [Club Logo]  TechClub SRM                                      │
│               Event Organizer                                    │
└─────────────────────────────────────────────────────────────────┘
```

**Organizer Badge Code:**
```swift
.overlay(alignment: .topTrailing) {
    if isOrganizer {
        HStack(spacing: 6) {
            Image(systemName: "checkmark.seal.fill")
                .foregroundStyle(Color(red: 1.0, green: 0.85, blue: 0.3)) // Gold
            Text("Organizer")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
    }
}
```

**Expanding Event Selector (QR Scanner Access):**
```swift
VStack(alignment: .leading, spacing: 0) {
    // Header - Tap to expand
    Button {
        withAnimation(.spring()) {
            isEventSelectorExpanded.toggle()
        }
    } label: {
        HStack {
            VStack(alignment: .leading) {
                Text("MY EVENTS")
                Text(selectedEvent?.title ?? "SELECT EVENT")
            }
            Spacer()
            Image(systemName: "qrcode.viewfinder")
            Image(systemName: "chevron.down.circle.fill")
                .rotationEffect(.degrees(isEventSelectorExpanded ? 180 : 0))
        }
    }
    
    // Expanded List
    if isEventSelectorExpanded {
        ForEach(organizerEvents) { event in
            Button {
                selectedEventForScanner = event
                showScanner = true
            } label: {
                HStack {
                    AsyncImage(url: event.imageName) // Thumbnail
                    VStack {
                        Text(event.title)
                        Text(event.date)
                    }
                    Image(systemName: "qrcode.viewfinder") // Green
                }
            }
        }
    }
}
.background(LinearGradient(colors: [Color(white: 0.15), .black], ...))
.clipShape(RoundedRectangle(cornerRadius: 28))
```

---

### Reusable Bento Components

#### 1. BentoStatCard
A compact stat display with icon background:

```swift
struct BentoStatCard: View {
    let value: String       // "42"
    let label: String       // "EVENTS"
    let icon: String        // "ticket.fill"
    let bgColor: Color      // .thriveOrange
    let textColor: Color    // .white
    let height: CGFloat     // 132
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Ghost icon in background
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundStyle(textColor.opacity(0.2))
                .offset(x: width - 40, y: 10)
            
            // Value + Label
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 32, weight: .black))
                Text(label)
                    .font(.system(size: 12, weight: .bold))
            }
            .padding(16)
        }
        .frame(height: height)
        .background(bgColor)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: bgColor.opacity(0.3), radius: 8)
    }
}
```

#### 2. BentoFlowCard
A card with flow-layout tags for interests/skills:

```swift
struct BentoFlowCard: View {
    let title: String       // "INTERESTS"
    let items: [String]     // ["Music", "Tech", "Sports"]
    let color: Color        // .thriveOrange
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Title Badge
            Text(title)
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(color)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(color.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            
            // Flow Layout Tags
            FlowLayout(spacing: 8) {
                ForEach(items, id: \.self) { item in
                    Text(item)
                        .font(.system(size: 15, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(uiColor: .systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 32))
        .shadow(color: Color.black.opacity(0.04), radius: 10)
    }
}
```

---

### Data Loading

The profile fetches different data based on user type:

```swift
private func fetchEventCounts() {
    Task {
        if isOrganizer {
            // Fetch organizer's events
            let events = try await eventRepo.fetchEventsByOrganizer(userId: userId)
            organizerEvents = events
            
            // Count completed vs upcoming
            let today = Date()
            for event in events {
                if eventDate < today {
                    completedEventCount += 1
                } else {
                    upcomingEventCount += 1
                }
            }
        } else {
            // Regular user: count registrations
            let registrations = try await repo.fetchUserRegistrations(userId: userId)
            completedEventCount = registrations.count
        }
    }
}
```

---

### Navigation from Profile

| User Type | Action | Destination |
|-----------|--------|-------------|
| **User** | Tap Edit button | `EditProfileView` (fullScreenCover) |
| **User** | Tap "My Tickets" | `MyRegisteredEventsView` (fullScreenCover) |
| **User** | Tap Friends stat | People Tab → Friends segment |
| **Organizer** | Tap Edit button | `EditProfileView` (fullScreenCover) |
| **Organizer** | Select event | `QRCodeScannerView` (sheet) |
| **Both** | Tap Logout | Signs out via `authViewModel.signOut()` |

---

### Color Palette

| Element | Color |
|---------|-------|
| Events/Completed stat | `.thriveOrange` (brand orange) |
| Friends/Upcoming stat | `.blue` |
| Campus badge | `.purple` |
| Interests badge | `.thriveOrange` |
| Tech Stack badge | `.blue` |
| Organizer badge | Gold (`Color(red: 1.0, green: 0.85, blue: 0.3)`) |
| Black cards | `LinearGradient([Color(white: 0.15), .black])` |
| Background | `Color(uiColor: .systemGroupedBackground)` |

---

## Summary

1. **Host logs in** → App checks `userType == "host"`
2. **Dashboard loads** → Queries `events` where `userId == currentUser.id`
3. **Events displayed** → Filtered by status (All/Reviewing/Live)
4. **Tap event** → Opens insights sheet
5. **Registrations loaded** → Queries `registrations` where `eventId == event.id`
6. **User profiles enriched** → Fetches user data from `users` collection
7. **Filters applied** → By year, department, or search text
8. **Actions available** → Export CSV, QR check-in, Edit, Delete
