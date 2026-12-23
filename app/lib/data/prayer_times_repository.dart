import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils.dart';
import '../logic/prayer_logic.dart';
import 'models.dart';
import 'settings.dart';

/// مواقيت الصلاة من Aladhan API (method 5 = الهيئة المصرية) مع تخزين محلي،
/// واحتياطي بحساب محلي لو الـ API مش متاح.
class PrayerTimesRepository {
  PrayerTimesRepository(this._prefs, this._settings);

  final SharedPreferences _prefs;
  final Settings Function() _settings;

  static const _k = 'pt_cache_v2';
  Map<String, List<int>>? _days;
  String? _loc;
  DateTime? _lastFail;

  String _locKey() {
    final s = _settings();
    return '${s.lat.toStringAsFixed(2)},${s.lng.toStringAsFixed(2)}';
  }

  void _ensure() {
    if (_days == null) {
      _days = {};
      final raw = _prefs.getString(_k);
      if (raw != null) {
        try {
          final m = jsonDecode(raw) as Map<String, dynamic>;
          _loc = m['loc'] as String?;
          (m['days'] as Map<String, dynamic>).forEach((k, v) {
            _days![k] = (v as List).map((e) => (e as num).toInt()).toList();
          });
        } catch (_) {
          _days = {};
        }
      }
    }
    final lk = _locKey();
    if (_loc != lk) {
      _days!.clear();
      _loc = lk;
      _lastFail = null;
    }
  }

  Future<void> _save() async {
    final cutoff = ymd(DateTime.now().subtract(const Duration(days: 40)));
    _days!.removeWhere((k, _) => k.compareTo(cutoff) < 0);
    await _prefs.setString(_k, jsonEncode({'loc': _loc, 'days': _days}));
  }

  PrayerDay _fromList(DateTime date, List<int> l) {
    DateTime d(int i) => DateTime.fromMillisecondsSinceEpoch(l[i]);
    return PrayerDay(dateOnly(date), {
      'fajr': d(0),
      'sunrise': d(1),
      'dhuhr': d(2),
      'asr': d(3),
      'maghrib': d(4),
      'isha': d(5),
    });
  }

  Future<PrayerDay> timesForDate(DateTime date) async {
    _ensure();
    final key = ymd(date);
    var l = _days![key];
    if (l == null) {
      await _fetchMonth(date.year, date.month);
      l = _days![key];
    }
    if (l != null) return _fromList(date, l);
    final s = _settings();
    return LocalPrayerCalc.compute(date, s.lat, s.lng);
  }

  Future<PrayerDay> prayerDay(DateTime date) => timesForDate(date);

  Future<PrayerRef> prayerAt(DateTime t) async {
    final today = await timesForDate(t);
    final yest = await timesForDate(t.subtract(const Duration(days: 1)));
    return matchPrayer(t, today, yest);
  }

  /// بيحمّل الشهر الحالي والجاي عشان الإشعارات تشتغل أوفلاين.
  Future<void> prefetch() async {
    _ensure();
    final now = DateTime.now();
    await _fetchMonth(now.year, now.month);
    final n = DateTime(now.year, now.month + 1, 1);
    await _fetchMonth(n.year, n.month);
  }

  Future<void> _fetchMonth(int y, int m) async {
    if (_lastFail != null &&
        DateTime.now().difference(_lastFail!) < const Duration(minutes: 10)) {
      return;
    }
    final s = _settings();
    try {
      final uri = Uri.https('api.aladhan.com', '/v1/calendar/$y/$m', {
        'latitude': s.lat.toString(),
        'longitude': s.lng.toString(),
        'method': '5',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) throw Exception('http ${res.statusCode}');
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      for (final e in (body['data'] as List)) {
        final t = e['timings'] as Map<String, dynamic>;
        final g = (e['date']['gregorian']['date'] as String).split('-'); // dd-mm-yyyy
        final d = DateTime(int.parse(g[2]), int.parse(g[1]), int.parse(g[0]));
        DateTime p(String k) {
          final hm = (t[k] as String).split(' ').first.split(':');
          return DateTime(d.year, d.month, d.day, int.parse(hm[0]), int.parse(hm[1]));
        }
        _days![ymd(d)] = [
          p('Fajr'),
          p('Sunrise'),
          p('Dhuhr'),
          p('Asr'),
          p('Maghrib'),
          p('Isha'),
        ].map((x) => x.millisecondsSinceEpoch).toList();
      }
      _lastFail = null;
      await _save();
    } catch (_) {
      _lastFail = DateTime.now();
    }
  }
}
