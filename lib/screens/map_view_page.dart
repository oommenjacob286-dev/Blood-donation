import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/firestore_service.dart';
import '../models/blood_request_model.dart';
import '../models/donation_offer_model.dart';
import '../models/user_model.dart';
import '../data/hospital_data.dart';
import '../utils/app_theme.dart';
import '../services/location_service.dart';
import 'requests_feed_page.dart';

class MapViewPage extends StatefulWidget {
  const MapViewPage({super.key});

  @override
  State<MapViewPage> createState() => _MapViewPageState();
}

class _MapViewPageState extends State<MapViewPage> {
  final _firestoreService = FirestoreService();
  final _locationService = LocationService();
  final MapController _mapController = MapController();

  List<Marker> _donorMarkers = [];
  List<Marker> _requestMarkers = [];
  List<Marker> _donationMarkers = [];
  LatLng _center = const LatLng(20.5937, 78.9629);
  LatLng? _userLocation;
  bool _isLoading = true;

  // Hospital name → coordinates lookup (case-insensitive)
  late final Map<String, LatLng> _hospitalCoords;

  // City name → approximate coordinates from hospital data
  late final Map<String, LatLng> _cityCoords;

  StreamSubscription? _donorSub;
  StreamSubscription? _requestSub;
  StreamSubscription? _donationSub;

  @override
  void initState() {
    super.initState();
    // Build lookup maps from hospital database
    _hospitalCoords = {};
    _cityCoords = {};
    for (final h in hospitalDatabase) {
      _hospitalCoords[h.name.toLowerCase()] = LatLng(h.latitude, h.longitude);
      // Use first hospital in each city as city center
      final cityKey = h.city.toLowerCase();
      _cityCoords.putIfAbsent(cityKey, () => LatLng(h.latitude, h.longitude));
    }
    _loadInitialLocation();
  }

  @override
  void dispose() {
    _donorSub?.cancel();
    _requestSub?.cancel();
    _donationSub?.cancel();
    super.dispose();
  }

  /// Find coordinates for a hospital name, with fuzzy matching
  LatLng? _findHospitalCoords(String name) {
    if (name.isEmpty) return null;
    final key = name.toLowerCase().trim();
    // Exact match
    if (_hospitalCoords.containsKey(key)) return _hospitalCoords[key];
    // Partial match — find any hospital whose name contains the query or vice versa
    for (final entry in _hospitalCoords.entries) {
      if (entry.key.contains(key) || key.contains(entry.key)) {
        return entry.value;
      }
    }
    return null;
  }

  /// Find coordinates for a city name
  LatLng? _findCityCoords(String city) {
    if (city.isEmpty) return null;
    final key = city.toLowerCase().trim();
    if (_cityCoords.containsKey(key)) return _cityCoords[key];
    for (final entry in _cityCoords.entries) {
      if (entry.key.contains(key) || key.contains(entry.key)) {
        return entry.value;
      }
    }
    return null;
  }

  Future<void> _loadInitialLocation() async {
    try {
      final pos = await _locationService.getCurrentPosition();
      if (mounted) {
        setState(() {
          _center = LatLng(pos.latitude, pos.longitude);
          _userLocation = _center;
        });
        _mapController.move(_center, 12);
      }
    } catch (e) {
      debugPrint('Location error: $e');
    } finally {
      _loadData();
    }
  }

  void _loadData() {
    setState(() => _isLoading = true);

    // Cancel previous subscriptions
    _donorSub?.cancel();
    _requestSub?.cancel();
    _donationSub?.cancel();

    // Load Donors — use their lat/lng, or fallback to their city
    _donorSub = _firestoreService.getPotentialDonors().listen((
      List<UserModel> donors,
    ) {
      final markers = <Marker>[];
      for (var donor in donors) {
        LatLng? point;
        if (donor.latitude != null && donor.longitude != null) {
          point = LatLng(donor.latitude!, donor.longitude!);
        } else if (donor.city != null && donor.city!.isNotEmpty) {
          point = _findCityCoords(donor.city!);
        }
        if (point != null) {
          markers.add(
            Marker(
              point: point,
              width: 44,
              height: 44,
              child: Tooltip(
                message: '${donor.name} • ${donor.bloodGroup ?? "?"}',
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_pin_circle,
                    color: Colors.blue,
                    size: 36,
                  ),
                ),
              ),
            ),
          );
        }
      }
      if (mounted) setState(() => _donorMarkers = markers);
    });

    // Load Requests — use lat/lng, or hospital coords, or city coords
    _requestSub = _firestoreService.getBloodRequests().listen((
      List<BloodRequest> requests,
    ) {
      final markers = <Marker>[];
      for (var req in requests) {
        LatLng? point;
        if (req.latitude != null && req.longitude != null) {
          point = LatLng(req.latitude!, req.longitude!);
        } else if (req.hospital.isNotEmpty) {
          point = _findHospitalCoords(req.hospital);
        }
        if (point == null && req.city.isNotEmpty) {
          point = _findCityCoords(req.city);
        }
        if (point != null) {
          markers.add(
            Marker(
              point: point,
              width: 44,
              height: 44,
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RequestDetailsPage(request: req),
                    ),
                  );
                },
                child: Tooltip(
                  message:
                      '${req.patientName} • ${req.bloodGroup} ${req.isEmergency ? "⚠️ EMERGENCY" : ""}',
                  child: Icon(
                    req.isEmergency ? Icons.crisis_alert : Icons.location_on,
                    color: req.isEmergency ? Colors.red : Colors.orange,
                    size: 36,
                  ),
                ),
              ),
            ),
          );
        }
      }
      if (mounted) setState(() => _requestMarkers = markers);
    });

    // Load Donation Offers — use hospital coords or city coords
    _donationSub = _firestoreService.getDonationOffers().listen((
      List<DonationOffer> offers,
    ) {
      final markers = <Marker>[];
      for (var offer in offers) {
        LatLng? point;
        if (offer.hospital.isNotEmpty) {
          point = _findHospitalCoords(offer.hospital);
        }
        if (point == null && offer.city.isNotEmpty) {
          point = _findCityCoords(offer.city);
        }
        if (point != null) {
          final isApproved = offer.status == 'approved';
          markers.add(
            Marker(
              point: point,
              width: 44,
              height: 44,
              child: Tooltip(
                message:
                    '${offer.donorName} donating ${offer.bloodGroup} at ${offer.hospital} (${offer.status})',
                child: Icon(
                  Icons.volunteer_activism,
                  color: isApproved ? Colors.green : Colors.teal,
                  size: 32,
                ),
              ),
            ),
          );
        }
      }
      if (mounted) setState(() => _donationMarkers = markers);
    });

    setState(() => _isLoading = false);
  }

  List<Marker> get _allMarkers {
    final all = <Marker>[
      ..._donorMarkers,
      ..._requestMarkers,
      ..._donationMarkers,
    ];
    // Add user location marker
    if (_userLocation != null) {
      all.add(
        Marker(
          point: _userLocation!,
          width: 44,
          height: 44,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.3),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary, width: 2),
            ),
            child: const Icon(
              Icons.my_location,
              color: AppColors.primary,
              size: 20,
            ),
          ),
        ),
      );
    }
    return all;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Map fills all available space
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _center,
            initialZoom: 12,
            minZoom: 4,
            maxZoom: 18,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.blood_donation',
            ),
            MarkerLayer(markers: _allMarkers),
          ],
        ),
        if (_isLoading) const Center(child: CircularProgressIndicator()),

        // Top controls
        Positioned(
          top: 12,
          right: 12,
          child: Column(
            children: [
              _MapButton(
                icon: Icons.my_location,
                onTap: () {
                  if (_userLocation != null) {
                    _mapController.move(_userLocation!, 14);
                  }
                },
              ),
              const SizedBox(height: 8),
              _MapButton(icon: Icons.refresh, onTap: _loadData),
              const SizedBox(height: 8),
              _MapButton(
                icon: Icons.zoom_out_map,
                onTap: () {
                  // Zoom out to see all of India
                  _mapController.move(const LatLng(20.5937, 78.9629), 5);
                },
              ),
              const SizedBox(height: 8),
              _MapButton(
                icon: Icons.zoom_in,
                onTap: () {
                  final currentZoom = _mapController.camera.zoom;
                  _mapController.move(
                    _mapController.camera.center,
                    (currentZoom + 1).clamp(4, 18),
                  );
                },
              ),
              const SizedBox(height: 8),
              _MapButton(
                icon: Icons.zoom_out,
                onTap: () {
                  final currentZoom = _mapController.camera.zoom;
                  _mapController.move(
                    _mapController.camera.center,
                    (currentZoom - 1).clamp(4, 18),
                  );
                },
              ),
            ],
          ),
        ),

        // Marker count badge
        Positioned(
          top: 12,
          left: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.map, size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  '${_donorMarkers.length} donors • ${_requestMarkers.length} requests • ${_donationMarkers.length} donations',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Collapsible legend
        Positioned(
          bottom: 12,
          left: 12,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const _LegendItem(
                  icon: Icons.my_location,
                  color: AppColors.primary,
                  label: 'You',
                ),
                const SizedBox(height: 6),
                const _LegendItem(
                  icon: Icons.person_pin_circle,
                  color: Colors.blue,
                  label: 'Donors',
                ),
                const SizedBox(height: 6),
                const _LegendItem(
                  icon: Icons.location_on,
                  color: Colors.orange,
                  label: 'Requests',
                ),
                const SizedBox(height: 6),
                const _LegendItem(
                  icon: Icons.crisis_alert,
                  color: Colors.red,
                  label: 'Emergency',
                ),
                const SizedBox(height: 6),
                const _LegendItem(
                  icon: Icons.volunteer_activism,
                  color: Colors.teal,
                  label: 'Donations',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MapButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 4,
      shape: const CircleBorder(),
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _LegendItem({
    required this.icon,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
