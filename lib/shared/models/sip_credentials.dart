import 'package:equatable/equatable.dart';

/// SIP account credentials
class SipCredentials extends Equatable {
  const SipCredentials({
    required this.username,
    required this.password,
    required this.domain,
    this.displayName,
    this.authorizationUser,
    this.transportType = TransportType.udp,
  });

  /// SIP username (extension or phone number)
  final String username;

  /// SIP password
  final String password;

  /// SIP domain/server
  final String domain;

  /// Display name for caller ID
  final String? displayName;

  /// Authorization username (if different from username)
  final String? authorizationUser;

  /// Transport type (UDP, TCP, TLS)
  final TransportType transportType;

  /// Get the full SIP URI
  String get sipUri => 'sip:$username@$domain';

  /// Get the auth user (falls back to username)
  String get authUser => authorizationUser ?? username;

  /// Create a copy with updated fields
  SipCredentials copyWith({
    String? username,
    String? password,
    String? domain,
    String? displayName,
    String? authorizationUser,
    TransportType? transportType,
  }) {
    return SipCredentials(
      username: username ?? this.username,
      password: password ?? this.password,
      domain: domain ?? this.domain,
      displayName: displayName ?? this.displayName,
      authorizationUser: authorizationUser ?? this.authorizationUser,
      transportType: transportType ?? this.transportType,
    );
  }

  @override
  List<Object?> get props => [
        username,
        password,
        domain,
        displayName,
        authorizationUser,
        transportType,
      ];
}

/// SIP transport types
enum TransportType {
  udp('UDP'),
  tcp('TCP'),
  tls('TLS'),
  ws('WS'),
  wss('WSS');

  const TransportType(this.value);
  final String value;
}
