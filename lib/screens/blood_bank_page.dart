import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/location_service.dart';
import '../models/donation_offer_model.dart';
import '../services/nearby_hospital_service.dart';
import '../utils/app_theme.dart';

class BloodBankPage extends StatefulWidget {
  final VoidCallback? onBack;

  const BloodBankPage({super.key, this.onBack});

  @override
  State<BloodBankPage> createState() => _BloodBankPageState();
}

class _BloodBankPageState extends State<BloodBankPage> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  static const _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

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
        title: const Text('Blood Bank'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<Map<String, int>>(
        stream: _firestoreService.getBloodInventory(),
        builder: (context, snapshot) {
          final inventory = snapshot.data ?? {};

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.spacingLarge),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Register Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _showDonationRegistration(context),
                    icon: const Icon(Icons.volunteer_activism, size: 20),
                    label: const Text('Register to Donate'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Inventory Grid
                if (!snapshot.hasData)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else
                  _buildInventoryGrid(inventory),

                const SizedBox(height: 32),

                // My registrations
                _buildMyRegistrations(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInventoryGrid(Map<String, int> inventory) {
    return GridView.count(
      crossAxisCount: MediaQuery.of(context).size.width > 900 ? 4 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.3,
      children: _bloodGroups.map((bg) {
        final units = inventory[bg] ?? 0;
        final stockLevel = _getStockLevel(units);
        return _InventoryCard(
          bloodGroup: bg,
          units: units,
          stockLevel: stockLevel,
        );
      }).toList(),
    );
  }

  String _getStockLevel(int units) {
    if (units == 0) return 'empty';
    if (units < 3) return 'low';
    if (units < 8) return 'medium';
    return 'good';
  }

  Widget _buildMyRegistrations() {
    final userId = _authService.currentUser?.uid;
    if (userId == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'My Donation Registrations',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        StreamBuilder<List<DonationOffer>>(
          stream: _firestoreService.getDonationOffers(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final myOffers = snapshot.data!
                .where((o) => o.donorId == userId)
                .toList();
            if (myOffers.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.bloodtype_outlined,
                          size: 48,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No registrations yet',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Register to donate and help save lives!',
                          style: TextStyle(color: AppColors.textHint),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return Card(
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: myOffers.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final offer = myOffers[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      child: Text(
                        offer.bloodGroup,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    title: Text(
                      offer.hospital.isNotEmpty
                          ? offer.hospital
                          : 'Blood Donation',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${offer.bloodGroup} • ${offer.createdAt.toString().split(' ')[0]}',
                    ),
                    trailing: _buildStatusChip(offer.status),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatusChip(String status) {
    final color = status == 'approved'
        ? AppColors.success
        : status == 'rejected'
        ? AppColors.error
        : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _showDonationRegistration(BuildContext context) async {
    final user = _authService.currentUser;
    if (user == null) return;

    final userData = await _firestoreService.getUserDocument(user.uid);
    final userBloodGroup = userData?['bloodGroup'] as String?;

    if (!mounted) return;

    if (userBloodGroup == null || userBloodGroup.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please set your blood group in your profile first.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _DonationRegistrationSheet(
        bloodGroup: userBloodGroup,
        userName: userData?['name'] ?? 'User',
        userPhone: userData?['phone'] ?? '',
        userCity: userData?['city'] ?? '',
        onSubmit: (hospital, name, phone, notes) async {
          try {
            await _firestoreService.submitDonationOffer(
              DonationOffer(
                id: '',
                donorId: user.uid,
                donorName: name,
                bloodGroup: userBloodGroup,
                phone: phone,
                address: '',
                city: userData?['city'] ?? '',
                hospital: hospital,
                details: notes,
                createdAt: DateTime.now(),
              ),
            );
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Registration submitted! Awaiting admin approval. 🩸',
                  ),
                  backgroundColor: AppColors.success,
                ),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Failed to register: $e'),
                  backgroundColor: AppColors.error,
                ),
              );
            }
          }
        },
      ),
    );
  }
}

// --- Inventory Card Widget ---
class _InventoryCard extends StatelessWidget {
  final String bloodGroup;
  final int units;
  final String stockLevel;

  const _InventoryCard({
    required this.bloodGroup,
    required this.units,
    required this.stockLevel,
  });

  @override
  Widget build(BuildContext context) {
    final color = _stockColor;
    final isLow = stockLevel == 'empty' || stockLevel == 'low';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isLow
            ? const BorderSide(color: Colors.red, width: 2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              bloodGroup,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$units unit${units == 1 ? '' : 's'}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _stockLabel,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color get _stockColor {
    switch (stockLevel) {
      case 'empty':
        return Colors.red;
      case 'low':
        return Colors.orange;
      case 'medium':
        return Colors.amber.shade700;
      case 'good':
        return Colors.green;
      default:
        return AppColors.textSecondary;
    }
  }

  String get _stockLabel {
    switch (stockLevel) {
      case 'empty':
        return '⚠️ EMPTY';
      case 'low':
        return '⚠️ LOW';
      case 'medium':
        return 'MODERATE';
      case 'good':
        return '✅ GOOD';
      default:
        return 'UNKNOWN';
    }
  }
}

// --- Donation Registration Bottom Sheet ---
class _DonationRegistrationSheet extends StatefulWidget {
  final String bloodGroup;
  final String userName;
  final String userPhone;
  final String userCity;
  final Future<void> Function(
    String hospital,
    String name,
    String phone,
    String notes,
  )
  onSubmit;

  const _DonationRegistrationSheet({
    required this.bloodGroup,
    required this.userName,
    required this.userPhone,
    required this.userCity,
    required this.onSubmit,
  });

  @override
  State<_DonationRegistrationSheet> createState() =>
      _DonationRegistrationSheetState();
}

class _DonationRegistrationSheetState
    extends State<_DonationRegistrationSheet> {
  final _formKey = GlobalKey<FormState>();
  final _locationService = LocationService();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _notesController;
  late final TextEditingController _hospitalSearchController;

  String? _selectedHospital;
  bool _isSubmitting = false;
  bool _isLoadingLocation = true;
  Position? _userPosition;
  List<NearbyHospital> _sortedHospitals = [];
  List<NearbyHospital> _filteredHospitals = [];
  bool _showHospitalList = false;
  final _nearbyHospitalService = NearbyHospitalService();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.userName);
    _phoneController = TextEditingController(text: widget.userPhone);
    _notesController = TextEditingController();
    _hospitalSearchController = TextEditingController();
    _loadLocationAndSortHospitals();
  }

  Future<void> _loadLocationAndSortHospitals() async {
    try {
      final position = await _locationService.getCurrentPosition();
      _userPosition = position;

      _sortedHospitals = await _nearbyHospitalService.fetchNearbyHospitals(
        latitude: position.latitude,
        longitude: position.longitude,
        radiusKm: 50,
      );
    } catch (_) {
      // Location not available — use OSM with India center fallback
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
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    _hospitalSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.volunteer_activism,
                      size: 28,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Donation Registration',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Blood Group: ${widget.bloodGroup}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Hospital search field
              TextFormField(
                controller: _hospitalSearchController,
                decoration: InputDecoration(
                  labelText: 'Search Hospital *',
                  hintText: _isLoadingLocation
                      ? 'Getting your location...'
                      : 'Search by name or city',
                  prefixIcon: const Icon(Icons.local_hospital),
                  suffixIcon: _isLoadingLocation
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : _selectedHospital != null
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              _selectedHospital = null;
                              _hospitalSearchController.clear();
                              _filteredHospitals = _sortedHospitals;
                              _showHospitalList = true;
                            });
                          },
                        )
                      : _userPosition != null
                      ? const Icon(
                          Icons.my_location,
                          color: AppColors.success,
                          size: 20,
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: _filterHospitals,
                onTap: () {
                  if (_selectedHospital == null) {
                    setState(() => _showHospitalList = true);
                  }
                },
                validator: (_) => _selectedHospital == null
                    ? 'Please select a hospital'
                    : null,
                readOnly: _selectedHospital != null,
              ),

              // Hospital results list
              if (_showHospitalList && _selectedHospital == null)
                Container(
                  constraints: const BoxConstraints(maxHeight: 200),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.white,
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
                            return ListTile(
                              dense: true,
                              leading: Icon(
                                Icons.local_hospital,
                                color:
                                    item.distanceKm != null &&
                                        item.distanceKm! < 20
                                    ? AppColors.success
                                    : AppColors.textSecondary,
                                size: 20,
                              ),
                              title: Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                item.distanceKm != null
                                    ? '${item.city.isNotEmpty ? item.city + " • " : ""}${item.distanceKm!.toStringAsFixed(1)} km away'
                                    : item.city,
                                style: TextStyle(
                                  fontSize: 12,
                                  color:
                                      item.distanceKm != null &&
                                          item.distanceKm! < 20
                                      ? AppColors.success
                                      : AppColors.textHint,
                                ),
                              ),
                              trailing:
                                  item.distanceKm != null &&
                                      item.distanceKm! < 20
                                  ? Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.success.withOpacity(
                                          0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'NEARBY',
                                        style: TextStyle(
                                          color: AppColors.success,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    )
                                  : null,
                              onTap: () {
                                setState(() {
                                  _selectedHospital = item.name;
                                  _hospitalSearchController.text = item.name;
                                  _showHospitalList = false;
                                });
                              },
                            );
                          },
                        ),
                ),
              const SizedBox(height: 16),

              // Full name
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Full Name *',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Name is required'
                    : null,
              ),
              const SizedBox(height: 16),

              // Phone number
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Phone Number *',
                  prefixIcon: const Icon(Icons.phone),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Phone number is required'
                    : null,
              ),
              const SizedBox(height: 16),

              // Info card
              Card(
                color: AppColors.background,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primary,
                        radius: 20,
                        child: Text(
                          widget.bloodGroup,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Donating 1 unit',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Status will be updated after admin approval',
                              style: TextStyle(
                                color: AppColors.textHint,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Additional notes
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Additional Notes (optional)',
                  prefixIcon: const Icon(Icons.notes),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Submit Registration',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      await widget.onSubmit(
        _selectedHospital!,
        _nameController.text.trim(),
        _phoneController.text.trim(),
        _notesController.text.trim(),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      // Error handled in parent
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
