import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String name;
  final String phone;
  final String? bloodGroup;
  final String? city;
  final String? state;
  final DateTime? lastDonationDate;
  final int totalDonations;
  final String role; // 'user' or 'admin'
  final DateTime createdAt;
  final double? latitude;
  final double? longitude;
  final bool isAvailable;

  UserModel({
    required this.uid,
    required this.email,
    required this.name,
    this.phone = '',
    this.bloodGroup,
    this.city,
    this.state,
    this.lastDonationDate,
    this.totalDonations = 0,
    required this.role,
    required this.createdAt,
    this.latitude,
    this.longitude,
    this.isAvailable = true,
  });

  // Create from Firestore document
  factory UserModel.fromMap(Map<String, dynamic> map) {
    DateTime? parseDate(dynamic date) {
      if (date == null) return null;
      if (date is Timestamp) return date.toDate();
      if (date is String) return DateTime.tryParse(date);
      return null;
    }

    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      bloodGroup: map['bloodGroup'],
      city: map['city'],
      state: map['state'],
      lastDonationDate: parseDate(map['lastDonationDate']),
      totalDonations: map['totalDonations'] ?? 0,
      role: map['role'] ?? 'user',
      createdAt: parseDate(map['createdAt']) ?? DateTime.now(),
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
      isAvailable: map['isAvailable'] ?? true,
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'phone': phone,
      'bloodGroup': bloodGroup,
      'city': city,
      'state': state,
      'lastDonationDate': lastDonationDate != null
          ? Timestamp.fromDate(lastDonationDate!)
          : null,
      'totalDonations': totalDonations,
      'role': role,
      'createdAt': Timestamp.fromDate(createdAt),
      'latitude': latitude,
      'longitude': longitude,
      'isAvailable': isAvailable,
    };
  }

  // Create a copy with updated fields
  UserModel copyWith({
    String? uid,
    String? email,
    String? name,
    String? phone,
    String? bloodGroup,
    String? city,
    String? state,
    DateTime? lastDonationDate,
    int? totalDonations,
    String? role,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      city: city ?? this.city,
      state: state ?? this.state,
      lastDonationDate: lastDonationDate ?? this.lastDonationDate,
      totalDonations: totalDonations ?? this.totalDonations,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
