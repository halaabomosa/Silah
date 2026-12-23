import 'dart:math';
import '../data/models.dart';

class PrayerRef {
  final String date; // yyyy-MM-dd اليوم اللي الصلاة تابعة له
  final String prayer;
  const PrayerRef(this.date, this.prayer);
}

/// ينسب وقت معيّن لصلاة. بعد الشروق وقبل الظهر بنعتبرها فجر (أقرب صلاة سابقة).
/// قبل الفجر = عشاء اليوم السابق.
PrayerRef matchPrayer(DateTime t, PrayerDay today, PrayerDay yesterday) {
  final x = today.t;
  if (t.isBefore(x['fajr']!)) return PrayerRef(yesterday.key, 'isha');
  if (t.isBefore(x['dhuhr']!)) return PrayerRef(today.key, 'fajr');
  if (t.isBefore(x['asr']!)) return PrayerRef(today.key, 'dhuhr');
  if (t.isBefore(x['maghrib']!)) return PrayerRef(today.key, 'asr');
  if (t.isBefore(x['isha']!)) return PrayerRef(today.key, 'maghrib');
  return PrayerRef(today.key, 'isha');
}

class NextPrayer {
  final String key;
  final DateTime time;
  const NextPrayer(this.key, this.time);
}

NextPrayer nextPrayer(DateTime now, PrayerDay today, PrayerDay tomorrow) {
  for (final p in kPrayers) {
    final tm = today.t[p]!;
    if (tm.isAfter(now)) return NextPrayer(p, tm);
  }
  return NextPrayer('fajr', tomorrow.t['fajr']!);
}

/// حساب محلي للمواقيت (طريقة الهيئة المصرية: فجر 19.5° وعشاء 17.5°).
/// احتياطي لو الـ API مش متاح. الدقة تقريبية (فروق دقيقة أو دقيقتين).
class LocalPrayerCalc {
  static double _rad(double d) => d * pi / 180;
  static double _deg(double r) => r * 180 / pi;
  static double _fix(double a, double b) {
    a = a - b * (a / b).floorToDouble();
    return a < 0 ? a + b : a;
  }

  static PrayerDay compute(DateTime date, double lat, double lng) {
    final tzh = DateTime(date.year, date.month, date.day, 12)
            .timeZoneOffset
            .inMinutes /
        60.0;
    final jd = DateTime.utc(date.year, date.month, date.day, 12)
                .millisecondsSinceEpoch /
            86400000.0 +
        2440587.5;
    final d = jd - 2451545.0;
    final g = _fix(357.529 + 0.98560028 * d, 360);
    final q = _fix(280.459 + 0.98564736 * d, 360);
    final l = _fix(q + 1.915 * sin(_rad(g)) + 0.020 * sin(2 * _rad(g)), 360);
    final e = 23.439 - 0.00000036 * d;
    final ra = _fix(
        _deg(atan2(cos(_rad(e)) * sin(_rad(l)), cos(_rad(l)))) / 15, 24);
    final eqt = q / 15 - ra;
    final decl = _deg(asin(sin(_rad(e)) * sin(_rad(l))));
    final noon = _fix(12 + tzh - lng / 15 - eqt, 24);

    double angleTime(double angle) {
      final v = (-sin(_rad(angle)) - sin(_rad(decl)) * sin(_rad(lat))) /
          (cos(_rad(decl)) * cos(_rad(lat)));
      return _deg(acos(v.clamp(-1.0, 1.0))) / 15;
    }

    final asrAngle = -_deg(atan(1 / (1 + tan(_rad((lat - decl).abs())))));
    final base = DateTime(date.year, date.month, date.day);
    DateTime at(double h) => base.add(Duration(seconds: (h * 3600).round()));

    return PrayerDay(base, {
      'fajr': at(noon - angleTime(19.5)),
      'sunrise': at(noon - angleTime(0.833)),
      'dhuhr': at(noon + 1 / 60),
      'asr': at(noon + angleTime(asrAngle)),
      'maghrib': at(noon + angleTime(0.833)),
      'isha': at(noon + angleTime(17.5)),
    });
  }
}
