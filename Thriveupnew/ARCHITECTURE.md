# ThriveUp — Architecture Diagram

System architecture for the iOS app and its backend services.

## High-level architecture

```mermaid
flowchart TB
    classDef client fill:#FFE4D1,stroke:#FF5900,stroke-width:2px,color:#000
    classDef firebase fill:#FFF4E6,stroke:#FFA000,stroke-width:2px,color:#000
    classDef external fill:#E8E8E8,stroke:#666,stroke-width:1.5px,color:#000
    classDef apple fill:#F0F0F0,stroke:#000,stroke-width:2px,color:#000

    subgraph CLIENT[" "]
        direction TB
        C["📱 ThriveUp iOS App<br/>SwiftUI · iOS 16+"]:::client
    end

    subgraph FIREBASE["🔥 Firebase Backend"]
        direction TB
        F1[Firebase Auth<br/>Email · Apple]:::firebase
        F2[Cloud Firestore<br/>Documents · Real-time sync]:::firebase
        F3[Realtime Database<br/>Presence · Status]:::firebase
        F4[Cloud Storage<br/>Images · Stories]:::firebase
        F5[Cloud Functions<br/>future: OTP send]:::firebase
        F6[Cloud Messaging<br/>Push notifications]:::firebase
    end

    subgraph EXTERNAL["🌐 External Services"]
        direction TB
        E1[Brevo API<br/>OTP Email]:::external
        E2[Apple ID<br/>Sign in with Apple]:::apple
        E3[Apple MapKit<br/>Event venues]:::apple
        E4[Apple PhotosPicker<br/>Profile / Event images]:::apple
    end

    C <==>|HTTPS| F1
    C <==>|HTTPS<br/>Real-time listeners| F2
    C <==>|WebSocket| F3
    C <==>|Upload / Download| F4
    C -.->|future| F5
    F6 -.->|APNs| C

    C -->|REST| E1
    C <-->|OAuth| E2
    C -->|Embedded| E3
    C -->|System| E4
```

---

## iOS app — internal architecture (MVVM + Repository)

```mermaid
flowchart TB
    classDef view fill:#FFE4D1,stroke:#FF5900,stroke-width:2px,color:#000
    classDef vm fill:#FFD4B8,stroke:#FF5900,stroke-width:2px,color:#000
    classDef domain fill:#FFF4E6,stroke:#FF5900,stroke-width:1.5px,color:#000
    classDef data fill:#E8E8E8,stroke:#666,stroke-width:1.5px,color:#000
    classDef external fill:#F0F0F0,stroke:#999,stroke-width:1px,color:#000

    subgraph PRESENTATION["Presentation Layer"]
        direction TB
        P1[Views<br/>SwiftUI screens]:::view
        P2[ViewModels<br/>@StateObject · ObservableObject]:::vm
        P3[Components<br/>Reusable cards · pills · chips]:::view
        P4[AppCoordinator<br/>AppState · Navigation]:::view
    end

    subgraph DOMAIN["Domain Layer"]
        direction LR
        D1[UserModel]:::domain
        D2[EventModel]:::domain
        D3[RegistrationModel]:::domain
        D4[ChatMessage]:::domain
        D5[Friendship]:::domain
        D6[Story]:::domain
    end

    subgraph DATA["Data Layer (Repositories)"]
        direction LR
        R1[UserRepository]:::data
        R2[EventRepository]:::data
        R3[RegistrationRepository]:::data
        R4[ChatRepository]:::data
        R5[FriendsRepository]:::data
        R6[StoryRepository]:::data
        R7[EmailService<br/>Brevo · Resend]:::data
    end

    subgraph SDK["SDKs"]
        direction LR
        S1[Firebase SDK]:::external
        S2[URLSession]:::external
        S3[AuthenticationServices<br/>Apple Sign In]:::external
        S4[MapKit]:::external
    end

    P1 <-->|@EnvironmentObject| P2
    P1 -->|uses| P3
    P4 -->|presents| P1
    P2 -->|maps to / from| D1
    P2 -->|maps to / from| D2
    P2 -->|maps to / from| D3
    P2 -->|maps to / from| D4
    P2 -->|maps to / from| D5
    P2 -->|maps to / from| D6
    P2 -->|calls| R1
    P2 -->|calls| R2
    P2 -->|calls| R3
    P2 -->|calls| R4
    P2 -->|calls| R5
    P2 -->|calls| R6
    P2 -->|calls| R7
    R1 --> S1
    R2 --> S1
    R3 --> S1
    R4 --> S1
    R5 --> S1
    R6 --> S1
    R7 --> S2
    P1 --> S3
    P1 --> S4
```

---

## Firestore data model

```mermaid
erDiagram
    users ||--o{ events : "creates (organizer)"
    users ||--o{ registrations : "registers for"
    users ||--o{ friendships : "has"
    users ||--o{ friendRequests : "sends/receives"
    users ||--o{ stories : "posts"
    users ||--o{ chats : "participates in"
    chats ||--o{ messages : "contains"
    events ||--o{ registrations : "receives"
    events ||--o{ stories : "tagged with"

    users {
        string id PK
        string name
        string email
        string profileImageURL
        string college
        string collegeId
        array interests
        array techStack
        bool isOrganizer
        date createdAt
    }

    events {
        string eventId PK
        string title
        string description
        string category
        string date
        string time
        string location
        double latitude
        double longitude
        string imageName
        string organizerUid FK
        string organizerName
        int attendanceCount
        array tags
        string status
        date createdAt
    }

    registrations {
        string id PK
        string eventId FK
        string uid FK
        string name
        string collegeEmailID
        string contactNumber
        string registrationNo
        string department
        string yearOfStudy
        string status
        string ticketNumber
        string qrCode
        date timestamp
    }

    friendships {
        string id PK
        string userId FK
        string friendId FK
        string friendName
        string friendImageUrl
        date createdAt
    }

    friendRequests {
        string id PK
        string fromUserId FK
        string toUserId FK
        string status
        date createdAt
    }

    chats {
        string id PK
        array participants
        date lastMessageAt
    }

    messages {
        string id PK
        string chatId FK
        string senderId FK
        string text
        string mediaUrl
        date timestamp
    }

    stories {
        string id PK
        string userId FK
        string mediaUrl
        string eventId FK
        date createdAt
    }
```

---

## OTP / signup data flow

```mermaid
sequenceDiagram
    participant User
    participant App as iOS App
    participant Auth as Firebase Auth
    participant FS as Firestore
    participant Brevo as Brevo API
    participant Inbox as User Email

    User->>App: Tap "Verify Email"
    App->>App: Generate 6-digit OTP
    App->>Brevo: POST /smtp/email<br/>(OTP, recipient)
    Brevo->>Inbox: Deliver email
    Brevo-->>App: 200 OK
    App-->>User: Show OTP entry sheet
    User->>App: Enter OTP
    App->>App: Compare with generated OTP
    alt Match
        App->>Auth: createUser(email, password)
        Auth-->>App: User record
        App->>FS: users/{uid}.set(profile)
        FS-->>App: Confirmed
        App-->>User: Onboarding complete
    else Mismatch
        App-->>User: "Invalid code"
    end
```

---

## Real-time chat data flow

```mermaid
sequenceDiagram
    participant Sender
    participant SApp as Sender's App
    participant FS as Firestore
    participant RApp as Recipient's App
    participant Recipient

    Sender->>SApp: Type and send message
    SApp->>FS: chats/{chatId}/messages.add(msg)
    FS-->>SApp: Message ID
    SApp-->>Sender: Show as sent
    Note over FS: Real-time listener<br/>fires on recipient
    FS-->>RApp: Snapshot update
    RApp-->>Recipient: New message bubble
    RApp->>FS: Mark as read (when viewed)
    FS-->>SApp: Snapshot update<br/>(read receipt)
    SApp-->>Sender: ✓✓ delivered
```

---

## Project structure on disk

```mermaid
flowchart LR
    classDef folder fill:#FFE4D1,stroke:#FF5900,color:#000
    classDef file fill:#FFFFFF,stroke:#666,color:#000

    Root[Thriveupnew/]:::folder
    Root --> App[App/]:::folder
    Root --> Pres[Presentation/]:::folder
    Root --> Domain[Domain/]:::folder
    Root --> Data[Data/]:::folder
    Root --> Core[Core/]:::folder
    Root --> Services[Services/]:::folder
    Root --> Assets[Assets.xcassets/]:::folder

    App --> A1[ThriveUpApp.swift]:::file
    App --> A2[AppCoordinator.swift]:::file
    App --> A3[AppState.swift]:::file

    Pres --> P1[Views/]:::folder
    Pres --> P2[ViewModels/]:::folder
    Pres --> P3[Components/]:::folder
    Pres --> P4[Design/<br/>ChatTheme · Tokens]:::folder

    P1 --> V1[Auth/]:::folder
    P1 --> V2[Events/]:::folder
    P1 --> V3[Friends/]:::folder
    P1 --> V4[Organizer/]:::folder
    P1 --> V5[ChatV2/]:::folder
    P1 --> V6[Profile/]:::folder
    P1 --> V7[Onboarding/]:::folder

    Domain --> DM1[Models/<br/>UserModel · EventModel · etc.]:::folder

    Data --> DR1[Repositories/]:::folder

    Core --> CR1[Extensions/]:::folder
    Core --> CR2[Constants/<br/>AppConstants]:::folder

    Services --> SV1[EmailService.swift]:::file
```

---

## Tech stack at a glance

| Layer | Technology |
|---|---|
| **UI** | SwiftUI (iOS 16+) |
| **Architecture** | MVVM + Repository pattern |
| **Navigation** | NavigationStack · Sheets · FullScreenCover |
| **State** | `@StateObject`, `@EnvironmentObject`, `@FocusState`, `@AppStorage` |
| **Auth** | Firebase Auth (Email/Password, Sign in with Apple) |
| **Database** | Cloud Firestore + Firebase Realtime DB (presence) |
| **Storage** | Firebase Cloud Storage (images, story media) |
| **Email** | Brevo (transactional OTP) |
| **Maps** | Apple MapKit |
| **Media** | PhotosPicker (iOS 16+ system component) |
| **Push** | Firebase Cloud Messaging (planned) |
| **Layout** | Custom `FlowLayout`, capsule pills, sketchy SwiftUI illustrations |

---

## How to view these diagrams

These are [Mermaid](https://mermaid.js.org) diagrams. They render automatically in:

- GitHub (just push the file)
- VS Code (with the Mermaid Preview extension)
- Notion (paste into a code block, set language to `mermaid`)
- Obsidian
- GitLab, Bitbucket

To export as PNG/SVG: paste into [mermaid.live](https://mermaid.live) and use Actions → Download.
