# ThriveUp — Architecture Diagrams

Engineering-grade system diagrams (orange / black / white palette matching the app). PNGs at 3000px wide for sharp display in slides and print. SVGs included for infinite-resolution embedding.

## System architecture (engineering view)

| File | What it shows |
|---|---|
| `01-architecture.png` / `.svg` | **C4 Container view** — End user → iOS client (layered) → Firebase backend → External services. Network protocols labeled (HTTPS, OAuth 2.0, Bearer JWT, WebSocket, multipart, SMTP, APNs/HTTP2). Security boundaries marked. |
| `02-ios-internals.png` / `.svg` | **iOS Clean Architecture** — Presentation (View → ViewModel → AppCoordinator) · Domain (Models · Validators) · Data (per-domain Repositories) · Platform (Firebase SDKs, URLSession, AuthenticationServices, Keychain, MapKit). Auth, Events, People, Chat, Organizer modules called out. |
| `08-auth-architecture.png` / `.svg` | **Authentication sequence** — Email + OTP flow (with Brevo) · Sign in with Apple (OAuth 2.0 + nonce) · authorized API call with Firestore Security Rules evaluation (allow/deny branches). |
| `09-realtime-architecture.png` / `.svg` | **Real-time data sync** — Two-device chat with Firestore snapshot listeners over WebSocket, presence via Realtime DB `onDisconnect`, push fallback via FCM → APNs when receiver is suspended, and read-receipt round-trip. |

## User flows & data model

| File | What it shows |
|---|---|
| `03-onboarding.png` | Splash → Welcome → Login → OTP → Profile setup → Main app |
| `04-student.png` | Student tabs and screens (Events, People, Chats, Profile) |
| `05-organizer.png` | Organizer dashboard, event creation, registrations, QR check-in |
| `06-data-model.png` | Firestore collections and their relationships (ER diagram) |
| `07-otp-flow.png` | Compact sequence diagram of the email OTP signup |

## Conventions used in the diagrams

- **Solid arrows** (`==>`) — primary request/response paths
- **Dashed arrows** (`-.->`) — async / out-of-band paths (push, security-rule enforcement, audit)
- **Orange-bordered boxes** — first-party (the iOS app, our Firebase project)
- **Yellow-bordered boxes** — managed Firebase/GCP services
- **Red-bordered boxes** — security-sensitive components (Keychain, Security Rules, Brevo API key with embedded-secret warning)
- **Cylinder shapes** — persistent data stores (Firestore, RTDB, Cloud Storage)
- **Stick-figure black box** — actor (end user)

## File formats

- **`.png`** — 3000px wide, ready for slides, App Store screenshots, README banners
- **`.svg`** — vector, infinite resolution, tiny file size, embed in web/Notion/Figma

## Use cases

- **GitHub README** — drop any of these into the project README
- **Pitch deck / investor slides** — `01-architecture` + `08-auth-architecture` cover the system story
- **Internal docs** — `02-ios-internals` for new iOS dev onboarding
- **Security review** — `08-auth-architecture` shows the auth + rule-enforcement path
- **Architecture review** — `09-realtime-architecture` shows the real-time data path

## Editing

Source `.md` files with the Mermaid code live at the project root: `USER_FLOW.md` and `ARCHITECTURE.md`. Edit those, then re-render via [mermaid.live](https://mermaid.live) or a local Mermaid CLI (`mmdc`).
