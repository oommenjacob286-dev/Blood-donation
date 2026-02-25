import 'package:flutter/foundation.dart';
import '../models/blood_request_model.dart';
import 'firestore_service.dart';

class DatabaseSeeder {
  static Future<void> seedSampleRequests() async {
    final firestoreService = FirestoreService();

    final samples = [
      BloodRequest(
        requestId: '',
        createdBy: 'system_sample',
        createdByName: 'John Smith',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        patientName: 'Jane Doe',
        bloodGroup: 'A+',
        unitsNeeded: 2,
        hospital: 'City Hospital',
        city: 'New York',
        state: 'NY',
        contactPhone: '555-0101',
        urgency: 'high',
        status: 'open',
        description: 'Emergency surgery required.',
      ),
      BloodRequest(
        requestId: '',
        createdBy: 'system_sample',
        createdByName: 'Sarah Connor',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        patientName: 'Kyle Reese',
        bloodGroup: 'O-',
        unitsNeeded: 3,
        hospital: 'General Medical Center',
        city: 'Los Angeles',
        state: 'CA',
        contactPhone: '555-0102',
        urgency: 'critical',
        status: 'open',
        description: 'Ongoing treatment.',
      ),
      BloodRequest(
        requestId: '',
        createdBy: 'system_sample',
        createdByName: 'Mike Ross',
        createdAt: DateTime.now().subtract(const Duration(hours: 5)),
        patientName: 'Harvey Specter',
        bloodGroup: 'B+',
        unitsNeeded: 1,
        hospital: 'Mercy Hospital',
        city: 'Chicago',
        state: 'IL',
        contactPhone: '555-0103',
        urgency: 'medium',
        status: 'open',
        description: 'Scheduled surgery next week.',
      ),
    ];

    debugPrint('Seeding sample data...');
    for (var request in samples) {
      await firestoreService.createBloodRequest(request);
    }
    debugPrint('Seeding complete!');
  }
}
