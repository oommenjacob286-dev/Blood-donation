import 'package:flutter/material.dart';
import '../models/blood_request_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../services/location_service.dart';
import '../utils/app_theme.dart';
import '../utils/blood_compatibility.dart';

class MatchingDonorsPage extends StatefulWidget {
  final BloodRequest request;

  const MatchingDonorsPage({super.key, required this.request});

  @override
  State<MatchingDonorsPage> createState() => _MatchingDonorsPageState();
}

class _MatchingDonorsPageState extends State<MatchingDonorsPage> {
  final _firestoreService = FirestoreService();
  final _locationService = LocationService();
  bool _isNotifying = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Match Results'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<UserModel>>(
        stream: _firestoreService.getPotentialDonors(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allDonors = snapshot.data ?? [];

          // Filter by compatibility and distance
          final matchingDonors = allDonors.where((donor) {
            if (donor.bloodGroup == null) return false;
            final works = BloodCompatibility.isCompatible(
              donor.bloodGroup!,
              widget.request.bloodGroup,
            );
            return works && donor.isAvailable;
          }).toList();

          // Sort by distance if request has coordinates
          if (widget.request.latitude != null &&
              widget.request.longitude != null) {
            matchingDonors.sort((a, b) {
              if (a.latitude == null || a.longitude == null) return 1;
              if (b.latitude == null || b.longitude == null) return -1;

              final distA = _locationService.calculateDistance(
                widget.request.latitude!,
                widget.request.longitude!,
                a.latitude!,
                a.longitude!,
              );
              final distB = _locationService.calculateDistance(
                widget.request.latitude!,
                widget.request.longitude!,
                b.latitude!,
                b.longitude!,
              );
              return distA.compareTo(distB);
            });
          }

          if (matchingDonors.isEmpty) {
            return _buildNoMatches();
          }

          return Column(
            children: [
              _buildSuccessHeader(),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: matchingDonors.length,
                  itemBuilder: (context, index) {
                    return _DonorMatchCard(
                      donor: matchingDonors[index],
                      request: widget.request,
                    );
                  },
                ),
              ),
              _buildActionFooter(context, matchingDonors),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSuccessHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(color: AppColors.success.withValues(alpha: 0.2)),
        ),
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle, color: AppColors.success, size: 48),
          const SizedBox(height: 12),
          const Text(
            'Request Created Successfully!',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'We found potential donors who can help.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildNoMatches() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 64, color: AppColors.textHint),
          const SizedBox(height: 16),
          const Text(
            'No direct matches found nearby',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Don\'t worry, we\'ve shared your request on the public feed.',
          ),
        ],
      ),
    );
  }

  Widget _buildActionFooter(
    BuildContext context,
    List<UserModel> matchingDonors,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Back to Home'),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: _isNotifying ? null : () => _notifyAll(matchingDonors),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isNotifying
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Notify All Nearby'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _notifyAll(List<UserModel> donors) async {
    setState(() => _isNotifying = true);

    try {
      int successCount = 0;
      for (final donor in donors) {
        try {
          await _firestoreService.createNotification(
            userId: donor.uid,
            title: '🔴 Urgent Blood Request',
            body:
                'A patient nearby needs ${widget.request.bloodGroup} blood. Can you help?',
            type: 'blood_request',
            referenceId: widget.request.requestId,
          );
          successCount++;
        } catch (e) {
          debugPrint('Failed to notify donor ${donor.uid}: $e');
        }
      }

      if (mounted) {
        setState(() => _isNotifying = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Notifications sent to $successCount matching donors!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isNotifying = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to send some notifications'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}

class _DonorMatchCard extends StatelessWidget {
  final UserModel donor;
  final BloodRequest request;

  const _DonorMatchCard({required this.donor, required this.request});

  @override
  Widget build(BuildContext context) {
    String? distanceStr;
    if (request.latitude != null &&
        request.longitude != null &&
        donor.latitude != null &&
        donor.longitude != null) {
      final dist = LocationService().calculateDistance(
        request.latitude!,
        request.longitude!,
        donor.latitude!,
        donor.longitude!,
      );
      distanceStr = "${dist.toStringAsFixed(1)} km away";
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  donor.bloodGroup ?? '?',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    donor.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    distanceStr ?? 'Location not shared',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () async {
                try {
                  await FirestoreService().createNotification(
                    userId: donor.uid,
                    title: '🔴 Urgent Blood Request',
                    body:
                        'A patient nearby needs ${request.bloodGroup} blood. Can you help?',
                    type: 'blood_request',
                    referenceId: request.requestId,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Notification sent to ${donor.name}'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to notify ${donor.name}'),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.send_rounded, color: AppColors.primary),
              tooltip: 'Notify Donor',
            ),
          ],
        ),
      ),
    );
  }
}
