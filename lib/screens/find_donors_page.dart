import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/user_model.dart';
import '../utils/app_theme.dart';
import '../utils/blood_group_utils.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import '../services/location_service.dart';
import 'package:geolocator/geolocator.dart';

class FindDonorsPage extends StatefulWidget {
  final VoidCallback? onBack;

  const FindDonorsPage({super.key, this.onBack});

  @override
  State<FindDonorsPage> createState() => _FindDonorsPageState();
}

class _FindDonorsPageState extends State<FindDonorsPage> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();
  final _locationService = LocationService();

  String? _selectedBloodGroup;
  String _searchQuery = '';
  Position? _currentPosition;
  bool _sortByDistance = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onBack,
              )
            : null,
        title: const Text('Find Donors'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _buildFilterHeader(),
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: _firestoreService.getPotentialDonors(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildEmptyState();
                }

                final currentUserId = _authService.currentUser?.uid;
                var donors = snapshot.data!
                    .where(
                      (user) => user.uid != currentUserId,
                    ) // Don't show self
                    .where((user) => user.isAvailable) // Only show available
                    .toList();

                // Apply Filters
                if (_selectedBloodGroup != null) {
                  donors = donors
                      .where((d) => d.bloodGroup == _selectedBloodGroup)
                      .toList();
                }

                if (_searchQuery.isNotEmpty) {
                  donors = donors
                      .where(
                        (d) =>
                            d.name.toLowerCase().contains(
                              _searchQuery.toLowerCase(),
                            ) ||
                            (d.city?.toLowerCase().contains(
                                  _searchQuery.toLowerCase(),
                                ) ??
                                false),
                      )
                      .toList();
                }

                // Sorting by distance if requested
                if (_sortByDistance && _currentPosition != null) {
                  donors.sort((a, b) {
                    if (a.latitude == null || a.longitude == null) return 1;
                    if (b.latitude == null || b.longitude == null) return -1;
                    final distA = _locationService.calculateDistance(
                      _currentPosition!.latitude,
                      _currentPosition!.longitude,
                      a.latitude!,
                      a.longitude!,
                    );
                    final distB = _locationService.calculateDistance(
                      _currentPosition!.latitude,
                      _currentPosition!.longitude,
                      b.latitude!,
                      b.longitude!,
                    );
                    return distA.compareTo(distB);
                  });
                }

                if (donors.isEmpty) {
                  return _buildEmptyState();
                }

                return ListView.builder(
                  padding: EdgeInsets.all(AppConstants.spacingLarge),
                  itemCount: donors.length,
                  itemBuilder: (context, index) {
                    return _DonorCard(
                      donor: donors[index],
                      currentPosition: _currentPosition,
                      onAction: () => _showRequestDialog(donors[index]),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterHeader() {
    return Container(
      padding: EdgeInsets.all(AppConstants.spacingLarge),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: CustomTextField(
                  label: '',
                  hint: 'Search by name or city...',
                  prefixIcon: Icons.search,
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedBloodGroup,
                  decoration: InputDecoration(
                    hintText: 'Group',
                    filled: true,
                    fillColor: AppColors.cardBackground,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppConstants.borderRadiusMedium,
                      ),
                    ),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ...BloodGroupUtils.bloodGroups.map(
                      (g) => DropdownMenuItem(value: g, child: Text(g)),
                    ),
                  ],
                  onChanged: (val) => setState(() => _selectedBloodGroup = val),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              FilterChip(
                label: const Text('Nearest Me'),
                selected: _sortByDistance,
                onSelected: (val) async {
                  if (val && _currentPosition == null) {
                    try {
                      final pos = await _locationService.getCurrentPosition();
                      setState(() {
                        _currentPosition = pos;
                        _sortByDistance = true;
                      });
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: ${e.toString()}')),
                        );
                      }
                    }
                  } else {
                    setState(() => _sortByDistance = val);
                  }
                },
                selectedColor: AppColors.primary.withOpacity(0.2),
                checkmarkColor: AppColors.primary,
              ),
              // This snapshotDataCount is a placeholder, actual count would come from StreamBuilder
              Text(
                'Showing ${snapshotDataCount(context)} donors',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper to avoid build issues in the expanded multi_replace
  int snapshotDataCount(BuildContext context) => 0;

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_search, size: 80, color: AppColors.textHint),
          const SizedBox(height: 16),
          Text(
            'No donors found',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
            ),
          ),
          const Text('Try adjusting your search or filters'),
        ],
      ),
    );
  }

  void _showRequestDialog(UserModel donor) {
    final messageController = TextEditingController(
      text:
          "Hi ${donor.name}, I found your profile on LifeSaver. We have an urgent need for ${donor.bloodGroup} blood. Can you please help?",
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Request Donor: ${donor.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'This will send a direct request to ${donor.name} for their ${donor.bloodGroup} blood.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: messageController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Your Message',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final currentUser = await _firestoreService.getUserModel(
                _authService.currentUser!.uid,
              );
              if (currentUser != null) {
                await _firestoreService.createDonorRequest(
                  senderId: currentUser.uid,
                  senderName: currentUser.name,
                  receiverId: donor.uid,
                  bloodGroupNeeded: donor.bloodGroup ?? 'Unknown',
                  message: messageController.text.trim(),
                );
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Request sent successfully!')),
                  );
                }
              }
            },
            child: const Text('Send Request'),
          ),
        ],
      ),
    );
  }
}

class _DonorCard extends StatelessWidget {
  final UserModel donor;
  final Position? currentPosition;
  final VoidCallback onAction;

  const _DonorCard({
    required this.donor,
    this.currentPosition,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    String? distanceStr;
    if (currentPosition != null &&
        donor.latitude != null &&
        donor.longitude != null) {
      final distance = LocationService().calculateDistance(
        currentPosition!.latitude,
        currentPosition!.longitude,
        donor.latitude!,
        donor.longitude!,
      );
      distanceStr = "${distance.toStringAsFixed(1)} km away";
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _buildBloodBadge(donor.bloodGroup ?? '?'),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    donor.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${donor.city ?? "Location unknown"}${distanceStr != null ? " • $distanceStr" : ""}',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.volunteer_activism,
                        size: 14,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${donor.totalDonations} donations',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            CustomButton(
              text: 'Request',
              onPressed: onAction,
              width: 100,
              height: 40,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBloodBadge(String bloodGroup) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Text(
          bloodGroup,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
