import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/donation_offer_model.dart';
import '../utils/app_theme.dart';
import '../utils/blood_group_utils.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/health_tips_widget.dart';
import '../services/location_service.dart';
import '../services/nearby_hospital_service.dart';
import 'package:share_plus/share_plus.dart';

class SubmitDonationPage extends StatefulWidget {
  final String? requestId;
  final String? targetBloodGroup;

  const SubmitDonationPage({super.key, this.requestId, this.targetBloodGroup});

  @override
  State<SubmitDonationPage> createState() => _SubmitDonationPageState();
}

class _SubmitDonationPageState extends State<SubmitDonationPage> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _locationService = LocationService();
  final _nearbyHospitalService = NearbyHospitalService();

  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _phoneController = TextEditingController();
  final _detailsController = TextEditingController();
  final _hospitalSearchController = TextEditingController();

  String? _selectedBloodGroup;
  bool _isLoading = false;
  Map<String, dynamic>? _userData;

  // Hospital selector state
  String? _selectedHospitalName;
  List<NearbyHospital> _sortedHospitals = [];
  List<NearbyHospital> _filteredHospitals = [];
  bool _isLoadingLocation = true;
  bool _showHospitalList = true;
  Position? _userPosition;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadLocationAndSortHospitals();
  }

  Future<void> _loadUserData() async {
    final user = _authService.currentUser;
    if (user != null) {
      final data = await _firestoreService.getUserDocument(user.uid);
      if (mounted) {
        setState(() {
          _userData = data;
          _selectedBloodGroup = data?['bloodGroup'];
          _phoneController.text = data?['phone'] ?? '';
          _cityController.text = data?['city'] ?? '';
        });
      }
    }
  }

  Future<void> _loadLocationAndSortHospitals() async {
    try {
      final position = await _locationService.getCurrentPosition();
      _userPosition = position;

      // Auto-fill city from GPS if city not already set
      if (_cityController.text.isEmpty) {
        final address = await _locationService.getAddressFromLatLng(
          position.latitude,
          position.longitude,
        );
        if (address != null && mounted) {
          final parts = address.split(', ');
          if (parts.isNotEmpty) {
            _cityController.text = parts[0];
          }
        }
      }

      final hospitals = await _nearbyHospitalService.fetchNearbyHospitals(
        latitude: position.latitude,
        longitude: position.longitude,
        radiusKm: 50,
      );
      _sortedHospitals = hospitals;
    } catch (_) {
      _sortedHospitals = await _nearbyHospitalService.fetchNearbyHospitals(
        latitude: 10.8505, // Kerala centre fallback
        longitude: 76.2711,
        radiusKm: 400,
      );
    }
    if (mounted) {
      setState(() {
        _isLoadingLocation = false;
        _filteredHospitals = _sortedHospitals;
      });
    }
  }

  void _filterHospitals(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredHospitals = _sortedHospitals;
      } else {
        final q = query.toLowerCase();
        _filteredHospitals = _sortedHospitals
            .where(
              (h) =>
                  h.name.toLowerCase().contains(q) ||
                  h.city.toLowerCase().contains(q),
            )
            .toList();
      }
      _showHospitalList = true;
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _detailsController.dispose();
    _hospitalSearchController.dispose();
    super.dispose();
  }

  Future<void> _submitOffer() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = _authService.currentUser;
      if (user == null) throw 'User not logged in';

      if (_selectedBloodGroup == null) {
        throw 'Please set your blood group in your profile first.';
      }

      // Compatibility Check
      if (widget.targetBloodGroup != null) {
        final isCompatible = BloodGroupUtils.canDonate(
          _selectedBloodGroup!,
          widget.targetBloodGroup!,
        );

        if (!isCompatible) {
          throw 'Incompatible Blood Group. ${_selectedBloodGroup} cannot donate to ${widget.targetBloodGroup}.';
        }
      }

      final offer = DonationOffer(
        id: '',
        donorId: user.uid,
        donorName: _userData?['name'] ?? 'Unknown',
        bloodGroup: _selectedBloodGroup!,
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        city: _cityController.text.trim(),
        hospital: _selectedHospitalName ?? '',
        details: _detailsController.text.trim(),
        assignedToRequestId: widget.requestId,
        createdAt: DateTime.now(),
      );

      await _firestoreService.submitDonationOffer(offer);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Expanded(
                  child: Text('Donation offer submitted for admin approval!'),
                ),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );

        // Social Share Dialog (optional, catch errors if not supported)
        try {
          final shareText =
              'I just offered to donate blood (${_selectedBloodGroup}) on LifeSaver! Join me in saving lives. #BloodDonation #LifeSaver';
          await Share.share(shareText);
        } catch (e) {
          debugPrint('Sharing not supported or failed: $e');
        }

        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donate Blood'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppConstants.spacingLarge),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Health Tips
              const HealthTipsWidget(),
              SizedBox(height: AppConstants.spacingXLarge),
              // Info Banner
              Container(
                padding: EdgeInsets.all(AppConstants.spacingMedium),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusMedium,
                  ),
                  border: Border.all(
                    color: AppColors.info.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      widget.requestId != null
                          ? Icons.priority_high
                          : Icons.volunteer_activism,
                      color: AppColors.info,
                    ),
                    SizedBox(width: AppConstants.spacingMedium),
                    Expanded(
                      child: Text(
                        widget.requestId != null
                            ? 'You are offering to donate for a specific request. Your info will be shared with the admin for matching.'
                            : 'Your offer will be sent to the admin for approval. Once approved, it can be assigned to a patient.',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: AppConstants.spacingXLarge),

              // Blood Group (Read-only from Profile)
              InkWell(
                onTap: () {
                  if (_userData?['bloodGroup'] == null) {
                    Navigator.pushNamed(context, '/profile');
                  }
                },
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Your Blood Group',
                    filled: true,
                    fillColor: AppColors.cardBackground,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppConstants.borderRadiusMedium,
                      ),
                    ),
                    prefixIcon: Icon(Icons.bloodtype, color: AppColors.primary),
                    suffixIcon: _userData?['bloodGroup'] == null
                        ? const Icon(Icons.arrow_forward_ios, size: 16)
                        : const Icon(Icons.lock_outline, color: Colors.grey),
                    helperText: _userData?['bloodGroup'] == null
                        ? 'Tap to set your blood group in Profile'
                        : 'Fetched from your profile',
                  ),
                  child: Text(
                    _selectedBloodGroup ?? 'Not Set',
                    style: TextStyle(
                      color: _selectedBloodGroup == null
                          ? Colors.grey
                          : Colors.black87,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),

              SizedBox(height: AppConstants.spacingMedium),

              // Phone
              CustomTextField(
                controller: _phoneController,
                label: 'Phone Number',
                hint: 'Enter contact phone',
                prefixIcon: Icons.phone,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required';
                  return null;
                },
              ),
              SizedBox(height: AppConstants.spacingLarge),

              // ── Hospital Selector ──
              Text(
                'Donation Hospital',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              _buildHospitalSelector(),

              SizedBox(height: AppConstants.spacingMedium),

              // City (auto-filled from selected hospital)
              CustomTextField(
                controller: _cityController,
                label: 'City',
                hint: 'Auto-filled when you pick a hospital',
                prefixIcon: Icons.location_city,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required';
                  return null;
                },
              ),
              SizedBox(height: AppConstants.spacingMedium),

              // Address
              CustomTextField(
                controller: _addressController,
                label: 'Full Address',
                hint: 'Enter where you can donate (e.g., Home/Office)',
                prefixIcon: Icons.home,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required';
                  return null;
                },
              ),
              SizedBox(height: AppConstants.spacingMedium),

              // Details
              CustomTextField(
                controller: _detailsController,
                label: 'Additional Details',
                hint: 'Preferred time, availability, etc.',
                prefixIcon: Icons.note,
                maxLines: 3,
              ),
              SizedBox(height: AppConstants.spacingXLarge),

              // Submit Button
              CustomButton(
                text: 'Submit Donation',
                onPressed: _submitOffer,
                isLoading: _isLoading,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHospitalSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_selectedHospitalName != null)
          // ── Selected hospital chip ──
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusMedium,
              ),
              border: Border.all(color: AppColors.primary),
            ),
            child: Row(
              children: [
                Icon(Icons.local_hospital, color: AppColors.primary, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _selectedHospitalName!,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    setState(() {
                      _selectedHospitalName = null;
                      _hospitalSearchController.clear();
                      _filteredHospitals = _sortedHospitals;
                      _showHospitalList = true;
                    });
                  },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          )
        else ...[
          // ── Search field ──
          TextFormField(
            controller: _hospitalSearchController,
            decoration: InputDecoration(
              labelText: 'Search Hospital',
              hintText: 'Type to search or pick from below',
              filled: true,
              fillColor: AppColors.cardBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusMedium,
                ),
              ),
              prefixIcon: Icon(Icons.search, color: AppColors.primary),
              suffixIcon: _isLoadingLocation
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : (_userPosition != null
                        ? Tooltip(
                            message: 'Sorted by distance from your location',
                            child: Icon(
                              Icons.my_location,
                              color: AppColors.success,
                            ),
                          )
                        : null),
            ),
            onChanged: _filterHospitals,
            validator: (_) {
              if (_selectedHospitalName == null) {
                return 'Please select a hospital';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),

          // ── Hospital list ──
          if (_isLoadingLocation)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 8),
                    Text(
                      'Finding nearby hospitals...',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            )
          else if (_showHospitalList)
            Container(
              constraints: const BoxConstraints(maxHeight: 200),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusMedium,
                ),
                border: Border.all(color: AppColors.border),
              ),
              child: _filteredHospitals.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No hospitals found',
                        style: TextStyle(color: AppColors.textHint),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: _filteredHospitals.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = _filteredHospitals[index];
                        final isNearby =
                            item.distanceKm != null && item.distanceKm! < 20;
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            Icons.local_hospital,
                            color: isNearby
                                ? AppColors.success
                                : AppColors.textHint,
                            size: 20,
                          ),
                          title: Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            item.distanceKm != null
                                ? '${item.city.isNotEmpty ? item.city + " • " : ""}${item.distanceKm!.toStringAsFixed(1)} km away'
                                : item.city,
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: isNearby
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.success.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'NEARBY',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.success,
                                    ),
                                  ),
                                )
                              : null,
                          onTap: () {
                            setState(() {
                              _selectedHospitalName = item.name;
                              if (item.city.isNotEmpty) {
                                _cityController.text = item.city;
                              }
                              _showHospitalList = false;
                              _hospitalSearchController.clear();
                            });
                          },
                        );
                      },
                    ),
            ),
        ],
      ],
    );
  }
}
