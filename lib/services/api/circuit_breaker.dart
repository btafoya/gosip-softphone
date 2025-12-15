/// Circuit breaker states
enum CircuitBreakerState {
  closed,
  open,
  halfOpen,
}

/// Circuit breaker for handling service failures
class CircuitBreaker {
  CircuitBreaker({
    required this.failureThreshold,
    required this.successThreshold,
    required this.timeout,
  });

  /// Number of failures before opening circuit
  final int failureThreshold;

  /// Number of successes needed to close circuit
  final int successThreshold;

  /// Time to wait before trying half-open
  final Duration timeout;

  CircuitBreakerState _state = CircuitBreakerState.closed;
  int _failureCount = 0;
  int _successCount = 0;
  DateTime? _lastFailureTime;

  /// Current circuit breaker state
  CircuitBreakerState get state => _state;

  /// Whether circuit is open (blocking requests)
  bool get isOpen {
    if (_state == CircuitBreakerState.open) {
      // Check if timeout has passed
      if (_lastFailureTime != null &&
          DateTime.now().difference(_lastFailureTime!) > timeout) {
        _state = CircuitBreakerState.halfOpen;
        return false;
      }
      return true;
    }
    return false;
  }

  /// Whether circuit is closed (allowing requests)
  bool get isClosed => _state == CircuitBreakerState.closed;

  /// Whether circuit is half-open (testing)
  bool get isHalfOpen => _state == CircuitBreakerState.halfOpen;

  /// Record a successful request
  void recordSuccess() {
    if (_state == CircuitBreakerState.halfOpen) {
      _successCount++;
      if (_successCount >= successThreshold) {
        _reset();
      }
    } else {
      _failureCount = 0;
    }
  }

  /// Record a failed request
  void recordFailure() {
    _lastFailureTime = DateTime.now();
    _failureCount++;
    _successCount = 0;

    if (_failureCount >= failureThreshold) {
      _state = CircuitBreakerState.open;
    }
  }

  /// Reset circuit breaker to closed state
  void _reset() {
    _state = CircuitBreakerState.closed;
    _failureCount = 0;
    _successCount = 0;
    _lastFailureTime = null;
  }

  /// Force reset (for testing or manual intervention)
  void forceReset() {
    _reset();
  }
}
