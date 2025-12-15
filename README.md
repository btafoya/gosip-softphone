# GoSip Softphone

[![Flutter](https://img.shields.io/badge/Flutter-3.x-blue.svg)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Linux%20%7C%20Windows-lightgrey.svg)](https://github.com/btafoya/gosip-softphone)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

A multi-platform SIP softphone client built with Flutter for the [GoSip SIP Server](https://github.com/btafoya/gosip). Provides voice calling, SMS/MMS messaging, voicemail access, and full integration with GoSip's telephony features.

## Features

- **Voice Calls** - Make and receive SIP calls with hold, transfer, and DTMF support
- **SMS/MMS Messaging** - Send and receive text messages with conversation view
- **Voicemail** - Listen to voicemails with transcription support
- **Call History** - View call detail records (CDRs) with filtering
- **Contact Management** - Manage contacts with quick dial
- **Multi-Platform** - Android, iOS, Linux, and Windows support
- **Native Integration** - CallKit (iOS) and ConnectionService (Android) for native call UI

## Screenshots

*Coming soon*

## Requirements

- Flutter 3.16.0 or higher
- Dart SDK 3.2.0 or higher
- [GoSip Server](https://github.com/btafoya/gosip) running and accessible

## Installation

### From Source

```bash
# Clone the repository
git clone https://github.com/btafoya/gosip-softphone.git
cd gosip-softphone

# Install dependencies
flutter pub get

# Run code generation
dart run build_runner build --delete-conflicting-outputs

# Run the app
flutter run
```

### Build for Release

```bash
# Android APK
flutter build apk --release

# Android App Bundle (Play Store)
flutter build appbundle --release

# iOS (requires macOS)
flutter build ios --release

# Linux Desktop
flutter build linux --release

# Windows Desktop
flutter build windows --release
```

## Configuration

Set the GoSip server connection details via environment variables:

```bash
export SIP_SERVER=your-gosip-server.com
export SIP_PORT=5060
export API_URL=https://your-gosip-server.com:8080
```

Or pass them at build time:

```bash
flutter run \
  --dart-define=SIP_SERVER=your-server.com \
  --dart-define=SIP_PORT=5060 \
  --dart-define=API_URL=https://your-server.com:8080
```

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     Flutter UI Layer                             │
│         (Material Design / Cupertino widgets)                    │
├─────────────────────────────────────────────────────────────────┤
│                    State Management (Riverpod)                   │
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

## Tech Stack

| Component | Technology |
|-----------|------------|
| Framework | Flutter 3.x (Dart) |
| SIP/VoIP | [sip_ua](https://pub.dev/packages/sip_ua) |
| WebRTC | [flutter_webrtc](https://pub.dev/packages/flutter_webrtc) |
| State Management | [Riverpod](https://pub.dev/packages/flutter_riverpod) |
| Local Storage | [Hive](https://pub.dev/packages/hive_flutter) |
| HTTP Client | [Dio](https://pub.dev/packages/dio) |
| Navigation | [go_router](https://pub.dev/packages/go_router) |
| CallKit/ConnectionService | [flutter_callkit_incoming](https://pub.dev/packages/flutter_callkit_incoming) |

## Project Structure

```
lib/
├── main.dart              # App entry point
├── app.dart               # App configuration
├── core/
│   ├── config/            # App configuration, constants
│   ├── theme/             # App theming
│   ├── router/            # Navigation (go_router)
│   └── utils/             # Utilities, extensions
├── features/
│   ├── auth/              # Login, registration
│   ├── dialer/            # Dialpad, call initiation
│   ├── calls/             # Active call UI, call controls
│   ├── call_history/      # CDR list and details
│   ├── contacts/          # Contact management
│   ├── messages/          # SMS/MMS conversations
│   ├── voicemail/         # Voicemail list, playback
│   └── settings/          # App and account settings
├── services/
│   ├── sip/               # SIP client wrapper
│   ├── api/               # GoSip REST API client
│   ├── push/              # Push notification handling
│   ├── audio/             # Audio routing, playback
│   ├── callkit/           # CallKit/ConnectionService
│   └── storage/           # Local persistence
└── shared/
    ├── widgets/           # Reusable UI components
    └── models/            # Shared data models
```

## Development

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- Android Studio or VS Code with Flutter extensions
- Xcode (for iOS development, macOS only)

### Make Commands

```bash
make help         # Show all available commands
make dev          # Run in debug mode
make test         # Run unit tests
make lint         # Run Flutter analyzer
make build-all    # Build all platforms
make clean        # Clean build artifacts
```

### Running Tests

```bash
# Unit and widget tests
flutter test

# Integration tests
flutter test integration_test

# With coverage
flutter test --coverage
```

## Related Projects

- [GoSip Server](https://github.com/btafoya/gosip) - The SIP server this client connects to

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- [sip_ua](https://pub.dev/packages/sip_ua) - SIP User Agent for Flutter
- [flutter_webrtc](https://pub.dev/packages/flutter_webrtc) - WebRTC plugin for Flutter
- [Riverpod](https://riverpod.dev/) - State management solution
