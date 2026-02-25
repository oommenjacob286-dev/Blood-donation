import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/donation_offer_model.dart';
import '../utils/app_theme.dart';
import 'package:intl/intl.dart';
import '../widgets/countdown_widget.dart';
import '../widgets/health_tips_widget.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MyDonationsPage extends StatefulWidget {
  final VoidCallback? onBack;

  const MyDonationsPage({super.key, this.onBack});

  @override
  State<MyDonationsPage> createState() => _MyDonationsPageState();
}

class _MyDonationsPageState extends State<MyDonationsPage> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;

    return Scaffold(
      appBar: AppBar(
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onBack,
              )
            : null,
        title: const Text('My Donations'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: user == null
          ? const Center(child: Text('Please log in to view your donations.'))
          : FutureBuilder<Map<String, dynamic>?>(
              future: _firestoreService.getUserDocument(user.uid),
              builder: (context, userSnap) {
                final userData = userSnap.data;
                final lastDonationDate =
                    userData?['lastDonationDate'] is Timestamp
                    ? (userData!['lastDonationDate'] as Timestamp).toDate()
                    : (userData?['lastDonationDate'] != null
                          ? DateTime.parse(userData!['lastDonationDate'])
                          : null);

                return StreamBuilder<List<DonationOffer>>(
                  stream: _firestoreService.getDonationOffers(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: \${snapshot.error}'));
                    }

                    final myOffers = (snapshot.data ?? [])
                        .where((o) => o.donorId == user.uid)
                        .toList();

                    final approved = myOffers
                        .where((o) => o.status == 'approved')
                        .length;
                    final pending = myOffers
                        .where((o) => o.status == 'pending')
                        .length;
                    final rejected = myOffers
                        .where((o) => o.status == 'rejected')
                        .length;

                    return Column(
                      children: [
                        // ── Header area ──
                        Container(
                          color: Colors.grey.shade50,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              CountdownWidget(
                                lastDonationDate: lastDonationDate,
                              ),
                              if (myOffers.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                // Stat chips
                                Row(
                                  children: [
                                    _StatChip(
                                      label: 'Total',
                                      value: '${myOffers.length}',
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    _StatChip(
                                      label: 'Approved',
                                      value: '$approved',
                                      color: AppColors.success,
                                    ),
                                    const SizedBox(width: 8),
                                    _StatChip(
                                      label: 'Pending',
                                      value: '$pending',
                                      color: Colors.orange,
                                    ),
                                    const SizedBox(width: 8),
                                    _StatChip(
                                      label: 'Rejected',
                                      value: '$rejected',
                                      color: AppColors.error,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        // ── List / Empty ──
                        Expanded(
                          child: myOffers.isEmpty
                              ? SingleChildScrollView(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.volunteer_activism_outlined,
                                        size: 80,
                                        color: Colors.grey.shade300,
                                      ),
                                      const SizedBox(height: 24),
                                      const Text(
                                        'No donations yet.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Your selfless contribution can save lives. Tap "Donate Now" on any request to get started!',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 28),
                                      const HealthTipsWidget(),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: myOffers.length,
                                  itemBuilder: (context, index) {
                                    final offer = myOffers[index];
                                    return _DonationItemCard(offer: offer);
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
    );
  }
}

class _DonationItemCard extends StatelessWidget {
  final DonationOffer offer;

  const _DonationItemCard({required this.offer});

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    IconData statusIcon;

    switch (offer.status) {
      case 'approved':
        statusColor = AppColors.success;
        statusIcon = Icons.check_circle_outline;
        break;
      case 'assigned':
        statusColor = AppColors.info;
        statusIcon = Icons.task_alt;
        break;
      case 'rejected':
        statusColor = AppColors.error;
        statusIcon = Icons.cancel_outlined;
        break;
      default:
        statusColor = AppColors.warning;
        statusIcon = Icons.pending_outlined;
    }

    return Card(
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.1),
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: statusColor.withValues(alpha: 0.1),
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 16, color: statusColor),
                      const SizedBox(width: 6),
                      Text(
                        offer.status.toUpperCase(),
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  DateFormat('MMM dd, yyyy').format(offer.createdAt),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.bloodtype,
                    color: AppColors.primary,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Blood Group: ${offer.bloodGroup}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        offer.city,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Hospital & details
            if (offer.hospital.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.local_hospital,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      offer.hospital,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            if (offer.details.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.notes,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      offer.details,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    offer.address,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),

            // Status context message
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: statusColor.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  Icon(
                    _getContextIcon(offer.status),
                    color: statusColor,
                    size: 18,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _getContextMessage(offer.status),
                      style: TextStyle(
                        fontSize: 12,
                        color: statusColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getContextIcon(String status) {
    switch (status) {
      case 'approved':
        return Icons.verified;
      case 'rejected':
        return Icons.info_outline;
      case 'assigned':
        return Icons.volunteer_activism;
      default:
        return Icons.hourglass_top;
    }
  }

  String _getContextMessage(String status) {
    switch (status) {
      case 'approved':
        if (offer.assignedToRequestId != null &&
            offer.assignedToRequestId!.isNotEmpty) {
          return 'The requestor has accepted your offer! Please coordinate with them for donation.';
        }
        return 'Your donation has been approved by admin. Please proceed to the hospital to donate.';
      case 'rejected':
        if (offer.assignedToRequestId != null &&
            offer.assignedToRequestId!.isNotEmpty) {
          return 'The requestor has declined your offer. Thank you for your willingness to help.';
        }
        return 'Your donation was not approved by admin. Contact the blood bank for details.';
      case 'assigned':
        return 'This donation has been assigned to a patient in need. Thank you!';
      default:
        return 'Awaiting approval. You will be notified once reviewed.';
    }
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
