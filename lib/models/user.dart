import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  String? id;
  String name;
  String email;
  String phone;
  String? photoUrl;
  bool isAdmin;
  String userType;
  DateTime createdAt;
  DateTime lastLogin;

  AppUser({
    this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.photoUrl,
    required this.isAdmin,
    required this.userType,
    required this.createdAt,
    required this.lastLogin,
  });

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppUser(
      id: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      photoUrl: data['photoUrl'],
      isAdmin: data['isAdmin'] ?? false,
      userType: data['userType'] ?? 'customer',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastLogin: (data['lastLogin'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}