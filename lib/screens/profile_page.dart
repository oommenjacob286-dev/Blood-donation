import 'package:flutter/material.dart';
import 'my_donations_page.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_theme.dart';
import '../utils/blood_group_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/donor_rank_badge.dart';
import '../widgets/heartbeat_loader.dart';
import '../widgets/countdown_widget.dart';
import 'leaderboard_page.dart';
import '../services/location_service.dart';

class ProfilePage extends StatefulWidget {
  final VoidCallback? onBack;

  const ProfilePage({super.key, this.onBack});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _locationService = LocationService();
  final _formKey = GlobalKey<FormState>();

  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  bool _isEditing = false;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  String? _selectedBloodGroup;
  bool _isAvailable = true;
  double? _latitude;
  double? _longitude;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final user = _authService.currentUser;
      if (user != null) {
        final data = await _firestoreService.getUserDocument(user.uid);
        setState(() {
          _userData = data;
          _nameController.text = data?['name'] ?? '';
          _phoneController.text = data?['phone'] ?? '';
          _cityController.text = data?['city'] ?? '';
          _stateController.text = data?['state'] ?? '';
          _selectedBloodGroup = data?['bloodGroup'];
          _isAvailable = data?['isAvailable'] ?? true;
          _latitude = data?['latitude']?.toDouble();
          _longitude = data?['longitude']?.toDouble();
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = _authService.currentUser;
      if (user != null) {
        await _firestoreService.updateUserDocument(
          uid: user.uid,
          data: {
            'name': _nameController.text.trim(),
            'phone': _phoneController.text.trim(),
            'city': _cityController.text.trim(),
            'state': _stateController.text.trim(),
            'bloodGroup': _selectedBloodGroup,
            'isAvailable': _isAvailable,
            'latitude': _latitude,
            'longitude': _longitude,
          },
        );

        await _loadUserData();
        setState(() => _isEditing = false);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 12),
                  Text('Profile updated successfully!'),
                ],
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: HeartbeatLoader(size: 60)));
    }

    final lastDonationDate = _userData?['lastDonationDate'] is Timestamp
        ? (_userData!['lastDonationDate'] as Timestamp).toDate()
        : (_userData?['lastDonationDate'] != null
              ? DateTime.parse(_userData!['lastDonationDate'])
              : null);
    final totalDonations = _userData?['totalDonations'] ?? 0;

    // Simplified streak: If they donated in the last 90 days, 1, else 0 (demo purposes)
    // Real logic would check history, but for this app we'll mock it based on totalDonations for now
    final streak = totalDonations > 0 ? (totalDonations % 3) + 1 : 0;

    return Scaffold(
      appBar: AppBar(
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onBack,
              )
            : null,
        title: const Text('My Profile'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => setState(() => _isEditing = true),
            )
          else
            TextButton(
              onPressed: _saveProfile,
              child: const Text(
                'Save',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await _authService.signOut();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Card
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: EdgeInsets.all(AppConstants.spacingXLarge),
              child: Column(
                children: [
                  // Profile Avatar
                  Container(
                    padding: EdgeInsets.all(AppConstants.spacingLarge),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.person,
                      size: 60,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(height: AppConstants.spacingMedium),

                  // Name & Email
                  Text(
                    _userData?['name'] ?? 'User',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: AppConstants.spacingSmall),
                  Text(
                    _userData?['email'] ?? '',
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  SizedBox(height: AppConstants.spacingMedium),

                  // Donor Rank Badge
                  DonorRankBadge(totalDonations: totalDonations, compact: true),
                ],
              ),
            ),

            Padding(
              padding: EdgeInsets.all(AppConstants.spacingLarge),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats Cards
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            icon: Icons.bloodtype,
                            title: 'Blood Group',
                            value: BloodGroupUtils.formatBloodGroup(
                              _userData?['bloodGroup'],
                            ),
                            color: AppColors.primary,
                          ),
                        ),
                        SizedBox(width: AppConstants.spacingMedium),
                        Expanded(
                          child: _StatCard(
                            icon: Icons.favorite,
                            title: 'Donations',
                            value: '$totalDonations',
                            color: AppColors.accent,
                          ),
                        ),
                        SizedBox(width: AppConstants.spacingMedium),
                        Expanded(
                          child: _StatCard(
                            icon: Icons.local_fire_department,
                            title: 'Streak',
                            value: '$streak days',
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppConstants.spacingMedium),

                    // Countdown & Eligibility
                    CountdownWidget(lastDonationDate: lastDonationDate),
                    SizedBox(height: AppConstants.spacingMedium),

                    // My Donations Navigation
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppConstants.borderRadiusMedium,
                        ),
                        side: BorderSide(color: AppColors.border),
                      ),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.history,
                            color: AppColors.primary,
                          ),
                        ),
                        title: const Text(
                          'My Donations',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Track your current and past donations',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const MyDonationsPage(),
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(height: AppConstants.spacingMedium),
                    // Leaderboard Navigation
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppConstants.borderRadiusMedium,
                        ),
                        side: BorderSide(color: AppColors.border),
                      ),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.leaderboard,
                            color: AppColors.warning,
                          ),
                        ),
                        title: const Text(
                          'Leaderboard',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text('See top donors in the community'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LeaderboardPage(),
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(height: AppConstants.spacingLarge),

                    // Profile Form
                    Text(
                      'Personal Information',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: AppConstants.spacingLarge),

                    // Blood Group Selector
                    Text(
                      'Blood Group',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    SizedBox(height: AppConstants.spacingSmall),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedBloodGroup,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: _isEditing
                            ? AppColors.cardBackground
                            : Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.borderRadiusMedium,
                          ),
                          borderSide: BorderSide(color: AppColors.border),
                        ),
                        prefixIcon: Icon(
                          Icons.bloodtype,
                          color: AppColors.primary,
                        ),
                      ),
                      items: BloodGroupUtils.bloodGroups.map((group) {
                        return DropdownMenuItem(
                          value: group,
                          child: Text(group),
                        );
                      }).toList(),
                      onChanged: _isEditing
                          ? (value) {
                              setState(() => _selectedBloodGroup = value);
                            }
                          : null,
                    ),
                    SizedBox(height: AppConstants.spacingMedium),

                    // Name
                    TextFormField(
                      controller: _nameController,
                      enabled: _isEditing,
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        filled: true,
                        fillColor: _isEditing
                            ? AppColors.cardBackground
                            : Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.borderRadiusMedium,
                          ),
                        ),
                        prefixIcon: Icon(
                          Icons.person,
                          color: AppColors.primary,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your name';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: AppConstants.spacingMedium),

                    // Phone
                    TextFormField(
                      controller: _phoneController,
                      enabled: _isEditing,
                      decoration: InputDecoration(
                        labelText: 'Phone',
                        filled: true,
                        fillColor: _isEditing
                            ? AppColors.cardBackground
                            : Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.borderRadiusMedium,
                          ),
                        ),
                        prefixIcon: Icon(Icons.phone, color: AppColors.primary),
                      ),
                    ),
                    SizedBox(height: AppConstants.spacingMedium),

                    // City
                    TextFormField(
                      controller: _cityController,
                      enabled: _isEditing,
                      decoration: InputDecoration(
                        labelText: 'City',
                        filled: true,
                        fillColor: _isEditing
                            ? AppColors.cardBackground
                            : Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.borderRadiusMedium,
                          ),
                        ),
                        prefixIcon: Icon(
                          Icons.location_city,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    SizedBox(height: AppConstants.spacingMedium),

                    // State
                    TextFormField(
                      controller: _stateController,
                      enabled: _isEditing,
                      decoration: InputDecoration(
                        labelText: 'State',
                        filled: true,
                        fillColor: _isEditing
                            ? AppColors.cardBackground
                            : Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.borderRadiusMedium,
                          ),
                        ),
                        prefixIcon: Icon(Icons.map, color: AppColors.primary),
                      ),
                    ),
                    SizedBox(height: AppConstants.spacingLarge),

                    // Availability Toggle
                    SwitchListTile(
                      title: const Text(
                        'Available for Donation',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text(
                        'Allow others to find and request you',
                      ),
                      value: _isAvailable,
                      onChanged: _isEditing
                          ? (val) => setState(() => _isAvailable = val)
                          : null,
                      activeColor: AppColors.success,
                    ),
                    SizedBox(height: AppConstants.spacingMedium),

                    // Location Picker
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppConstants.borderRadiusMedium,
                        ),
                        side: BorderSide(color: AppColors.border),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(
                          AppConstants.spacingMedium,
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: AppConstants.spacingMedium),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Smart Match Location',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        _latitude != null
                                            ? 'Coordinates set: ${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}'
                                            : 'Location not set. Enable for better matching.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_isEditing)
                                  IconButton(
                                    icon: const Icon(
                                      Icons.my_location,
                                      color: AppColors.primary,
                                    ),
                                    onPressed: _updateLocation,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateLocation() async {
    try {
      final position = await _locationService.getCurrentPosition();
      final address = await _locationService.getAddressFromLatLng(
        position.latitude,
        position.longitude,
      );

      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        if (address != null) {
          final parts = address.split(', ');
          if (parts.length >= 2) {
            _cityController.text = parts[0];
            _stateController.text = parts[1];
          }
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location updated successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    }
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppConstants.spacingLarge),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          SizedBox(height: AppConstants.spacingSmall),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
