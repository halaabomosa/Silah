import 'dart:convert';
import 'package:http/http.dart' as http;

/// بيحوّل إحداثيات الـ GPS لاسم مدينة (OpenStreetMap / Nominatim).
/// لو فشل لأي سبب (مفيش نت مثلاً) بيرجّع null والتطبيق يكتب "موقعي".
class GeocodeService {
  static Future<String?> cityName(double lat, double lng, String lang) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': lat.toString(),
        'lon': lng.toString(),
        'zoom': '10',
        'addressdetails': '1',
        'accept-language': lang,
      });
      final res = await http.get(uri, headers: {
        'User-Agent': 'SilahApp/1.0 (rakat_counter)',
      }).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      final a = body is Map ? body['address'] : null;
      if (a is! Map) return null;
      for (final k in [
        'city',
        'town',
        'village',
        'municipality',
        'county',
        'state_district',
        'state'
      ]) {
        final v = a[k];
        if (v is String && v.trim().isNotEmpty) return v.trim();
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
