import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/blood_request_model.dart';
import '../models/donation_offer_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _usersCollection = 'users';
  final String _requestsCollection = 'bloodRequests';
  final String _donationOffersCollection = 'donationOffers';
  final String _donorRequestsCollection = 'donorRequests';

  // === USER OPERATIONS ===

  // Create user document in Firestore
  Future<void> createUserDocument({
    required String uid,
    required String email,
    required String name,
    String? phone,
  }) async {
    try {
      await _firestore.collection(_usersCollection).doc(uid).set({
        'uid': uid,
        'email': email,
        'name': name,
        'phone': phone ?? '',
        'bloodGroup': null,
        'city': null,
        'state': null,
        'lastDonationDate': null,
        'totalDonations': 0,
        'role': email == 'admin123@gmail.com' ? 'admin' : 'user',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Failed to create user profile: ${e.toString()}';
    }
  }

  // Get user document
  Future<Map<String, dynamic>?> getUserDocument(String uid) async {
    try {
      final doc = await _firestore.collection(_usersCollection).doc(uid).get();
      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      throw 'Failed to fetch user data: ${e.toString()}';
    }
  }

  // Update user document and propagate changes to related collections
  Future<void> updateUserDocument({
    required String uid,
    Map<String, dynamic>? data,
  }) async {
    try {
      if (data == null) return;

      final batch = _firestore.batch();

      // Update core user document
      final userDocRef = _firestore.collection(_usersCollection).doc(uid);
      batch.update(userDocRef, data);

      // Propagate changes to blood requests and donation offers if name or bloodGroup changed
      if (data.containsKey('name') || data.containsKey('bloodGroup')) {
        final newName = data['name'];
        final newBloodGroup = data['bloodGroup'];

        // Update bloodRequests created by this user
        final requestsSnapshot = await _firestore
            .collection(_requestsCollection)
            .where('createdBy', isEqualTo: uid)
            .get();
        for (var doc in requestsSnapshot.docs) {
          final entryData = <String, dynamic>{};
          if (newName != null) entryData['createdByName'] = newName;
          // Note: bloodGroup in a request is for the recipient, usually shouldn't change with donor's bloodGroup
          // but if the field name was ambiguous, we clarify that we only update the requester's identity info.
          if (entryData.isNotEmpty) batch.update(doc.reference, entryData);
        }

        // Update donationOffers created by this user
        final offersSnapshot = await _firestore
            .collection(_donationOffersCollection)
            .where('donorId', isEqualTo: uid)
            .get();
        for (var doc in offersSnapshot.docs) {
          final entryData = <String, dynamic>{};
          if (newName != null) entryData['donorName'] = newName;
          if (newBloodGroup != null) entryData['bloodGroup'] = newBloodGroup;
          if (entryData.isNotEmpty) batch.update(doc.reference, entryData);
        }
      }

      await batch.commit();
    } catch (e) {
      throw 'Failed to update user profile: ${e.toString()}';
    }
  }

  // Stream user document
  Stream<DocumentSnapshot> streamUserDocument(String uid) {
    return _firestore.collection(_usersCollection).doc(uid).snapshots();
  }

  Future<UserModel?> getUserModel(String uid) async {
    try {
      final doc = await _firestore.collection(_usersCollection).doc(uid).get();
      if (!doc.exists) return null;
      return UserModel.fromMap(doc.data()!);
    } catch (e) {
      throw 'Failed to fetch user: ${e.toString()}';
    }
  }

  Stream<UserModel?> streamUserModel(String uid) {
    return _firestore.collection(_usersCollection).doc(uid).snapshots().map((
      doc,
    ) {
      if (!doc.exists) return null;
      return UserModel.fromMap(doc.data()!);
    });
  }

  // === BLOOD REQUEST OPERATIONS ===

  // Create blood request
  Future<String> createBloodRequest(BloodRequest request) async {
    try {
      final docRef = _firestore.collection(_requestsCollection).doc();
      final requestWithId = BloodRequest(
        requestId: docRef.id,
        createdBy: request.createdBy,
        createdByName: request.createdByName,
        createdAt: request.createdAt,
        patientName: request.patientName,
        bloodGroup: request.bloodGroup,
        unitsNeeded: request.unitsNeeded,
        hospital: request.hospital,
        city: request.city,
        state: request.state,
        contactPhone: request.contactPhone,
        urgency: request.urgency,
        status: 'pending', // Default to pending until approved by admin
        description: request.description,
        expiresAt: request.expiresAt,
        latitude: request.latitude,
        longitude: request.longitude,
        isEmergency: request.isEmergency,
      );

      await docRef.set(requestWithId.toMap());

      // No broadcast here - wait for admin approval

      return docRef.id;
    } catch (e) {
      throw 'Failed to create blood request: ${e.toString()}';
    }
  }

  // Update blood request status
  Future<void> updateBloodRequestStatus(String requestId, String status) async {
    try {
      final docRef = _firestore.collection(_requestsCollection).doc(requestId);

      // Check current status first to prevent duplicate broadcasts (Idempotency)
      final doc = await docRef.get();
      if (!doc.exists) throw 'Request not found';

      final currentStatus = doc.data()?['status'] as String?;
      if (currentStatus == status) return;

      await docRef.update({'status': status});

      // If approved (status changed to open), broadcast notification
      if (status == 'open') {
        final request = BloodRequest.fromMap(doc.data()!);
        await broadcastNotification(
          title: '🩸 New Blood Request: ${request.bloodGroup}',
          body:
              '${request.patientName} needs ${request.unitsNeeded} unit(s) of ${request.bloodGroup} at ${request.hospital}, ${request.city}${request.isEmergency ? ' ⚠️ EMERGENCY' : ''}',
          type: 'blood_request',
          referenceId: docRef.id,
          excludeUserId: request.createdBy,
        );

        // Notify the creator that their request is approved
        if (request.createdBy.isNotEmpty) {
          await createNotification(
            userId: request.createdBy,
            title: '✅ Request Approved',
            body:
                'Your blood request for ${request.patientName} has been approved and is now visible to donors.',
            type: 'request_approved',
            referenceId: docRef.id,
          );
        }
      }
    } catch (e) {
      throw 'Failed to update blood request status: ${e.toString()}';
    }
  }

  // Get all active blood requests
  Stream<List<BloodRequest>> getBloodRequests() {
    return _firestore.collection(_requestsCollection).snapshots().map((
      snapshot,
    ) {
      final requests = snapshot.docs
          .map((doc) => BloodRequest.fromMap(doc.data()))
          .toList();
      requests.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return requests;
    });
  }

  // Get blood requests by blood group
  Stream<List<BloodRequest>> getBloodRequestsByBloodGroup(String bloodGroup) {
    return _firestore.collection(_requestsCollection).snapshots().map((
      snapshot,
    ) {
      final requests = snapshot.docs
          .map((doc) => BloodRequest.fromMap(doc.data()))
          .where((req) => req.bloodGroup == bloodGroup)
          .toList();
      requests.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return requests;
    });
  }

  // Get user's blood requests
  Stream<List<BloodRequest>> getUserBloodRequests(String userId) {
    return _firestore.collection(_requestsCollection).snapshots().map((
      snapshot,
    ) {
      final requests = snapshot.docs
          .map((doc) => BloodRequest.fromMap(doc.data()))
          .where((req) => req.createdBy == userId)
          .toList();
      requests.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return requests;
    });
  }

  // Get single blood request
  Future<BloodRequest?> getBloodRequest(String requestId) async {
    try {
      final doc = await _firestore
          .collection(_requestsCollection)
          .doc(requestId)
          .get();
      if (doc.exists) {
        return BloodRequest.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      throw 'Failed to fetch blood request: ${e.toString()}';
    }
  }

  // Record donation
  Future<void> recordDonation({
    required String userId,
    required String requestId,
  }) async {
    try {
      // Update user's last donation date and increment total donations
      await _firestore.collection(_usersCollection).doc(userId).update({
        'lastDonationDate': Timestamp.now(),
        'totalDonations': FieldValue.increment(1),
      });
    } catch (e) {
      throw 'Failed to record donation: ${e.toString()}';
    }
  }

  // === DONATION OFFER OPERATIONS ===

  // Submit a donation offer
  Future<String> submitDonationOffer(DonationOffer offer) async {
    try {
      final docRef = _firestore.collection(_donationOffersCollection).doc();
      final offerWithId = DonationOffer(
        id: docRef.id,
        donorId: offer.donorId,
        donorName: offer.donorName,
        bloodGroup: offer.bloodGroup,
        phone: offer.phone,
        address: offer.address,
        city: offer.city,
        hospital: offer.hospital,
        details: offer.details,
        status: 'pending',
        assignedToRequestId: offer.assignedToRequestId,
        createdAt: DateTime.now(),
      );

      await docRef.set(offerWithId.toMap());

      // Notify the requester if this offer is assigned to a specific request
      if (offer.assignedToRequestId != null) {
        final requestDoc = await _firestore
            .collection(_requestsCollection)
            .doc(offer.assignedToRequestId)
            .get();

        if (requestDoc.exists) {
          final requestCreatorId = requestDoc.data()?['createdBy'];
          if (requestCreatorId != null) {
            await createNotification(
              userId: requestCreatorId,
              title: '🩸 New Donation',
              body:
                  '${offer.donorName} is ready to donate! 📞 ${offer.phone}. ${offer.details.isNotEmpty ? "Note: ${offer.details}" : ""}',
              type: 'donation_offer',
              referenceId: docRef.id,
            );
          }
        }
      }

      return docRef.id;
    } catch (e) {
      throw 'Failed to submit donation offer: ${e.toString()}';
    }
  }

  // Get donation offers (stream)
  Stream<List<DonationOffer>> getDonationOffers({String? status}) {
    return _firestore.collection(_donationOffersCollection).snapshots().map((
      snapshot,
    ) {
      var offers = snapshot.docs
          .map((doc) => DonationOffer.fromMap(doc.data()))
          .toList();

      if (status != null) {
        offers = offers.where((o) => o.status == status).toList();
      }

      offers.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return offers;
    });
  }

  /// Stream donation offers for a specific blood request.
  Stream<List<DonationOffer>> getOffersForRequest(String requestId) {
    return _firestore
        .collection(_donationOffersCollection)
        .where('assignedToRequestId', isEqualTo: requestId)
        .snapshots()
        .map((snapshot) {
          final offers = snapshot.docs
              .map((doc) => DonationOffer.fromMap(doc.data()))
              .toList();
          offers.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return offers;
        });
  }

  // Update donation offer status
  Future<void> updateDonationOfferStatus(
    String offerId,
    String status, {
    String? requestId,
  }) async {
    try {
      final data = <String, dynamic>{'status': status};
      if (requestId != null) {
        data['assignedToRequestId'] = requestId;
      }
      await _firestore
          .collection(_donationOffersCollection)
          .doc(offerId)
          .update(data);

      // When approved, increment blood inventory
      if (status == 'approved') {
        final offerDoc = await _firestore
            .collection(_donationOffersCollection)
            .doc(offerId)
            .get();
        if (offerDoc.exists) {
          final offerData = offerDoc.data()!;
          final bloodGroup = offerData['bloodGroup'] as String? ?? '';
          final donorId = offerData['donorId'] as String? ?? '';
          final donorName = offerData['donorName'] as String? ?? '';

          if (bloodGroup.isNotEmpty) {
            await donateToInventory(
              bloodGroup: bloodGroup,
              donorId: donorId,
              donorName: donorName,
            );
          }

          // Notify the donor
          if (donorId.isNotEmpty) {
            await createNotification(
              userId: donorId,
              title: '✅ Donation Approved!',
              body:
                  'Your $bloodGroup donation has been approved and added to the blood bank inventory. Thank you, $donorName!',
              type: 'donation_approved',
              referenceId: offerId,
            );
          }
        }
      } else if (status == 'rejected') {
        final offerDoc = await _firestore
            .collection(_donationOffersCollection)
            .doc(offerId)
            .get();
        if (offerDoc.exists) {
          final offerData = offerDoc.data()!;
          final donorId = offerData['donorId'] as String? ?? '';
          final bloodGroup = offerData['bloodGroup'] as String? ?? '';

          if (donorId.isNotEmpty) {
            await createNotification(
              userId: donorId,
              title: '❌ Donation Not Approved',
              body:
                  'Your $bloodGroup donation registration was not approved. Please contact the blood bank for details.',
              type: 'system',
              referenceId: offerId,
            );
          }
        }
      }
    } catch (e) {
      throw 'Failed to update donation offer: ${e.toString()}';
    }
  }

  // Delete blood request
  Future<void> deleteBloodRequest(String requestId) async {
    try {
      await _firestore.collection(_requestsCollection).doc(requestId).delete();
    } catch (e) {
      throw 'Failed to delete blood request: ${e.toString()}';
    }
  }

  // === DONOR REQUEST OPERATIONS ===

  // Get potential donors (users with blood groups)
  Stream<List<UserModel>> getPotentialDonors() {
    return _firestore
        .collection(_usersCollection)
        .where('bloodGroup', isNull: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => UserModel.fromMap(doc.data()))
              .toList();
        });
  }

  // Create a donor request
  Future<void> createDonorRequest({
    required String senderId,
    required String senderName,
    required String receiverId,
    required String bloodGroupNeeded,
    required String message,
  }) async {
    try {
      final docRef = _firestore.collection(_donorRequestsCollection).doc();
      await docRef.set({
        'id': docRef.id,
        'senderId': senderId,
        'senderName': senderName,
        'receiverId': receiverId,
        'bloodGroupNeeded': bloodGroupNeeded,
        'message': message,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Notify the receiver
      await createNotification(
        userId: receiverId,
        title: '🔴 Urgent Request: $bloodGroupNeeded Needed',
        body:
            '$senderName is requesting your help for a blood donation. Can you help?',
        type: 'donor_request',
        referenceId: docRef.id,
      );
    } catch (e) {
      throw 'Failed to create donor request: ${e.toString()}';
    }
  }

  // Update donor request status
  Future<void> updateDonorRequestStatus(String requestId, String status) async {
    try {
      await _firestore
          .collection(_donorRequestsCollection)
          .doc(requestId)
          .update({'status': status});
    } catch (e) {
      throw 'Failed to update donor request status: ${e.toString()}';
    }
  }

  // Get donor requests sent to this user
  Stream<List<DocumentSnapshot>> getReceivedDonorRequests(String userId) {
    return _firestore
        .collection(_donorRequestsCollection)
        .where('receiverId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs);
  }

  // === ADMIN OPERATIONS ===

  // Get all users
  Stream<List<UserModel>> getUsers() {
    return _firestore.collection(_usersCollection).snapshots().map((snapshot) {
      final users = snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data()))
          .toList();
      users.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return users;
    });
  }

  // Update user role
  Future<void> updateUserRole(String uid, String role) async {
    try {
      await _firestore.collection(_usersCollection).doc(uid).update({
        'role': role,
      });
    } catch (e) {
      throw 'Failed to update user role: ${e.toString()}';
    }
  }

  // Migration: Initialize role for all users that don't have one
  Future<void> initializeUserRoles() async {
    try {
      final snapshot = await _firestore.collection(_usersCollection).get();
      final batch = _firestore.batch();
      int count = 0;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (!data.containsKey('role')) {
          batch.update(doc.reference, {'role': 'user'});
          count++;
        }
      }

      if (count > 0) {
        await batch.commit();
      }
    } catch (e) {
      throw 'Failed to initialize user roles: ${e.toString()}';
    }
  }

  // Get system statistics
  Future<Map<String, dynamic>> getSystemStats() async {
    try {
      final requestsSnapshot = await _firestore
          .collection(_requestsCollection)
          .get();
      final offersSnapshot = await _firestore
          .collection(_donationOffersCollection)
          .get();
      final usersSnapshot = await _firestore.collection(_usersCollection).get();

      final requests = requestsSnapshot.docs
          .map((doc) => BloodRequest.fromMap(doc.data()))
          .toList();
      final offers = offersSnapshot.docs
          .map((doc) => DonationOffer.fromMap(doc.data()))
          .toList();
      final users = usersSnapshot.docs
          .map((doc) => UserModel.fromMap(doc.data()))
          .toList();

      final openRequests = requests.where((r) => r.status == 'open').length;
      final completedDonations = offers
          .where((o) => o.status == 'approved')
          .length;
      final activeDonors = users.where((u) => u.isAvailable).length;
      final emergencyRequests = requests.where((r) => r.isEmergency).length;

      // Blood group distribution from registered users
      final Map<String, int> bloodGroupDist = {};
      for (var user in users) {
        final bg = user.bloodGroup ?? 'Unknown';
        bloodGroupDist[bg] = (bloodGroupDist[bg] ?? 0) + 1;
      }

      return {
        'totalUsers': usersSnapshot.size,
        'activeDonors': activeDonors,
        'totalRequests': requests.length,
        'openRequests': openRequests,
        'completedDonations': completedDonations,
        'pendingOffers': offers.where((o) => o.status == 'pending').length,
        'emergencyRequests': emergencyRequests,
        'bloodGroupDistribution': bloodGroupDist,
      };
    } catch (e) {
      throw 'Failed to fetch system stats: ${e.toString()}';
    }
  }

  // === BLOOD INVENTORY OPERATIONS ===

  static const _inventoryCollection = 'blood_inventory';

  /// Stream blood inventory (units per blood group).
  /// Returns a map like { 'A+': 5, 'B-': 2, ... }
  Stream<Map<String, int>> getBloodInventory() {
    return _firestore.collection(_inventoryCollection).snapshots().map((
      snapshot,
    ) {
      final Map<String, int> inventory = {};
      for (var doc in snapshot.docs) {
        inventory[doc.id] = (doc.data()['units'] as num?)?.toInt() ?? 0;
      }
      return inventory;
    });
  }

  /// Donate 1 unit of blood to the inventory.
  /// Increments the unit count and logs the donation.
  Future<void> donateToInventory({
    required String bloodGroup,
    required String donorId,
    required String donorName,
  }) async {
    try {
      final docRef = _firestore
          .collection(_inventoryCollection)
          .doc(bloodGroup);

      // Increment units (creates doc if it doesn't exist)
      await docRef.set({
        'units': FieldValue.increment(1),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Log the donation
      await docRef.collection('donation_logs').add({
        'donorId': donorId,
        'donorName': donorName,
        'bloodGroup': bloodGroup,
        'units': 1,
        'donatedAt': FieldValue.serverTimestamp(),
      });

      // Also update user stats
      await _firestore.collection(_usersCollection).doc(donorId).update({
        'lastDonationDate': Timestamp.now(),
        'totalDonations': FieldValue.increment(1),
      });
    } catch (e) {
      throw 'Failed to donate to inventory: ${e.toString()}';
    }
  }

  /// Stream donation logs for a specific user across all blood groups.
  Stream<List<Map<String, dynamic>>> getUserDonationHistory(String userId) {
    return _firestore
        .collectionGroup('donation_logs')
        .where('donorId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final logs = snapshot.docs.map((doc) => doc.data()).toList();
          logs.sort((a, b) {
            final aTime = a['donatedAt'] as Timestamp?;
            final bTime = b['donatedAt'] as Timestamp?;
            if (aTime == null || bTime == null) return 0;
            return bTime.compareTo(aTime);
          });
          return logs;
        });
  }

  // === IN-APP NOTIFICATIONS ===

  static const _notificationsCollection = 'notifications';

  /// Create a notification for a specific user.
  Future<void> createNotification({
    required String userId,
    required String title,
    required String body,
    required String type, // 'blood_request', 'donation_approved', 'system'
    String? referenceId,
  }) async {
    try {
      await _firestore.collection(_notificationsCollection).add({
        'userId': userId,
        'title': title,
        'body': body,
        'type': type,
        'referenceId': referenceId,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Silently fail — notifications are non-critical
      print('Failed to create notification: $e');
    }
  }

  /// Broadcast a notification to ALL users.
  Future<void> broadcastNotification({
    required String title,
    required String body,
    required String type,
    String? referenceId,
    String? excludeUserId,
  }) async {
    try {
      final usersSnapshot = await _firestore.collection(_usersCollection).get();
      final batch = _firestore.batch();

      for (final userDoc in usersSnapshot.docs) {
        final userData = userDoc.data();
        final userUid = userData['uid'] as String? ?? userDoc.id;

        // Exclude the specified user (check both doc ID and internal uid)
        if (excludeUserId != null) {
          final excludeId = excludeUserId.trim();
          if (userDoc.id.trim() == excludeId || userUid.trim() == excludeId) {
            continue;
          }
        }

        final notifRef = _firestore.collection(_notificationsCollection).doc();
        batch.set(notifRef, {
          'userId':
              userDoc.id, // Notification is tied to doc ID which is usually UID
          'title': title,
          'body': body,
          'type': type,
          'referenceId': referenceId,
          'isRead': false,
          'createdAt': Timestamp.now(),
        });
      }
      await batch.commit();
    } catch (e) {
      print('Failed to broadcast notification: $e');
    }
  }

  /// Stream notifications for a specific user, newest first.
  Stream<List<Map<String, dynamic>>> getUserNotifications(String userId) {
    return _firestore
        .collection(_notificationsCollection)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final notifs = snapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList();
          notifs.sort((a, b) {
            final aTime = a['createdAt'] as Timestamp?;
            final bTime = b['createdAt'] as Timestamp?;
            if (aTime == null || bTime == null) return 0;
            return bTime.compareTo(aTime);
          });
          return notifs;
        });
  }

  /// Stream of unread notification count for a user.
  Stream<int> getUnreadNotificationCount(String userId) {
    return _firestore
        .collection(_notificationsCollection)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((s) => s.size);
  }

  Future<void> markAllNotificationsAsRead(String userId) async {
    try {
      final unread = await _firestore
          .collection(_notificationsCollection)
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      if (unread.docs.isEmpty) return;

      final batch = _firestore.batch();
      for (final doc in unread.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      print('Failed to mark notifications as read: $e');
    }
  }

  /// Mark a notification as read.
  Future<void> markNotificationRead(String notificationId) async {
    await _firestore
        .collection(_notificationsCollection)
        .doc(notificationId)
        .update({'isRead': true});
  }

  /// Mark all notifications as read for a user.
  Future<void> markAllNotificationsRead(String userId) async {
    final snapshot = await _firestore
        .collection(_notificationsCollection)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }
}
