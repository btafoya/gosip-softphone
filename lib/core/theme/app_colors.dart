import 'package:flutter/material.dart';

/// Application color palette
abstract class AppColors {
  /// Primary brand color
  static const Color primary = Color(0xFF2196F3);

  /// Secondary brand color
  static const Color secondary = Color(0xFF03DAC6);

  /// Success color (green)
  static const Color success = Color(0xFF4CAF50);

  /// Warning color (amber)
  static const Color warning = Color(0xFFFFC107);

  /// Error color (red)
  static const Color error = Color(0xFFF44336);

  /// Info color (blue)
  static const Color info = Color(0xFF2196F3);

  /// Call answer button color
  static const Color callAnswer = Color(0xFF4CAF50);

  /// Call end button color
  static const Color callEnd = Color(0xFFF44336);

  /// Call hold color
  static const Color callHold = Color(0xFFFF9800);

  /// Mute color
  static const Color mute = Color(0xFF9E9E9E);

  /// Dialpad button background
  static const Color dialpadButton = Color(0xFFE3F2FD);

  /// Dialpad button pressed
  static const Color dialpadButtonPressed = Color(0xFFBBDEFB);

  /// Message bubble - sent
  static const Color messageSent = Color(0xFF2196F3);

  /// Message bubble - received
  static const Color messageReceived = Color(0xFFE0E0E0);

  /// Voicemail unread indicator
  static const Color voicemailUnread = Color(0xFFFF5722);

  /// Online status indicator
  static const Color statusOnline = Color(0xFF4CAF50);

  /// Offline status indicator
  static const Color statusOffline = Color(0xFF9E9E9E);

  /// Busy status indicator
  static const Color statusBusy = Color(0xFFF44336);
}
