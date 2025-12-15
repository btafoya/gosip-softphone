# GoSip Client Makefile
# Build and development commands for the Flutter softphone application

.PHONY: help dev build-android build-ios build-linux build-windows build-all \
        test lint clean icons splash gen install

# Default target
help:
	@echo "GoSip Client Build Commands"
	@echo "============================"
	@echo ""
	@echo "Development:"
	@echo "  make dev              - Run app in debug mode (auto-detects device)"
	@echo "  make dev-android      - Run on Android device/emulator"
	@echo "  make dev-ios          - Run on iOS simulator"
	@echo "  make dev-linux        - Run on Linux desktop"
	@echo "  make dev-windows      - Run on Windows desktop"
	@echo ""
	@echo "Build:"
	@echo "  make build-android    - Build Android APK"
	@echo "  make build-android-release - Build release APK"
	@echo "  make build-appbundle  - Build Android App Bundle (Play Store)"
	@echo "  make build-ios        - Build iOS app (macOS only)"
	@echo "  make build-linux      - Build Linux desktop app"
	@echo "  make build-windows    - Build Windows desktop app"
	@echo "  make build-all        - Build all platforms"
	@echo ""
	@echo "Testing:"
	@echo "  make test             - Run all unit and widget tests"
	@echo "  make test-coverage    - Run tests with coverage report"
	@echo "  make integration      - Run integration tests"
	@echo ""
	@echo "Code Quality:"
	@echo "  make lint             - Run Flutter analyzer"
	@echo "  make format           - Format Dart code"
	@echo "  make fix              - Apply automatic fixes"
	@echo ""
	@echo "Code Generation:"
	@echo "  make gen              - Run build_runner for code generation"
	@echo "  make gen-watch        - Run build_runner in watch mode"
	@echo ""
	@echo "Assets:"
	@echo "  make icons            - Generate app icons"
	@echo "  make splash           - Generate splash screens"
	@echo ""
	@echo "Maintenance:"
	@echo "  make install          - Install dependencies"
	@echo "  make clean            - Clean build artifacts"
	@echo "  make clean-all        - Deep clean (including pub cache)"

# Install dependencies
install:
	flutter pub get

# Development targets
dev:
	flutter run

dev-android:
	flutter run -d android

dev-ios:
	flutter run -d ios

dev-linux:
	flutter run -d linux

dev-windows:
	flutter run -d windows

dev-verbose:
	flutter run --verbose

# Build targets
build-android:
	flutter build apk --debug

build-android-release:
	flutter build apk --release

build-appbundle:
	flutter build appbundle --release

build-ios:
	flutter build ios --release

build-linux:
	flutter build linux --release

build-windows:
	flutter build windows --release

build-all: build-android-release build-linux build-windows
	@echo "Built all desktop platforms. iOS requires macOS."

# Testing targets
test:
	flutter test

test-coverage:
	flutter test --coverage
	@echo "Coverage report generated at coverage/lcov.info"
	@if command -v genhtml > /dev/null; then \
		genhtml coverage/lcov.info -o coverage/html; \
		echo "HTML report at coverage/html/index.html"; \
	fi

integration:
	flutter test integration_test

# Code quality
lint:
	flutter analyze

format:
	dart format lib test

fix:
	dart fix --apply

# Code generation
gen:
	dart run build_runner build --delete-conflicting-outputs

gen-watch:
	dart run build_runner watch --delete-conflicting-outputs

# Asset generation
icons:
	@if grep -q "flutter_launcher_icons" pubspec.yaml; then \
		flutter pub run flutter_launcher_icons; \
	else \
		echo "Add flutter_launcher_icons to pubspec.yaml first"; \
	fi

splash:
	@if grep -q "flutter_native_splash" pubspec.yaml; then \
		flutter pub run flutter_native_splash:create; \
	else \
		echo "Add flutter_native_splash to pubspec.yaml first"; \
	fi

# Maintenance
clean:
	flutter clean

clean-all: clean
	flutter pub cache clean
	rm -rf .dart_tool
	rm -rf build
	rm -rf coverage

# Environment info
info:
	flutter doctor -v

devices:
	flutter devices

# SIP configuration helper
config-sip:
	@echo "SIP Configuration"
	@echo "================="
	@echo ""
	@echo "Set these environment variables before running:"
	@echo ""
	@echo "  export SIP_SERVER=your-gosip-server.com"
	@echo "  export SIP_PORT=5060"
	@echo "  export API_URL=https://your-gosip-server.com:8080"
	@echo ""
	@echo "Or create a .env file and load it in your shell."

# Run with specific SIP server
run-with-config:
	@if [ -z "$$SIP_SERVER" ]; then \
		echo "Error: SIP_SERVER environment variable not set"; \
		echo "Run 'make config-sip' for help"; \
		exit 1; \
	fi
	flutter run \
		--dart-define=SIP_SERVER=$$SIP_SERVER \
		--dart-define=SIP_PORT=$${SIP_PORT:-5060} \
		--dart-define=API_URL=$${API_URL:-http://localhost:8080}

# Release build with config
release-with-config:
	@if [ -z "$$SIP_SERVER" ]; then \
		echo "Error: SIP_SERVER environment variable not set"; \
		exit 1; \
	fi
	flutter build apk --release \
		--dart-define=SIP_SERVER=$$SIP_SERVER \
		--dart-define=SIP_PORT=$${SIP_PORT:-5060} \
		--dart-define=API_URL=$${API_URL:-http://localhost:8080}
