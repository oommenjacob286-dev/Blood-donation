import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../data/hospital_data.dart';

/// Represents a hospital fetched from OpenStreetMap or the local database.
class NearbyHospital {
  final String name;
  final String city;
  final double latitude;
  final double longitude;
  final double? distanceKm;

  const NearbyHospital({
    required this.name,
    required this.city,
    required this.latitude,
    required this.longitude,
    this.distanceKm,
  });
}

/// Fetches real nearby hospitals using the OpenStreetMap Overpass API.
/// Falls back to [hospitalDatabase] when the network is unavailable.
class NearbyHospitalService {
  static const String _overpassUrl = 'https://overpass-api.de/api/interpreter';

  Future<List<NearbyHospital>> fetchNearbyHospitals({
    required double latitude,
    required double longitude,
    double radiusKm = 50,
  }) async {
    final radiusM = (radiusKm * 1000).toInt();
    // Query hospitals, clinics and blood banks within radius
    final query =
        '''
[out:json][timeout:30];
(
  node["amenity"="hospital"](around:$radiusM,$latitude,$longitude);
  way["amenity"="hospital"](around:$radiusM,$latitude,$longitude);
  relation["amenity"="hospital"](around:$radiusM,$latitude,$longitude);
  node["amenity"="clinic"](around:$radiusM,$latitude,$longitude);
  way["amenity"="clinic"](around:$radiusM,$latitude,$longitude);
  node["healthcare"="hospital"](around:$radiusM,$latitude,$longitude);
  node["healthcare"="clinic"](around:$radiusM,$latitude,$longitude);
  node["amenity"="blood_bank"](around:$radiusM,$latitude,$longitude);
  way["amenity"="blood_bank"](around:$radiusM,$latitude,$longitude);
  node["healthcare"="blood_bank"](around:$radiusM,$latitude,$longitude);
  node["blood_bank"="yes"](around:$radiusM,$latitude,$longitude);
);
out center;
''';

    try {
      final response = await http
          .post(
            Uri.parse(_overpassUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: 'data=${Uri.encodeComponent(query)}',
          )
          .timeout(const Duration(seconds: 35));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final elements = data['elements'] as List<dynamic>? ?? [];

        final hospitals = <NearbyHospital>[];

        for (final element in elements) {
          final tags = element['tags'] as Map<String, dynamic>? ?? {};

          // Prefer English name, then local name
          final rawName =
              (tags['name:en'] as String?)?.trim().isNotEmpty == true
              ? tags['name:en'] as String
              : (tags['name'] as String?)?.trim();
          if (rawName == null || rawName.isEmpty) continue;

          double? lat;
          double? lon;
          if (element['type'] == 'node') {
            lat = (element['lat'] as num?)?.toDouble();
            lon = (element['lon'] as num?)?.toDouble();
          } else {
            final center = element['center'] as Map<String, dynamic>?;
            lat = (center?['lat'] as num?)?.toDouble();
            lon = (center?['lon'] as num?)?.toDouble();
          }
          if (lat == null || lon == null) continue;

          final city =
              (tags['addr:city'] as String?) ??
              (tags['addr:suburb'] as String?) ??
              (tags['addr:town'] as String?) ??
              (tags['addr:state'] as String?) ??
              '';

          final dist = _haversineKm(latitude, longitude, lat, lon);

          hospitals.add(
            NearbyHospital(
              name: rawName,
              city: city,
              latitude: lat,
              longitude: lon,
              distanceKm: dist,
            ),
          );
        }

        // Deduplicate by lowercase name, keeping nearest
        final seen = <String>{};
        final unique = <NearbyHospital>[];
        for (final h in hospitals) {
          final key = h.name.toLowerCase().trim();
          if (seen.add(key)) unique.add(h);
        }

        // Always merge the curated local hospital list so all Kerala hospitals
        // are visible even when the OSM result set is small or filtered.
        final localHospitals = _fallbackHospitals(latitude, longitude);
        for (final local in localHospitals) {
          final key = local.name.toLowerCase().trim();
          if (seen.add(key)) unique.add(local);
        }

        unique.sort(
          (a, b) => (a.distanceKm ?? double.infinity).compareTo(
            b.distanceKm ?? double.infinity,
          ),
        );

        debugPrint(
          '[NearbyHospitalService] OSM+local returned ${unique.length} results.',
        );
        return unique;
      }
    } catch (e) {
      debugPrint('[NearbyHospitalService] OSM fetch failed: $e');
    }

    // Fallback to local database only
    debugPrint('[NearbyHospitalService] Using local fallback hospital list.');
    return _fallbackHospitals(latitude, longitude);
  }

  List<NearbyHospital> _fallbackHospitals(double lat, double lon) {
    final list = hospitalDatabase
        .map(
          (h) => NearbyHospital(
            name: h.name,
            city: h.city,
            latitude: h.latitude,
            longitude: h.longitude,
            distanceKm: _haversineKm(lat, lon, h.latitude, h.longitude),
          ),
        )
        .toList();
    list.sort(
      (a, b) => (a.distanceKm ?? double.infinity).compareTo(
        b.distanceKm ?? double.infinity,
      ),
    );
    return list;
  }

  /// Haversine formula — returns distance in km.
  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    return r * 2 * math.asin(math.sqrt(a));
  }

  double _toRad(double deg) => deg * math.pi / 180;
}
