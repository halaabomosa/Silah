import 'package:flutter_test/flutter_test.dart';
import 'package:rakat_counter/data/models.dart';
import 'package:rakat_counter/data/settings.dart';
import 'package:rakat_counter/logic/gamification.dart';
import 'package:rakat_counter/logic/prayer_logic.dart';
import 'package:rakat_counter/logic/qibla.dart';

PrayerDay _day(int y, int m, int d) {
  final b = DateTime(y, m, d);
  DateTime at(int h, int mi) => DateTime(y, m, d, h, mi);
  return PrayerDay(b, {
    'fajr': at(5, 0),
    'sunrise': at(6, 20),
    'dhuhr': at(11, 55),
    'asr': at(14, 55),
    'maghrib': at(17, 10),
    'isha': at(18, 30),
  });
}

void main() {
  group('matchPrayer', () {
    final today = _day(2026, 12, 4);
    final yest = _day(2026, 12, 3);
    test('before fajr belongs to yesterday isha', () {
      final r = matchPrayer(DateTime(2026, 12, 4, 2, 0), today, yest);
      expect(r.prayer, 'isha');
      expect(r.date, '2026-12-03');
    });
    test('each window', () {
      expect(matchPrayer(DateTime(2026, 12, 4, 5, 30), today, yest).prayer, 'fajr');
      expect(matchPrayer(DateTime(2026, 12, 4, 12, 30), today, yest).prayer, 'dhuhr');
      expect(matchPrayer(DateTime(2026, 12, 4, 16, 0), today, yest).prayer, 'asr');
      expect(matchPrayer(DateTime(2026, 12, 4, 17, 30), today, yest).prayer, 'maghrib');
      expect(matchPrayer(DateTime(2026, 12, 4, 21, 0), today, yest).prayer, 'isha');
    });
  });

  group('computeStats', () {
    final now = DateTime(2026, 12, 4, 12);
    test('streak and points', () {
      final logs = {
        '2026-12-04': {'fajr'},
        '2026-12-03': {'fajr'},
        '2026-12-02': {'dhuhr'},
      };
      final s = computeStats(logs, 0, {}, now: now);
      expect(s.currentStreak, 3);
      expect(s.bestStreak, 3);
      expect(s.points, 30);
    });
    test('streak survives if today is not logged yet', () {
      final logs = {'2026-12-03': {'fajr'}, '2026-12-02': {'fajr'}};
      expect(computeStats(logs, 0, {}, now: now).currentStreak, 2);
    });
    test('full day bonus and claims', () {
      final logs = {'2026-12-04': kPrayers.toSet()};
      final s = computeStats(logs, 2, {}, now: now);
      expect(s.points, 5 * 10 + 2 * 5 + 25);
      expect(s.badges.contains('full_day'), true);
      expect(s.badges.contains('first_session'), true);
    });
    test('streakMin = 5 needs all five', () {
      final logs = {'2026-12-04': {'fajr'}};
      expect(computeStats(logs, 0, {}, streakMin: 5, now: now).currentStreak, 0);
    });
    test('7 consecutive days gives streak7 badge', () {
      final logs = {
        for (var d = 1; d <= 7; d++) '2026-11-${d.toString().padLeft(2, '0')}': {'fajr'}
      };
      expect(computeStats(logs, 0, {}, now: now).badges.contains('streak7'), true);
    });
  });

  test('local prayer calc is ordered', () {
    final d = LocalPrayerCalc.compute(DateTime(2026, 12, 4), 30.0444, 31.2357);
    final t = d.t;
    expect(t['fajr']!.isBefore(t['sunrise']!), true);
    expect(t['sunrise']!.isBefore(t['dhuhr']!), true);
    expect(t['dhuhr']!.isBefore(t['asr']!), true);
    expect(t['asr']!.isBefore(t['maghrib']!), true);
    expect(t['maghrib']!.isBefore(t['isha']!), true);
  });

  test('qibla from Cairo is roughly south-east', () {
    final b = qiblaBearing(30.0444, 31.2357);
    expect(b > 130 && b < 142, true);
  });

  test('settings round trip', () {
    const s = Settings(lang: 'en', azkarInterval: 3, favorites: ['m01']);
    final r = Settings.fromJson(s.toJson());
    expect(r.lang, 'en');
    expect(r.azkarInterval, 3);
    expect(r.favorites, ['m01']);
    expect(r.prayerAlerts.length, 5);
  });
}
