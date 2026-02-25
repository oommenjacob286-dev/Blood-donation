import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/blood_request_model.dart';
import '../utils/app_theme.dart';
import '../utils/blood_group_utils.dart';
import '../widgets/custom_button.dart';
import '../services/location_service.dart';
import '../services/nearby_hospital_service.dart';

class CreateRequestPage extends StatefulWidget {
  const CreateRequestPage({super.key});

  @override
  State<CreateRequestPage> createState() => _CreateRequestPageState();
}

class _CreateRequestPageState extends State<CreateRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _locationService = LocationService();

  final _patientNameController = TextEditingController();
  final _hospitalSearchController = TextEditingController();
  final _cityController = TextEditingController();
  final _contactController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _selectedBloodGroup;
  int _unitsNeeded = 1;
  String _selectedUrgency = 'medium';
  bool _isLoading = false;
  bool _isEmergency = false;
  double? _latitude;
  double? _longitude;

  // Hospital selector state
  String? _selectedHospitalName;
  List<NearbyHospital> _sortedHospitals = [];
  List<NearbyHospital> _filteredHospitals = [];
  bool _isLoadingLocation = true;
  bool _showHospitalList = true;
  Position? _userPosition;
  final _nearbyHospitalService = NearbyHospitalService();

  @override
  void initState() {
    super.initState();
    _loadLocationAndSortHospitals();
  }

  Future<void> _loadLocationAndSortHospitals() async {
    try {
      final position = await _locationService.getCurrentPosition();
      _userPosition = position;
      _latitude = position.latitude;
      _longitude = position.longitude;

      // Fill city from GPS
      final address = await _locationService.getAddressFromLatLng(
        position.latitude,
        position.longitude,
      );
      if (address != null) {
        final parts = address.split(', ');
        if (parts.isNotEmpty) {
          _cityController.text = parts[0];
        }
      }

      // Fetch ALL real hospitals nearby via OpenStreetMap
      final hospitals = await _nearbyHospitalService.fetchNearbyHospitals(
        latitude: position.latitude,
        longitude: position.longitude,
        radiusKm: 50,
      );
      _sortedHospitals = hospitals;
    } catch (_) {
      // If location fails entirely, show local database unsorted
      _sortedHospitals = await _nearbyHospitalService.fetchNearbyHospitals(
        latitude: 10.8505, // Kerala center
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
    _patientNameController.dispose();
    _hospitalSearchController.dispose();
    _cityController.dispose();
    _contactController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _createRequest() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = _authService.currentUser;
      if (user == null) throw 'User not logged in';

      final userData = await _firestoreService.getUserDocument(user.uid);

      final request = BloodRequest(
        requestId: '',
        createdBy: user.uid,
        createdByName: userData?['name'] ?? 'Unknown',
        createdAt: DateTime.now(),
        patientName: _patientNameController.text.trim(),
        bloodGroup: _selectedBloodGroup!,
        unitsNeeded: _unitsNeeded,
        hospital:
            _selectedHospitalName ?? _hospitalSearchController.text.trim(),
        city: _cityController.text.trim(),
        state: 'Kerala',
        contactPhone: _contactController.text.trim(),
        urgency: _selectedUrgency,
        description: _descriptionController.text.trim(),
        latitude: _latitude,
        longitude: _longitude,
        isEmergency: _isEmergency,
      );

      await _firestoreService.createBloodRequest(request);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Blood request created successfully!'),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );

        // Navigate back to Home instead of Smart Match
        Navigator.pop(context);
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
        title: const Text('Create Blood Request'),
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
                    Icon(Icons.info_outline, color: AppColors.info),
                    SizedBox(width: AppConstants.spacingMedium),
                    const Expanded(
                      child: Text(
                        'Create a blood request to connect with donors in your area.',
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: AppConstants.spacingXLarge),

              // Patient Name
              TextFormField(
                controller: _patientNameController,
                decoration: InputDecoration(
                  labelText: 'Patient Name',
                  filled: true,
                  fillColor: AppColors.cardBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      AppConstants.borderRadiusMedium,
                    ),
                  ),
                  prefixIcon: Icon(Icons.person, color: AppColors.primary),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required';
                  return null;
                },
              ),
              SizedBox(height: AppConstants.spacingMedium),

              // Blood Group
              DropdownButtonFormField<String>(
                initialValue: _selectedBloodGroup,
                decoration: InputDecoration(
                  labelText: 'Blood Group Needed',
                  filled: true,
                  fillColor: AppColors.cardBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      AppConstants.borderRadiusMedium,
                    ),
                  ),
                  prefixIcon: Icon(Icons.bloodtype, color: AppColors.primary),
                ),
                items: BloodGroupUtils.bloodGroups.map((group) {
                  return DropdownMenuItem(value: group, child: Text(group));
                }).toList(),
                onChanged: (value) {
                  setState(() => _selectedBloodGroup = value);
                },
                validator: (value) {
                  if (value == null) return 'Please select blood group';
                  return null;
                },
              ),
              SizedBox(height: AppConstants.spacingMedium),

              // Units Needed
              Text(
                'Units Needed',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              SizedBox(height: AppConstants.spacingSmall),
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      if (_unitsNeeded > 1) setState(() => _unitsNeeded--);
                    },
                    icon: const Icon(Icons.remove_circle_outline),
                    color: AppColors.primary,
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppConstants.spacingXLarge,
                      vertical: AppConstants.spacingMedium,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(
                        AppConstants.borderRadiusMedium,
                      ),
                    ),
                    child: Text(
                      '$_unitsNeeded',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      if (_unitsNeeded < 10) setState(() => _unitsNeeded++);
                    },
                    icon: const Icon(Icons.add_circle_outline),
                    color: AppColors.primary,
                  ),
                ],
              ),
              SizedBox(height: AppConstants.spacingMedium),

              // Urgency
              Text(
                'Urgency Level',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              SizedBox(height: AppConstants.spacingSmall),
              Wrap(
                spacing: 8,
                children: [
                  _UrgencyChip(
                    label: 'Low',
                    value: 'low',
                    selected: _selectedUrgency == 'low',
                    onSelected: () => setState(() => _selectedUrgency = 'low'),
                  ),
                  _UrgencyChip(
                    label: 'Medium',
                    value: 'medium',
                    selected: _selectedUrgency == 'medium',
                    onSelected: () =>
                        setState(() => _selectedUrgency = 'medium'),
                  ),
                  _UrgencyChip(
                    label: 'High',
                    value: 'high',
                    selected: _selectedUrgency == 'high',
                    onSelected: () => setState(() => _selectedUrgency = 'high'),
                  ),
                  _UrgencyChip(
                    label: 'Critical',
                    value: 'critical',
                    selected: _selectedUrgency == 'critical',
                    onSelected: () =>
                        setState(() => _selectedUrgency = 'critical'),
                  ),
                ],
              ),
              SizedBox(height: AppConstants.spacingMedium),

              // Hospital Selector
              _buildHospitalSelector(),
              SizedBox(height: AppConstants.spacingMedium),

              // City
              TextFormField(
                controller: _cityController,
                decoration: InputDecoration(
                  labelText: 'City',
                  filled: true,
                  fillColor: AppColors.cardBackground,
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
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required';
                  return null;
                },
              ),
              SizedBox(height: AppConstants.spacingMedium),

              // Contact Phone
              TextFormField(
                controller: _contactController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Contact Phone',
                  filled: true,
                  fillColor: AppColors.cardBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      AppConstants.borderRadiusMedium,
                    ),
                  ),
                  prefixIcon: Icon(Icons.phone, color: AppColors.primary),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required';
                  return null;
                },
              ),
              SizedBox(height: AppConstants.spacingMedium),

              // Description
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Additional Details (Optional)',
                  filled: true,
                  fillColor: AppColors.cardBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      AppConstants.borderRadiusMedium,
                    ),
                  ),
                  alignLabelWithHint: true,
                ),
              ),
              SizedBox(height: AppConstants.spacingMedium),

              // Emergency Mode Toggle
              Container(
                decoration: BoxDecoration(
                  color: _isEmergency
                      ? Colors.red.withValues(alpha: 0.1)
                      : AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusMedium,
                  ),
                  border: Border.all(
                    color: _isEmergency ? Colors.red : AppColors.border,
                    width: _isEmergency ? 2 : 1,
                  ),
                ),
                child: SwitchListTile(
                  title: const Text(
                    '⚠️ EMERGENCY MODE',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  subtitle: const Text(
                    'Priority notifications & high visibility',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _isEmergency,
                  onChanged: (val) => setState(() => _isEmergency = val),
                  activeColor: Colors.red,
                ),
              ),
              SizedBox(height: AppConstants.spacingMedium),

              SizedBox(height: AppConstants.spacingXLarge),

              // Submit Button
              CustomButton(
                text: 'Create Request',
                onPressed: _createRequest,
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
        // Selected hospital display or search field
        if (_selectedHospitalName != null)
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
              if (_selectedHospitalName == null)
                return 'Please select a hospital';
              return null;
            },
          ),
          const SizedBox(height: 8),
          // Hospital list — always visible when no hospital selected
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
                              _cityController.text = item.city;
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

class _UrgencyChip extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onSelected;

  const _UrgencyChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final color = BloodGroupUtils.getUrgencyColor(value);

    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: color.withValues(alpha: 0.2),
      checkmarkColor: color,
      labelStyle: TextStyle(
        color: selected ? color : AppColors.textSecondary,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
      side: BorderSide(color: selected ? color : AppColors.border),
    );
  }
}
