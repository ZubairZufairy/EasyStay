import 'package:cloud_firestore/cloud_firestore.dart';

enum RoleEnum {
  guest,
  host;

  static RoleEnum fromString(String? value) {
    return value == 'host' ? RoleEnum.host : RoleEnum.guest;
  }

  String get wireValue => name;
}

class AppUser {
  final String uid;
  final RoleEnum role;
  final String displayName;
  final String email;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AppUser({
    required this.uid,
    required this.role,
    required this.displayName,
    required this.email,
    this.createdAt,
    this.updatedAt,
  });

  bool get isHost => role == RoleEnum.host;

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    DateTime? parseTs(dynamic raw) {
      if (raw is Timestamp) return raw.toDate();
      if (raw is DateTime) return raw;
      return null;
    }

    return AppUser(
      uid: uid,
      role: RoleEnum.fromString(data['role'] as String?),
      displayName: (data['displayName'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      createdAt: parseTs(data['createdAt']),
      updatedAt: parseTs(data['updatedAt']),
    );
  }

  /// Excludes `role` and `uid` so client profile updates cannot escalate BR-08.
  Map<String, dynamic> toProfileUpdateMap() {
    return <String, dynamic>{
      'displayName': displayName.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}