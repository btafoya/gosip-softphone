import 'package:equatable/equatable.dart';

/// Contact information
class Contact extends Equatable {
  const Contact({
    required this.id,
    required this.name,
    this.phoneNumbers = const [],
    this.emails = const [],
    this.company,
    this.avatarUrl,
    this.notes,
    this.isFavorite = false,
    this.createdAt,
    this.updatedAt,
  });

  /// Unique contact identifier
  final String id;

  /// Contact name
  final String name;

  /// List of phone numbers
  final List<PhoneNumber> phoneNumbers;

  /// List of email addresses
  final List<EmailAddress> emails;

  /// Company/organization
  final String? company;

  /// Avatar/profile image URL
  final String? avatarUrl;

  /// Contact notes
  final String? notes;

  /// Whether contact is marked as favorite
  final bool isFavorite;

  /// When contact was created
  final DateTime? createdAt;

  /// When contact was last updated
  final DateTime? updatedAt;

  /// Get initials for avatar
  String get initials {
    final parts = name.split(' ');
    if (parts.length == 1) {
      return parts[0].isNotEmpty ? parts[0][0].toUpperCase() : '?';
    }
    return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
  }

  /// Get primary phone number
  PhoneNumber? get primaryPhone {
    if (phoneNumbers.isEmpty) return null;
    return phoneNumbers.firstWhere(
      (p) => p.isPrimary,
      orElse: () => phoneNumbers.first,
    );
  }

  /// Get primary email
  EmailAddress? get primaryEmail {
    if (emails.isEmpty) return null;
    return emails.firstWhere(
      (e) => e.isPrimary,
      orElse: () => emails.first,
    );
  }

  Contact copyWith({
    String? id,
    String? name,
    List<PhoneNumber>? phoneNumbers,
    List<EmailAddress>? emails,
    String? company,
    String? avatarUrl,
    String? notes,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Contact(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumbers: phoneNumbers ?? this.phoneNumbers,
      emails: emails ?? this.emails,
      company: company ?? this.company,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      notes: notes ?? this.notes,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory Contact.fromJson(Map<String, dynamic> json) {
    return Contact(
      id: json['id'] as String,
      name: json['name'] as String,
      phoneNumbers: (json['phone_numbers'] as List<dynamic>?)
              ?.map((e) => PhoneNumber.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      emails: (json['emails'] as List<dynamic>?)
              ?.map((e) => EmailAddress.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      company: json['company'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      notes: json['notes'] as String?,
      isFavorite: json['is_favorite'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone_numbers': phoneNumbers.map((e) => e.toJson()).toList(),
      'emails': emails.map((e) => e.toJson()).toList(),
      'company': company,
      'avatar_url': avatarUrl,
      'notes': notes,
      'is_favorite': isFavorite,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        name,
        phoneNumbers,
        emails,
        company,
        avatarUrl,
        notes,
        isFavorite,
        createdAt,
        updatedAt,
      ];
}

/// Phone number with label
class PhoneNumber extends Equatable {
  const PhoneNumber({
    required this.number,
    this.label = PhoneLabel.mobile,
    this.isPrimary = false,
  });

  final String number;
  final PhoneLabel label;
  final bool isPrimary;

  factory PhoneNumber.fromJson(Map<String, dynamic> json) {
    return PhoneNumber(
      number: json['number'] as String,
      label: PhoneLabel.values.firstWhere(
        (l) => l.name == json['label'],
        orElse: () => PhoneLabel.mobile,
      ),
      isPrimary: json['is_primary'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'number': number,
      'label': label.name,
      'is_primary': isPrimary,
    };
  }

  @override
  List<Object?> get props => [number, label, isPrimary];
}

/// Phone number labels
enum PhoneLabel {
  mobile,
  home,
  work,
  fax,
  other,
}

/// Email address with label
class EmailAddress extends Equatable {
  const EmailAddress({
    required this.email,
    this.label = EmailLabel.personal,
    this.isPrimary = false,
  });

  final String email;
  final EmailLabel label;
  final bool isPrimary;

  factory EmailAddress.fromJson(Map<String, dynamic> json) {
    return EmailAddress(
      email: json['email'] as String,
      label: EmailLabel.values.firstWhere(
        (l) => l.name == json['label'],
        orElse: () => EmailLabel.personal,
      ),
      isPrimary: json['is_primary'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'label': label.name,
      'is_primary': isPrimary,
    };
  }

  @override
  List<Object?> get props => [email, label, isPrimary];
}

/// Email labels
enum EmailLabel {
  personal,
  work,
  other,
}
