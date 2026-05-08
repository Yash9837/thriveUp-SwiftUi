# ThriveUp — User Flow Diagram

How users move through the app, by user type.

## User types

```mermaid
graph LR
    classDef student fill:#FFE4D1,stroke:#FF5900,stroke-width:2px,color:#000
    classDef organizer fill:#FFD4B8,stroke:#FF5900,stroke-width:3px,color:#000
    classDef shared fill:#F5F5F5,stroke:#666,stroke-width:1px,color:#000

    A[ThriveUp User]:::shared
    A --> S[Student<br/>Browse · Register · Connect]:::student
    A --> O[Organizer<br/>Create · Manage · Check-in]:::organizer
```

---

## Onboarding flow (every new user)

```mermaid
flowchart TD
    classDef screen fill:#FFFFFF,stroke:#FF5900,stroke-width:1.5px,color:#000
    classDef decision fill:#FFE4D1,stroke:#FF5900,stroke-width:2px,color:#000
    classDef terminal fill:#000000,stroke:#FF5900,stroke-width:2px,color:#FFFFFF

    A([App Launch]):::terminal
    A --> B[Splash Screen<br/>1.5s]:::screen
    B --> C{Has seen<br/>welcome?}:::decision
    C -->|No| D[Welcome Onboarding<br/>3-page carousel]:::screen
    D --> E{Authenticated?}:::decision
    C -->|Yes| E
    E -->|No| F[Login or Sign Up]:::screen
    F --> G[Email + OTP Verification<br/>via Brevo]:::screen
    G --> H[Profile Setup<br/>Name · College · Photo]:::screen
    H --> I[Interest Selection<br/>min. 3 interests]:::screen
    I --> J[Tech Stack Selection]:::screen
    J --> K{User Type}:::decision
    E -->|Yes| K
    K -->|Student| L([Main App - Student]):::terminal
    K -->|Organizer| M([Main App - Organizer]):::terminal
```

---

## Student journey

```mermaid
flowchart TD
    classDef tab fill:#FF5900,stroke:#000,stroke-width:1px,color:#FFFFFF
    classDef screen fill:#FFFFFF,stroke:#FF5900,stroke-width:1.5px,color:#000
    classDef action fill:#FFE4D1,stroke:#FF5900,stroke-width:1px,color:#000

    H([Main App<br/>Student]):::tab
    H --> T1[Events Tab]:::tab
    H --> T2[People Tab]:::tab
    H --> T3[Chats Tab]:::tab
    H --> T4[Profile Tab]:::tab

    T1 --> E1[Event Feed<br/>Discover · Categories]:::screen
    E1 --> E2[Event Detail]:::screen
    E2 --> E3[Registration Form<br/>Name · College · Year]:::screen
    E3 --> E4[QR Ticket Generated]:::action
    E2 --> E5[Message Organizer]:::action

    T2 --> P1[Explore Users<br/>My College / Global]:::screen
    T2 --> P2[Friend Requests]:::screen
    T2 --> P3[Friends List]:::screen
    P1 --> P4[User Profile]:::screen
    P3 --> P4
    P4 --> P5[Send Connect Request]:::action
    P4 --> P6[Message Friend]:::action

    T3 --> C1[Chat List]:::screen
    C1 --> C2[Chat Detail<br/>Send · Voice · Media]:::screen

    T4 --> PR1[My Profile]:::screen
    T4 --> PR2[My Tickets<br/>Registered Events]:::screen
    T4 --> PR3[Edit Profile]:::screen
    PR2 --> PR4[Show QR at Event]:::action
```

---

## Organizer journey

```mermaid
flowchart TD
    classDef tab fill:#000000,stroke:#FF5900,stroke-width:2px,color:#FFFFFF
    classDef screen fill:#FFFFFF,stroke:#FF5900,stroke-width:1.5px,color:#000
    classDef action fill:#FFE4D1,stroke:#FF5900,stroke-width:1px,color:#000
    classDef status fill:#E8F5E8,stroke:#22C55E,stroke-width:1px,color:#000

    M([Main App<br/>Organizer]):::tab
    M --> O1[Dashboard Tab]:::tab
    M --> O2[Create Tab]:::tab
    M --> O3[Messages Tab]:::tab
    M --> O4[Profile Tab]:::tab

    O1 --> D1[Event List<br/>All / Live / Reviewing]:::screen
    D1 --> D2[Event Insights]:::screen
    D2 --> D3[Stats: Total / Confirmed / Today]:::screen
    D2 --> D4[Attendees List]:::screen
    D4 --> D5[Filter by Year / Dept]:::action
    D4 --> D6[Registration Detail]:::screen
    D2 --> D7[Scan QR Code<br/>Check-in]:::action
    D2 --> D8[Export CSV]:::action
    D2 --> D9[Edit Event]:::action

    O2 --> CE1[Create Event Form]:::screen
    CE1 --> CE2[Title · Date · Location]:::screen
    CE2 --> CE3[Upload Banner]:::action
    CE3 --> CE4[Submit for Review]:::status
    CE4 --> CE5[Approved → Live]:::status

    O3 --> OC1[Conversations with Registrants]:::screen
```

---

## Friendship lifecycle

```mermaid
stateDiagram-v2
    [*] --> NoConnection
    NoConnection --> Pending: Connect tap
    Pending --> Accepted: Recipient accepts
    Pending --> Rejected: Recipient rejects
    Pending --> NoConnection: Sender cancels
    Accepted --> NoConnection: Either party removes
    Rejected --> [*]
```

---

## Event registration lifecycle

```mermaid
stateDiagram-v2
    [*] --> Browsing
    Browsing --> EventDetail: Tap event card
    EventDetail --> Registration: Tap "Register Now"
    Registration --> Confirmed: Submit form
    Confirmed --> Attended: QR scanned at venue
    Confirmed --> [*]: User views ticket
    Attended --> [*]
```
