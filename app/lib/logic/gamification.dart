import '../core/utils.dart';
import '../data/models.dart';

const kBadgeIds = [
  'first_session',
  'streak7',
  'streak30',
  'prayers100',
  'full_day',
  'azkar_week',
];

class Stats {
  final int totalPrayers;
  final int deviceSessions;
  final int fullDays;
  final int points;
  final int currentStreak;
  final int bestStreak;
  final Set<String> badges;
  const Stats({
    this.totalPrayers = 0,
    this.deviceSessions = 0,
    this.fullDays = 0,
    this.points = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.badges = const {},
  });
}

DateTime _utc(String ymdStr) => DateTime.parse('${ymdStr}T00:00:00Z');

int _bestRun(Iterable<String> dates) {
  final sorted = dates.toList()..sort();
  var best = 0, run = 0;
  DateTime? prev;
  for (final s in sorted) {
    final d = _utc(s);
    run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
    if (run > best) best = run;
    prev = d;
  }
  return best;
}

/// النقاط محسوبة من السجلات نفسها (مش بتتزوّد تراكمياً) فمستحيل تتحسب مرتين:
///  - 10 نقاط لكل صلاة مسجّلة
///  - 5 نقاط لكل جلسة جهاز مكتملة
///  - 25 مكافأة لكل يوم فيه الخمس صلوات
Stats computeStats(
  Map<String, Set<String>> logs,
  int claimsCount,
  Set<String> azkarDays, {
  int streakMin = 1,
  DateTime? now,
}) {
  now ??= DateTime.now();
  var total = 0, full = 0;
  logs.forEach((_, p) {
    final n = p.where(kPrayers.contains).length;
    total += n;
    if (n >= 5) full++;
  });
  final points = total * 10 + claimsCount * 5 + full * 25;

  bool ok(String d) =>
      (logs[d]?.where(kPrayers.contains).length ?? 0) >= streakMin;
  var cur = 0;
  var day = dateOnly(now);
  if (!ok(ymd(day))) day = day.subtract(const Duration(days: 1));
  while (ok(ymd(day))) {
    cur++;
    day = day.subtract(const Duration(days: 1));
  }
  final best = _bestRun(logs.keys.where(ok));
  final azkarBest = _bestRun(azkarDays);

  final badges = <String>{
    if (claimsCount >= 1) 'first_session',
    if (best >= 7) 'streak7',
    if (best >= 30) 'streak30',
    if (total >= 100) 'prayers100',
    if (full >= 1) 'full_day',
    if (azkarBest >= 7) 'azkar_week',
  };

  return Stats(
    totalPrayers: total,
    deviceSessions: claimsCount,
    fullDays: full,
    points: points,
    currentStreak: cur,
    bestStreak: best,
    badges: badges,
  );
}
