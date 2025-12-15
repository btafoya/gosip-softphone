import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Connectivity service provider
final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityService();
});

/// Current connectivity state provider
final connectivityStateProvider = StreamProvider<ConnectivityState>((ref) {
  final service = ref.watch(connectivityServiceProvider);
  return service.connectivityStream;
});

/// Connectivity status
enum ConnectivityStatus {
  connected,
  disconnected,
  unknown,
}

/// Connection type
enum ConnectionType {
  wifi,
  mobile,
  ethernet,
  none,
  unknown,
}

/// Connectivity state
class ConnectivityState {
  const ConnectivityState({
    required this.status,
    required this.connectionType,
    this.isMetered = false,
  });

  final ConnectivityStatus status;
  final ConnectionType connectionType;
  final bool isMetered;

  bool get isConnected => status == ConnectivityStatus.connected;
  bool get isWifi => connectionType == ConnectionType.wifi;
  bool get isMobile => connectionType == ConnectionType.mobile;
  bool get isEthernet => connectionType == ConnectionType.ethernet;

  static const disconnected = ConnectivityState(
    status: ConnectivityStatus.disconnected,
    connectionType: ConnectionType.none,
  );

  static const unknown = ConnectivityState(
    status: ConnectivityStatus.unknown,
    connectionType: ConnectionType.unknown,
  );

  @override
  String toString() {
    return 'ConnectivityState(status: $status, type: $connectionType, metered: $isMetered)';
  }
}

/// Service for monitoring network connectivity
class ConnectivityService {
  ConnectivityService();

  final _connectivityController = StreamController<ConnectivityState>.broadcast();
  Stream<ConnectivityState> get connectivityStream => _connectivityController.stream;

  ConnectivityState _currentState = ConnectivityState.unknown;
  ConnectivityState get currentState => _currentState;

  Timer? _pollingTimer;
  bool _isMonitoring = false;

  /// Initialize connectivity monitoring
  Future<void> initialize() async {
    if (kIsWeb) {
      debugPrint('Connectivity monitoring limited on web');
      return;
    }

    // Initial check
    await checkConnectivity();

    // Start monitoring
    _startMonitoring();
  }

  /// Start monitoring connectivity changes
  void _startMonitoring() {
    if (_isMonitoring) return;
    _isMonitoring = true;

    // Use connectivity_plus package for real implementation
    // For now, use polling as fallback
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => checkConnectivity(),
    );
  }

  /// Stop monitoring
  void stopMonitoring() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _isMonitoring = false;
  }

  /// Check current connectivity
  Future<ConnectivityState> checkConnectivity() async {
    try {
      // Try to connect to a reliable server
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 5));

      if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
        final newState = ConnectivityState(
          status: ConnectivityStatus.connected,
          connectionType: _detectConnectionType(),
        );

        _updateState(newState);
        return newState;
      }
    } on SocketException catch (_) {
      debugPrint('Connectivity check failed: No internet');
    } on TimeoutException catch (_) {
      debugPrint('Connectivity check failed: Timeout');
    } catch (e) {
      debugPrint('Connectivity check failed: $e');
    }

    _updateState(ConnectivityState.disconnected);
    return ConnectivityState.disconnected;
  }

  /// Detect connection type (simplified)
  ConnectionType _detectConnectionType() {
    // In a real implementation, use connectivity_plus to detect
    // For now, return unknown
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      // Desktop likely uses ethernet or wifi
      return ConnectionType.ethernet;
    }

    // Mobile could be wifi or cellular
    return ConnectionType.unknown;
  }

  /// Update connectivity state
  void _updateState(ConnectivityState newState) {
    if (_currentState.status != newState.status ||
        _currentState.connectionType != newState.connectionType) {
      final previousState = _currentState;
      _currentState = newState;

      debugPrint('Connectivity changed: $previousState -> $newState');
      _connectivityController.add(newState);

      // Handle connection changes
      _handleConnectivityChange(previousState, newState);
    }
  }

  /// Handle connectivity changes
  void _handleConnectivityChange(
    ConnectivityState previous,
    ConnectivityState current,
  ) {
    if (!previous.isConnected && current.isConnected) {
      // Connection restored
      debugPrint('Connection restored - triggering re-registration');
      // This will be picked up by services listening to the stream
    } else if (previous.isConnected && !current.isConnected) {
      // Connection lost
      debugPrint('Connection lost');
    } else if (previous.connectionType != current.connectionType &&
        current.isConnected) {
      // Network handoff (e.g., WiFi to cellular)
      debugPrint('Network handoff detected');
    }
  }

  /// Wait for connectivity
  Future<void> waitForConnectivity({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (_currentState.isConnected) return;

    await connectivityStream
        .where((state) => state.isConnected)
        .first
        .timeout(timeout);
  }

  /// Dispose resources
  void dispose() {
    stopMonitoring();
    _connectivityController.close();
  }
}
