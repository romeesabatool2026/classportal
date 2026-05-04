import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a user document in Firestore.
///
/// Roles: 'student' | 'cr' (Class Representative)
class AppUser {
  final String uid;
  final String name;
  final String email;
  final String role; // 'student' or 'cr'
  final double attendancePercentage;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.attendancePercentage = 0.0,
  });

  /// Whether this user is a Class Representative.
  bool get isCR => role == 'cr';

  // ── Firestore Serialization ──────────────────────────────────────────────

  factory AppUser.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppUser(
      uid: doc.id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      role: data['role'] as String? ?? 'student',
      attendancePercentage:
          (data['attendancePercentage'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'role': role,
        'attendancePercentage': attendancePercentage,
      };
}
