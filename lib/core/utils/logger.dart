import 'package:logger/logger.dart' as log;

/// Application logger for structured logging
class AppLogger {
  AppLogger._();

  static final _logger = log.Logger(
    printer: log.PrettyPrinter(
      methodCount: 2,
      errorMethodCount: 8,
      lineLength: 120,
      colors: true,
      printEmojis: true,
      dateTimeFormat: log.DateTimeFormat.onlyTimeAndSinceStart,
    ),
    level: log.Level.debug,
  );

  /// Log debug message
  static void debug(String message, {String? tag, dynamic error}) {
    _logger.d(_formatMessage(message, tag), error: error);
  }

  /// Log info message
  static void info(String message, {String? tag, dynamic error}) {
    _logger.i(_formatMessage(message, tag), error: error);
  }

  /// Log warning message
  static void warning(String message, {String? tag, dynamic error}) {
    _logger.w(_formatMessage(message, tag), error: error);
  }

  /// Log error message
  static void error(
    String message, {
    String? tag,
    dynamic error,
    StackTrace? stackTrace,
  }) {
    _logger.e(_formatMessage(message, tag), error: error, stackTrace: stackTrace);
  }

  /// Log SIP-specific message
  static void sip(String message, {dynamic error}) {
    _logger.d(_formatMessage(message, 'SIP'), error: error);
  }

  /// Log API-specific message
  static void api(String message, {dynamic error}) {
    _logger.d(_formatMessage(message, 'API'), error: error);
  }

  /// Log call-specific message
  static void call(String message, {dynamic error}) {
    _logger.i(_formatMessage(message, 'CALL'), error: error);
  }

  static String _formatMessage(String message, String? tag) {
    if (tag != null) {
      return '[$tag] $message';
    }
    return message;
  }
}
