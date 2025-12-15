# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**GoSip Softphone** is a multi-platform SIP softphone application that connects to the [GoSip SIP Server](https://github.com/btafoya/gosip). It provides voice calling, SMS/MMS messaging, voicemail access, and full integration with GoSip's telephony features.

**Target Platforms:**
- Android
- iOS (iPhone/iPad)
- Linux Desktop
- Windows Desktop

**Key Features:**
- SIP registration and authentication (Digest MD5)
- Voice calls (inbound/outbound) with hold, transfer, mute
- SMS/MMS messaging with conversation view
- Voicemail playback with transcripts
- Call history (CDR) viewing
- Message Waiting Indicator (MWI) support
- Push notifications for incoming calls
- Contact management
- Call recording playback

## Tech Stack

| Component | Technology |
|-----------|------------|
| Framework | Flutter 3.x (Dart) |
| SIP/VoIP | [sip_ua](https://pub.dev/packages/sip_ua) or [Siprix VoIP SDK](https://pub.dev/packages/siprix_voip_sdk) |
| WebRTC | [flutter_webrtc](https://pub.dev/packages/flutter_webrtc) |
| State Management | Riverpod or Bloc |
| Local Storage | Hive or sqflite |
| HTTP Client | Dio |
| Push Notifications | firebase_messaging + flutter_local_notifications |
| Audio | just_audio (for voicemail playback) |
| CallKit/ConnectionService | [flutter_callkit_incoming](https://pub.dev/packages/flutter_callkit_incoming) |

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

## Server Interface Architecture

> **Full details**: See [PROJECT_PLAN.md](./PROJECT_PLAN.md) for complete interface analysis

### Current GoSip Server Interfaces

| Interface | Port | Purpose | Status |
|-----------|------|---------|--------|
| SIP Protocol | 5060 | Voice calls, MWI notifications | ✅ EXISTS |
| REST API | 8080 | Voicemail, Messages, CDRs | ✅ EXISTS |
| Gotify Push | varies | Generic push (separate app) | ⚠️ LIMITED |
| WebSocket | - | Real-time events | ❌ MISSING |
| FCM/APNs | - | Native mobile push | ❌ MISSING |

### Development Phases

**Phase 1: MVP (Current Interfaces)**
- SIP for calls + MWI (voicemail indicator)
- REST API polling for messages (30-60 second intervals)
- Optional Gotify integration for users with Gotify app

**Phase 2: Production Mobile Experience**
- Requires GoSip server enhancement:
  - `POST /api/devices/:id/push-token` - Register FCM/APNs token
  - `DELETE /api/devices/:id/push-token` - Unregister token
- Firebase Cloud Messaging (Android)
- Apple Push Notification Service (iOS)
- VoIP push for CallKit integration

**Phase 3: Enhanced Desktop (Optional)**
- WebSocket endpoint: `ws://gosip:8080/api/ws`
- Real-time events: messages, call status, MWI updates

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
│   │   │   ├── data/          # Repositories, data sources
│   │   │   ├── domain/        # Entities, use cases
│   │   │   └── presentation/  # Screens, widgets, providers
│   │   ├── dialer/            # Dialpad, call initiation
│   │   ├── calls/             # Active call UI, call controls
│   │   ├── call_history/      # CDR list and details
│   │   ├── contacts/          # Contact management
│   │   ├── messages/          # SMS/MMS conversations
│   │   ├── voicemail/         # Voicemail list, playback
│   │   └── settings/          # App and account settings
│   ├── services/
│   │   ├── sip/               # SIP client wrapper
│   │   │   ├── sip_service.dart
│   │   │   ├── call_manager.dart
│   │   │   └── registration_manager.dart
│   │   ├── api/               # GoSip REST API client
│   │   │   ├── api_client.dart
│   │   │   ├── auth_api.dart
│   │   │   ├── messages_api.dart
│   │   │   ├── voicemails_api.dart
│   │   │   └── cdrs_api.dart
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

## Build Commands

```bash
# Development
flutter pub get              # Install dependencies
flutter run                  # Run on connected device/emulator
flutter run -d linux         # Run on Linux desktop
flutter run -d windows       # Run on Windows desktop

# Build
flutter build apk            # Android APK
flutter build appbundle      # Android App Bundle (Play Store)
flutter build ios            # iOS (requires macOS)
flutter build linux          # Linux desktop
flutter build windows        # Windows desktop

# Testing
flutter test                 # Run unit/widget tests
flutter test integration_test # Run integration tests
flutter analyze              # Static analysis

# Code generation (if using build_runner)
dart run build_runner build --delete-conflicting-outputs
```

### Makefile Targets

```bash
make dev                # Run in debug mode
make build-android      # Build Android APK
make build-ios          # Build iOS (macOS only)
make build-linux        # Build Linux desktop
make build-windows      # Build Windows desktop
make build-all          # Build all platforms
make test               # Run all tests
make lint               # Run analyzer
make clean              # Clean build artifacts
make icons              # Generate app icons
make splash             # Generate splash screens
```

## Autonomous Work Mode

**Claude Code is authorized to work autonomously on this project.** When given a task:

1. **Proceed without asking for confirmation** - Execute the full task from start to finish
2. **Make reasonable decisions** - Use best judgment for implementation details
3. **Follow established patterns** - Match existing code style and Flutter conventions
4. **Complete the work** - Don't stop mid-task or leave partial implementations
5. **Report results** - Summarize what was done when complete

### When to Ask Questions
- Requirements are genuinely ambiguous with multiple valid interpretations
- Security implications require explicit user approval
- Platform-specific decisions that affect UX significantly

### When NOT to Ask Questions
- Implementation details, widget choices, state management patterns
- File organization following existing structure
- Standard Flutter/Dart conventions

## Guidelines

### Do NOT Include:
- "Generated with Claude Code" in commit messages
- "Co-Authored-By: Claude" in commits
- AI attribution in code comments

### DO Include:
- Professional commit messages describing WHAT changed
- Dart documentation comments for public APIs

## SIP Integration

### GoSip SIP Server Connection
```dart
// SIP server: gosip-server:5060 (UDP/TCP)
// Authentication: Digest MD5
// Registration refresh: 300 seconds (5 minutes)
```

### SIP Features to Implement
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

### Audio Codecs (Priority Order)
1. Opus (preferred for quality)
2. G.711 μ-law (PCMU)
3. G.711 A-law (PCMA)
4. G.722 (wideband)

### Call Flow Scenarios (Gherkin)

**Outbound Call - Success**
```gherkin
Feature: Outbound Voice Call

Scenario: Successful outbound call
  Given user is registered with SIP server
  And network connectivity is available
  When user dials "+15551234567"
  Then INVITE is sent within 100ms
  And "Calling..." is displayed immediately
  And when 180 Ringing received, "Ringing..." is displayed
  And when 200 OK received, audio path is established within 500ms
  And call timer starts

Scenario: Outbound call - remote busy
  Given user is registered with SIP server
  When user dials "+15551234567"
  And remote returns 486 Busy Here
  Then "Line Busy" is displayed
  And call state returns to idle within 1s
```

**Inbound Call - Success**
```gherkin
Scenario: Answer incoming call
  Given user is registered with SIP server
  When INVITE received from "+15559876543"
  Then incoming call UI is displayed within 200ms
  And ringtone plays (or vibrate if muted)
  When user taps "Answer"
  Then 200 OK is sent within 100ms
  And audio path is established within 500ms

Scenario: Decline incoming call
  Given incoming call is ringing
  When user taps "Decline"
  Then 603 Decline is sent
  And call UI is dismissed
```

**Call Hold/Resume**
```gherkin
Scenario: Place call on hold
  Given active call is in progress
  When user taps "Hold"
  Then re-INVITE with sendonly SDP is sent
  And hold indicator is displayed
  And local audio is muted

Scenario: Resume held call
  Given call is on hold
  When user taps "Resume"
  Then re-INVITE with sendrecv SDP is sent
  And audio path is re-established
  And hold indicator is removed
```

**Call Transfer**
```gherkin
Scenario: Blind transfer
  Given active call with Party A
  When user initiates transfer to "+15553334444"
  Then REFER is sent to Party A
  And "Transferring..." is displayed
  When 202 Accepted received
  Then local call is terminated
  And "Transfer complete" is displayed

Scenario: Network handoff during call
  Given active call is in progress on WiFi
  When device switches to cellular network
  Then SIP re-registration completes within 2s
  And call audio resumes without user action
  And call timer continues uninterrupted
```

**MWI (Message Waiting Indicator)**
```gherkin
Scenario: Receive voicemail notification
  Given user is registered with SIP server
  And MWI SUBSCRIBE is active
  When new voicemail is left
  Then NOTIFY is received with message-waiting: yes
  And voicemail badge count is updated
  And notification is displayed (if app backgrounded)

Scenario: MWI subscription failure fallback
  Given MWI SUBSCRIBE returns 489 Bad Event
  Then fall back to REST API polling
  And poll /api/mwi/:device_id every 60 seconds
```

## GoSip REST API Integration

The softphone uses GoSip's REST API for non-realtime features:

### Authentication
```
POST /api/auth/login     - Get session for API access
POST /api/auth/logout    - End session
GET  /api/auth/me        - Current user info
```

### Messages (SMS/MMS)
```
GET  /api/messages       - List conversations
POST /api/messages       - Send SMS/MMS
GET  /api/messages/:id   - Get message details
PUT  /api/messages/:id/read - Mark as read
```

### Voicemail
```
GET  /api/voicemails     - List voicemails
GET  /api/voicemails/:id - Get voicemail details
PUT  /api/voicemails/:id/read - Mark as read
DELETE /api/voicemails/:id - Delete voicemail
GET  /api/voicemails/:id/audio - Download audio file
```

### Call History
```
GET  /api/cdrs           - List call records
GET  /api/cdrs/:id       - Get CDR details
GET  /api/cdrs/:id/recording - Get recording audio
```

### MWI Status
```
GET  /api/mwi/:device_id - Get voicemail count
```

### API Conventions
- Pagination: `?page=1&per_page=20`
- Date format: ISO 8601
- Phone format: E.164 (`+15551234567`)

### Polling Configuration
- **Messages polling interval**: 45 seconds ± 5 seconds random jitter
- **MWI fallback polling**: 60 seconds (only when SIP SUBSCRIBE fails)
- **Backoff on failure**: Exponential backoff starting at 5s, max 5 minutes

### Circuit Breaker Specifications
```dart
// REST API Circuit Breaker Configuration
const circuitBreakerConfig = CircuitBreakerConfig(
  failureThreshold: 5,        // Open after 5 consecutive failures
  successThreshold: 2,        // Close after 2 successes in half-open
  timeout: Duration(seconds: 30),  // Time before half-open
);

// States:
// CLOSED: Normal operation, requests pass through
// OPEN: All requests fail fast, return cached data if available
// HALF_OPEN: Allow limited requests to test recovery
```

### Failure Mode Specifications

| Component | Failure Mode | Detection | Recovery Strategy |
|-----------|--------------|-----------|-------------------|
| SIP REGISTER | No response | 32s timeout | Retry with exponential backoff (5s, 10s, 20s, 40s, max 5min) |
| SIP REGISTER | 401 Unauthorized | Response code | Prompt re-authentication, clear cached credentials |
| SIP REGISTER | 403 Forbidden | Response code | Display "Account suspended" error, no retry |
| SIP INVITE | Network timeout | 32s timeout | Show "Call failed" with retry option |
| SIP INVITE | 486 Busy | Response code | Show "Line busy" status |
| SIP INVITE | 603 Decline | Response code | Show "Call declined" status |
| REST API | Connection refused | Socket error | Open circuit breaker, use cached data |
| REST API | 401 Unauthorized | Response code | Trigger SIP re-registration |
| REST API | 5xx Server Error | Response code | Retry with backoff, open circuit on repeated failure |
| MWI Subscribe | No NOTIFY | 5min timeout | Fall back to REST polling |
| Network | WiFi→Cellular | Connectivity change | Re-register SIP within 2s, resume active call if possible |
| Network | Offline | No connectivity | Show offline indicator, queue outbound messages |

### Session Synchronization

SIP and REST API share authentication but have separate session lifecycles:

```dart
// Session Manager coordinates authentication state
class SessionManager {
  // SIP registration state
  SipRegistrationState sipState;

  // REST API session token
  String? apiToken;
  DateTime? apiTokenExpiry;

  // Synchronization rules:
  // 1. REST login MUST succeed before SIP REGISTER
  // 2. SIP 401 triggers REST re-authentication
  // 3. REST 401 triggers full re-login flow
  // 4. Logout: REST logout → SIP unregister → clear local storage
}
```

**Authentication Flow**:
1. User enters credentials → Store encrypted locally
2. REST `/api/auth/login` → Obtain API token
3. SIP REGISTER with same credentials → Establish SIP session
4. On SIP 401: Re-authenticate REST first, then retry SIP
5. On REST 401: Clear tokens, prompt user re-login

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

## Service Interface Contracts

All services implement interfaces for testability and dependency injection:

```dart
/// SIP service interface for call operations
abstract class ISipService {
  Stream<SipRegistrationState> get registrationState;
  Stream<CallEvent> get callEvents;

  Future<void> register(SipCredentials credentials);
  Future<void> unregister();
  Future<Call> makeCall(String destination);
  Future<void> answerCall(Call call);
  Future<void> endCall(Call call);
  Future<void> holdCall(Call call);
  Future<void> resumeCall(Call call);
  Future<void> transferCall(Call call, String destination);
  Future<void> sendDtmf(Call call, String digit);
}

/// REST API client interface
abstract class IApiClient {
  Future<AuthResult> login(String username, String password);
  Future<void> logout();
  Future<User> getCurrentUser();

  // Messages
  Future<List<Conversation>> getConversations({int page, int perPage});
  Future<Message> sendMessage(String to, String body, {List<String>? mediaUrls});
  Future<void> markMessageRead(String messageId);

  // Voicemail
  Future<List<Voicemail>> getVoicemails({int page, int perPage});
  Future<Voicemail> getVoicemail(String id);
  Future<Stream<List<int>>> getVoicemailAudio(String id);
  Future<void> deleteVoicemail(String id);

  // CDRs
  Future<List<CallRecord>> getCallHistory({int page, int perPage});
  Future<Stream<List<int>>?> getRecording(String cdrId);

  // MWI
  Future<MwiStatus> getMwiStatus(String deviceId);
}

/// Credential storage interface
abstract class ICredentialStore {
  Future<void> saveCredentials(SipCredentials credentials);
  Future<SipCredentials?> getCredentials();
  Future<void> clearCredentials();
  Future<void> saveApiToken(String token, DateTime expiry);
  Future<String?> getApiToken();
  Future<void> clearAll();
}
```

## State Management Pattern

Using Riverpod for state management:

```dart
// Example: Call state provider
@riverpod
class CallState extends _$CallState {
  @override
  Call? build() => null;

  void startCall(String number) { ... }
  void answerCall(Call call) { ... }
  void endCall() { ... }
  void toggleHold() { ... }
  void toggleMute() { ... }
}
```

## Testing Strategy

### Unit Tests
- SIP message parsing
- Call state management
- API client methods
- Business logic

### Widget Tests
- Dialpad input
- Call controls
- Message list
- Voicemail player

### Integration Tests
- Login flow
- Make/receive call flow
- Send message flow
- Voicemail playback

## Configuration

### Environment Variables
```dart
// lib/core/config/env.dart
abstract class Env {
  static const sipServer = String.fromEnvironment('SIP_SERVER', defaultValue: 'localhost');
  static const sipPort = int.fromEnvironment('SIP_PORT', defaultValue: 5060);
  static const apiBaseUrl = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:8080');
}
```

### User Settings (stored locally)
- SIP credentials (username, password - encrypted)
- Server address
- Audio preferences (speaker, earpiece)
- Notification preferences
- Theme (light/dark/system)

## Key Dependencies (pubspec.yaml)

```yaml
dependencies:
  flutter:
    sdk: flutter

  # SIP/VoIP
  sip_ua: ^0.5.0                    # SIP User Agent
  flutter_webrtc: ^0.10.0           # WebRTC for media

  # State Management
  flutter_riverpod: ^2.4.0
  riverpod_annotation: ^2.3.0

  # Networking
  dio: ^5.4.0

  # Local Storage
  hive_flutter: ^1.1.0
  flutter_secure_storage: ^9.0.0

  # Audio
  just_audio: ^0.9.36

  # Push & CallKit
  flutter_callkit_incoming: ^2.0.0
  firebase_messaging: ^14.7.0
  flutter_local_notifications: ^16.3.0

  # UI
  go_router: ^13.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  riverpod_generator: ^2.3.0
  build_runner: ^2.4.0
  flutter_lints: ^3.0.0
  mockito: ^5.4.0
```

## MCP Tools to Use

- Context7 MCP for Flutter/Dart documentation
- Serena MCP for project memory

## Performance Targets

Based on GoSip server SLAs:
- SIP registration: < 500ms
- Call setup: < 2 seconds
- UI frame rate: 60 FPS
- App startup: < 3 seconds

### Performance Measurement
```dart
// Measure registration time
final stopwatch = Stopwatch()..start();
await sipService.register(credentials);
analytics.trackTiming('sip_registration', stopwatch.elapsedMilliseconds);

// Measure call setup time (INVITE → 200 OK)
analytics.trackTiming('call_setup', callSetupDuration.inMilliseconds);
```

## Observability Requirements

### Logging Levels
| Level | Usage | Examples |
|-------|-------|----------|
| ERROR | Failures requiring attention | SIP registration failed, API unreachable |
| WARN | Recoverable issues | Circuit breaker opened, retry triggered |
| INFO | Significant events | Call started, message sent, user logged in |
| DEBUG | Development details | SIP message content, API responses |

### Structured Log Format
```dart
// All logs include:
{
  "timestamp": "2025-01-15T10:30:00Z",
  "level": "INFO",
  "message": "Call started",
  "context": {
    "call_id": "abc123",
    "destination": "+1555****567",  // PII masked
    "codec": "opus",
    "platform": "android"
  }
}
```

### Health Check Indicators
| Indicator | Healthy | Degraded | Unhealthy |
|-----------|---------|----------|-----------|
| SIP Registration | Registered | Registering | Unregistered > 30s |
| REST API | < 500ms response | 500ms-2s response | > 2s or unreachable |
| Network | Connected | Switching | Offline > 5s |
| Circuit Breaker | Closed | Half-Open | Open |

### Metrics to Track
- `sip_registration_time_ms` - Registration duration
- `call_setup_time_ms` - INVITE to audio established
- `api_request_time_ms` - REST API latency by endpoint
- `circuit_breaker_state` - Current state per service
- `message_poll_count` - Number of polling cycles
- `call_quality_mos` - Mean Opinion Score (if available)

### Desktop Sleep/Wake Handling
```dart
// Linux/Windows: Handle system sleep events
SystemChannels.lifecycle.setMessageHandler((message) async {
  if (message == 'AppLifecycleState.resumed') {
    // System woke from sleep
    await sipService.reregister();
    await apiClient.refreshSession();
  }
  return null;
});
```

## Security Considerations

- Store SIP credentials in platform secure storage (Keychain/Keystore)
- Use TLS for SIP signaling when available
- Use SRTP for encrypted media
- Validate server certificates
- Session tokens stored securely
- Biometric authentication option for app unlock

## Sources

Research references for this architecture:
- [Siprix VoIP SDK](https://pub.dev/packages/siprix_voip_sdk) - Multi-platform Flutter SIP SDK
- [sip_ua Package](https://pub.dev/packages/sip_ua) - Open source SIP UA for Flutter
- [Flutter WebRTC](https://pub.dev/packages/flutter_webrtc) - WebRTC implementation
- [Linphone](https://www.linphone.org/en/linphone-softphone/) - Reference open-source softphone
- [JazzTeam VoIP Client](https://jazzteam.org/portfolio/development-of-a-cross-platform-voip-client/) - Flutter VoIP case study
