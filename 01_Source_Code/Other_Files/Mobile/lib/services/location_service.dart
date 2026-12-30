import 'package:geolocator/geolocator.dart';

import '../models/demo_models.dart';

class LocationService {
  static const List<ComplaintLocation> presets = [
    ComplaintLocation(
      address: 'Nanded Airport Road, Sangvi, Nanded',
      locality: 'Airport Road, Sangvi',
      taluka: 'Nanded',
      latitude: 19.1811,
      longitude: 77.3192,
    ),
    ComplaintLocation(
      address: 'Near Shivaji Nagar Chowk, Nanded',
      locality: 'Shivaji Nagar',
      taluka: 'Nanded',
      latitude: 19.1538,
      longitude: 77.3198,
    ),
    ComplaintLocation(
      address: 'Vazirabad Main Road, Opp. Municipal School',
      locality: 'Vazirabad',
      taluka: 'Nanded',
      latitude: 19.1626,
      longitude: 77.3125,
    ),
    ComplaintLocation(
      address: 'CIDCO Sector 3, Main Ring Road, Nanded',
      locality: 'CIDCO Colony',
      taluka: 'Nanded',
      latitude: 19.1382,
      longitude: 77.3314,
    ),
    ComplaintLocation(
      address: 'Station Road, Near Bus Stand, Mudkhed',
      locality: 'Station Road',
      taluka: 'Mudkhed',
      latitude: 19.1684,
      longitude: 77.5082,
    ),
    ComplaintLocation(
      address: 'Main Market Square, Bhokar',
      locality: 'Market Yard',
      taluka: 'Bhokar',
      latitude: 19.2165,
      longitude: 77.6741,
    ),
    ComplaintLocation(
      address: 'Hospital Road, Ward 4, Ardhapur',
      locality: 'Ward 4',
      taluka: 'Ardhapur',
      latitude: 19.2869,
      longitude: 77.3679,
    ),
  ];

  static Future<ComplaintLocation?> fetchCurrentGpsLocation() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 6),
        ),
      );

      return ComplaintLocation(
        address: 'GPS Pin · ${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}',
        locality: 'Current Location',
        taluka: 'Nanded',
        latitude: pos.latitude,
        longitude: pos.longitude,
        isGps: true,
      );
    } catch (_) {
      return null;
    }
  }
}
