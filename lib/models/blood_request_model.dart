import 'package:cloud_firestore/cloud_firestore.dart';

class BloodRequest {
  final String requestId;
  final String createdBy; // userId
  final String createdByName;
  final DateTime createdAt;
  final String patientName;
  final String bloodGroup;
  final int unitsNeeded;
  final String hospital;
  final String city;
  final String state;
  final String contactPhone;
  final String urgency; // low, medium, high, critical
  final String status; // open, fulfilled, cancelled
  final String? description;
  final DateTime? expiresAt;
  final double? latitude;
  final double? longitude;
  final bool isEmergency;

  BloodRequest({
    required this.requestId,
    required this.createdBy,
    required this.createdByName,
    required this.createdAt,
    required this.patientName,
    required this.bloodGroup,
    required this.unitsNeeded,
    required this.hospital,
    required this.city,
    required this.state,
    required this.contactPhone,
    required this.urgency,
    this.status = 'open',
    this.description,
    this.expiresAt,
    this.latitude,
    this.longitude,
    this.isEmergency = false,
  });

  factory BloodRequest.fromMap(Map<String, dynamic> map) {
    return BloodRequest(
      requestId: map['requestId'] ?? '',
      createdBy: (map['createdBy'] ?? '').trim(),
      createdByName: map['createdByName'] ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : (map['createdAt'] != null
                ? DateTime.parse(map['createdAt'])
                : DateTime.now()),
      patientName: map['patientName'] ?? '',
      bloodGroup: map['bloodGroup'] ?? '',
      unitsNeeded: map['unitsNeeded'] ?? 1,
      hospital: map['hospital'] ?? '',
      city: map['city'] ?? '',
      state: map['state'] ?? '',
      contactPhone: map['contactPhone'] ?? '',
      urgency: map['urgency'] ?? 'medium',
      status: map['status'] ?? 'open',
      description: map['description'],
      expiresAt: map['expiresAt'] is Timestamp
          ? (map['expiresAt'] as Timestamp).toDate()
          : (map['expiresAt'] != null
                ? DateTime.parse(map['expiresAt'])
                : null),
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
      isEmergency: map['isEmergency'] ?? false,
    );
  }

  BloodRequest copyWith({
    String? requestId,
    String? createdBy,
    String? createdByName,
    DateTime? createdAt,
    String? patientName,
    String? bloodGroup,
    int? unitsNeeded,
    String? hospital,
    String? city,
    String? state,
    String? contactPhone,
    String? urgency,
    String? status,
    String? description,
    DateTime? expiresAt,
    double? latitude,
    double? longitude,
    bool? isEmergency,
  }) {
    return BloodRequest(
      requestId: requestId ?? this.requestId,
      createdBy: createdBy ?? this.createdBy,
      createdByName: createdByName ?? this.createdByName,
      createdAt: createdAt ?? this.createdAt,
      patientName: patientName ?? this.patientName,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      unitsNeeded: unitsNeeded ?? this.unitsNeeded,
      hospital: hospital ?? this.hospital,
      city: city ?? this.city,
      state: state ?? this.state,
      contactPhone: contactPhone ?? this.contactPhone,
      urgency: urgency ?? this.urgency,
      status: status ?? this.status,
      description: description ?? this.description,
      expiresAt: expiresAt ?? this.expiresAt,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isEmergency: isEmergency ?? this.isEmergency,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'requestId': requestId,
      'createdBy': createdBy,
      'createdByName': createdByName,
      'createdAt': Timestamp.fromDate(createdAt),
      'patientName': patientName,
      'bloodGroup': bloodGroup,
      'unitsNeeded': unitsNeeded,
      'hospital': hospital,
      'city': city,
      'state': state,
      'contactPhone': contactPhone,
      'urgency': urgency,
      'status': status,
      'description': description,
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      'latitude': latitude,
      'longitude': longitude,
      'isEmergency': isEmergency,
    };
  }
}
