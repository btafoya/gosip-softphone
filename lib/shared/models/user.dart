import 'package:equatable/equatable.dart';

/// User account information
class User extends Equatable {
  const User({
    required this.id,
    required this.username,
    required this.extension,
    this.email,
    this.displayName,
    this.phoneNumber,
    this.avatarUrl,
    this.createdAt,
  });

  /// Unique user identifier
  final String id;

  /// Username for login
  final String username;

  /// SIP extension number
  final String extension;

  /// Email address
  final String? email;

  /// Display name
  final String? displayName;

  /// Primary phone number
  final String? phoneNumber;

  /// Avatar/profile image URL
  final String? avatarUrl;

  /// Account creation date
  final DateTime? createdAt;

  /// Get name for display (displayName or username)
  String get name => displayName ?? username;

  /// Get initials for avatar
  String get initials {
    final parts = name.split(' ');
    if (parts.length == 1) {
      return parts[0].isNotEmpty ? parts[0][0].toUpperCase() : '?';
    }
    return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      username: json['username'] as String,
      extension: json['extension'] as String,
      email: json['email'] as String?,
      displayName: json['display_name'] as String?,
      phoneNumber: json['phone_number'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'extension': extension,
      'email': email,
      'display_name': displayName,
      'phone_number': phoneNumber,
      'avatar_url': avatarUrl,
      'created_at': createdAt?.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        username,
        extension,
        email,
        displayName,
        phoneNumber,
        avatarUrl,
        createdAt,
      ];
}
