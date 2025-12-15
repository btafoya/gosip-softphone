# GoSip Softphone Project Plan

## Interface Analysis: GoSip Softphone ↔ GoSip Server

---

## What GoSip-Client Needs to Interface With

### 1. SIP Protocol (Port 5060) - EXISTS

| Feature | Method | Purpose |
|---------|--------|---------|
| Registration | REGISTER | Device authentication |
| Calls | INVITE/BYE/ACK | Voice calling |
| MWI | SUBSCRIBE/NOTIFY | Real-time voicemail indicator |
| DTMF | INFO/RFC 2833 | Tone sending |
| Transfer | REFER | Call transfer |

### 2. REST API (Port 8080) - EXISTS

| Endpoint | Purpose |
|----------|---------|
| `/api/voicemails/*` | List, download audio, transcripts, mark read, delete |
| `/api/messages/*` | SMS/MMS - list, send, conversations, mark read |
| `/api/cdrs/*` | Call history |
| `/api/mwi/status` | MWI state via HTTP (polling fallback) |
| `/api/calls/*` | Active call control |

---

## Does GoSip Need a New Interface for the Softphone?

**Short Answer: Yes, for optimal mobile experience. No, for MVP.**

### Current State

```
GoSip Server
├── SIP (5060) ─────→ Voice calls, MWI notifications ✅
├── REST API (8080) ─→ Voicemail, Messages, CDRs ✅
├── Gotify Push ─────→ Generic push (requires separate app) ⚠️
└── WebSocket ───────→ DOES NOT EXIST ❌
└── FCM/APNs ────────→ DOES NOT EXIST ❌
```

### Gap Analysis

| Feature | Current Solution | Limitation |
|---------|-----------------|------------|
| Voicemail notifications | SIP MWI | Works when registered |
| New SMS alerts | Polling REST API | Not real-time, battery drain |
| Incoming call (app backgrounded) | None | Missed calls on mobile |
| New voicemail (app closed) | Gotify (separate app) | Poor UX |

---

## Recommendation: Two-Phase Approach

### Phase 1: Build Client with Current Interfaces (MVP)

The softphone CAN work today using:
- **SIP** for calls + MWI (voicemail indicator)
- **REST API polling** for messages (every 30-60 seconds)
- **Gotify integration** for users who install Gotify app

### Phase 2: Add Native Mobile Push to GoSip Server

For production-quality mobile experience, GoSip should add:

```
internal/notifications/
├── notifier.go        # Existing - email, gotify
├── fcm.go             # NEW - Firebase Cloud Messaging (Android)
├── apns.go            # NEW - Apple Push Notification Service (iOS)
└── push_registry.go   # NEW - Device token registration
```

**New API endpoints needed in GoSip:**

```
POST /api/devices/:id/push-token   # Register FCM/APNs token
DELETE /api/devices/:id/push-token # Unregister token
```

**Events that would trigger push:**
- Incoming call (VoIP push for iOS CallKit)
- New SMS received
- New voicemail (backup to SIP MWI)
- Missed call summary

---

## Optional: WebSocket for Desktop (Phase 3)

For enhanced desktop experience (Linux/Windows):

```
ws://gosip:8080/api/ws
```

Events:
- New message received
- Call status changes
- Registration status
- MWI updates

---

## Summary Decision Matrix

| Interface | Required for MVP? | Required for Production? |
|-----------|------------------|-------------------------|
| SIP (5060) | Yes | Yes |
| REST API (8080) | Yes | Yes |
| Firebase/APNs Push | No | Yes (mobile) |
| WebSocket | No | Nice-to-have (desktop) |

---

## Tech Stack

| Component | Technology |
|-----------|------------|
| Framework | Flutter 3.x (Dart) |
| SIP/VoIP | sip_ua or Siprix VoIP SDK |
| WebRTC | flutter_webrtc |
| State Management | Riverpod or Bloc |
| Local Storage | Hive or sqflite |
| HTTP Client | Dio |
| Push Notifications | firebase_messaging + flutter_local_notifications |
| Audio | just_audio (for voicemail playback) |
| CallKit/ConnectionService | flutter_callkit_incoming |

---

## Target Platforms

- Android (SDK 21+)
- iOS (12.0+)
- Linux Desktop
- Windows Desktop

---

## Key Features

- SIP registration and authentication (Digest MD5)
- Voice calls (inbound/outbound) with hold, transfer, mute
- SMS/MMS messaging with conversation view
- Voicemail playback with transcripts
- Call history (CDR) viewing
- Message Waiting Indicator (MWI) support
- Push notifications for incoming calls
- Contact management
- Call recording playback

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     Flutter UI Layer                             │
│         (Material Design / Cupertino widgets)                    │
├─────────────────────────────────────────────────────────────────┤
│                    State Management (Riverpod/Bloc)              │
├──────────┬──────────┬──────────┬──────────┬────────────────────┤
│   SIP    │  REST    │  Push    │  Audio   │   Local            │
│  Client  │  API     │  Notif   │  Engine  │   Storage          │
│(sip_ua)  │  Client  │          │          │   (Hive)           │
├──────────┴──────────┴──────────┴──────────┴────────────────────┤
│              Platform Channels (Android/iOS/Desktop)             │
└─────────────────────────────────────────────────────────────────┘
           │                              │
   ┌───────▼───────┐            ┌─────────▼─────────┐
   │  GoSip SIP    │            │   GoSip REST      │
   │  Server:5060  │            │   API:8080        │
   └───────────────┘            └───────────────────┘
```

---

## Project Structure

```
gosip-client/
├── android/                    # Android platform code
├── ios/                        # iOS platform code
├── linux/                      # Linux desktop platform
├── windows/                    # Windows desktop platform
├── lib/
│   ├── main.dart              # App entry point
│   ├── app.dart               # App configuration
│   ├── core/
│   │   ├── config/            # App configuration, constants
│   │   ├── theme/             # App theming
│   │   ├── router/            # Navigation (go_router)
│   │   └── utils/             # Utilities, extensions
│   ├── features/
│   │   ├── auth/              # Login, registration
│   │   ├── dialer/            # Dialpad, call initiation
│   │   ├── calls/             # Active call UI, call controls
│   │   ├── call_history/      # CDR list and details
│   │   ├── contacts/          # Contact management
│   │   ├── messages/          # SMS/MMS conversations
│   │   ├── voicemail/         # Voicemail list, playback
│   │   └── settings/          # App and account settings
│   ├── services/
│   │   ├── sip/               # SIP client wrapper
│   │   ├── api/               # GoSip REST API client
│   │   ├── push/              # Push notification handling
│   │   ├── audio/             # Audio routing, playback
│   │   └── storage/           # Local persistence
│   └── shared/
│       ├── widgets/           # Reusable UI components
│       └── models/            # Shared data models
├── test/                       # Unit and widget tests
├── integration_test/           # Integration tests
├── pubspec.yaml               # Dependencies
├── analysis_options.yaml      # Lint rules
└── Makefile                   # Build commands
```

---

## SIP Features to Implement

| Feature | SIP Method | Status |
|---------|-----------|--------|
| Registration | REGISTER | Required |
| Outbound call | INVITE | Required |
| Inbound call | 180/200 responses | Required |
| End call | BYE | Required |
| Hold/Resume | re-INVITE with SDP | Required |
| Blind Transfer | REFER | Required |
| Attended Transfer | REFER with Replaces | Required |
| DTMF | INFO or RFC 2833 | Required |
| MWI | SUBSCRIBE/NOTIFY | Required |

---

## Audio Codecs (Priority Order)

1. Opus (preferred for quality)
2. G.711 μ-law (PCMU)
3. G.711 A-law (PCMA)
4. G.722 (wideband)

---

## Platform-Specific Implementation

### Android
- Minimum SDK: 21 (Android 5.0)
- Target SDK: 34 (Android 14)
- Permissions: RECORD_AUDIO, INTERNET, VIBRATE, RECEIVE_BOOT_COMPLETED
- Background service for incoming calls
- ConnectionService for native call UI integration

### iOS
- Minimum: iOS 12.0
- CallKit integration for native call UI
- PushKit for VoIP push notifications
- Background modes: voip, audio, fetch
- Request microphone permission

### Linux Desktop
- PulseAudio/PipeWire for audio
- System tray integration
- Desktop notifications via libnotify
- Minimize to tray option

### Windows Desktop
- Windows Audio Session API (WASAPI)
- System tray with context menu
- Windows notifications (Toast)
- Auto-start option

---

## Performance Targets

Based on GoSip server SLAs:
- SIP registration: < 500ms
- Call setup: < 2 seconds
- UI frame rate: 60 FPS
- App startup: < 3 seconds

---

## Security Considerations

- Store SIP credentials in platform secure storage (Keychain/Keystore)
- Use TLS for SIP signaling when available
- Use SRTP for encrypted media
- Validate server certificates
- Session tokens stored securely
- Biometric authentication option for app unlock

---

## Next Steps

1. Initialize Flutter project with multi-platform support
2. Implement SIP service layer using sip_ua
3. Build REST API client for voicemail/messages
4. Create core UI screens (dialer, calls, messages, voicemail)
5. Add platform-specific integrations (CallKit, ConnectionService)
6. Implement push notification handling
7. Testing and polish
