import 'package:geolocator/geolocator.dart';

class LocationService {
  static Future<({double lat, double lng})?> acquire() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) {
        p = await Geolocator.requestPermission();
      }
      if (p == LocationPermission.denied ||
          p == LocationPermission.deniedForever) {
        return null;
      }
      try {
        // high: الـ Emulator (وبعض الموبايلات) مبتدّيش موقع بدقة low.
        final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 15),
        );
        return (lat: pos.latitude, lng: pos.longitude);
      } catch (_) {
        // لو الموقع الحالي اتأخر نرجع لآخر موقع معروف.
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) return (lat: last.latitude, lng: last.longitude);
        return null;
      }
    } catch (_) {
      return null;
    }
  }
}
