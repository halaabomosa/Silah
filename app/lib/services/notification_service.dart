import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../core/strings.dart';
import '../data/models.dart';
import '../data/prayer_times_repository.dart';
import '../data/settings.dart';

/// بنختار منطقة زمنية بنفس إزاحة الموبايل (من غير مكتبة native).
/// الجدولة بتعتمد على اللحظة المطلقة، فالاختيار ده كافي.
tz.Location _guessLocalLocation() {
  final off = DateTime.now().timeZoneOffset;
  for (final name in const ['Africa/Cairo', 'Asia/Riyadh', 'Asia/Dubai']) {
    try {
      final l = tz.getLocation(name);
      if (tz.TZDateTime.now(l).timeZoneOffset == off) return l;
    } catch (_) {}
  }
  for (final l in tz.timeZoneDatabase.locations.values) {
    if (tz.TZDateTime.now(l).timeZoneOffset == off) return l;
  }
  return tz.UTC;
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(_guessLocalLocation());
      await _plugin.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ));
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<bool> requestPermissions() async {
    final a = _android;
    if (a == null) return false;
    final ok = await a.requestNotificationsPermission() ?? false;
    try {
      await a.requestExactAlarmsPermission();
    } catch (_) {}
    return ok;
  }

  NotificationDetails _details(String channel, bool sound, String channelName) {
    final id = '${channel}_${sound ? 's' : 'q'}';
    return NotificationDetails(
      android: AndroidNotificationDetails(
        id,
        channelName,
        importance: Importance.high,
        priority: Priority.high,
        playSound: sound,
        enableVibration: true,
      ),
    );
  }

  Future<void> showNow(int id, String title, String body, {bool sound = true}) async {
    if (!_ready) return;
    await _plugin.show(id, title, body, _details('device', sound, 'Device'));
  }

  Future<void> _at(int id, String title, String body, DateTime when,
      NotificationDetails details) async {
    final t = tz.TZDateTime.from(when, tz.local);
    var mode = AndroidScheduleMode.exactAllowWhileIdle;
    try {
      final can = await _android?.canScheduleExactNotifications() ?? false;
      if (!can) mode = AndroidScheduleMode.inexactAllowWhileIdle;
    } catch (_) {
      mode = AndroidScheduleMode.inexactAllowWhileIdle;
    }
    try {
      await _plugin.zonedSchedule(id, title, body, t, details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime);
    } catch (_) {
      // لو الإذن مش متاح بنكمّل من غير ما نكسر باقي الجدولة
    }
  }

  /// يجدول 7 أيام مقدماً: مواقيت الصلاة + الأذكار الدورية.
  Future<void> scheduleAll(
    Settings s,
    PrayerTimesRepository repo,
    List<Zikr> azkar,
    Tr tr,
  ) async {
    if (!_ready) return;
    await _plugin.cancelAll();
    final now = DateTime.now();

    // مواقيت الصلاة
    final prayerDetails = _details('prayer', s.soundOn, 'Prayer times');
    for (var d = 0; d < 7; d++) {
      final date = DateTime(now.year, now.month, now.day + d);
      final day = await repo.timesForDate(date);
      for (var i = 0; i < kPrayers.length; i++) {
        if (!s.prayerAlerts[i]) continue;
        var at = day.t[kPrayers[i]]!;
        final name = tr(kPrayers[i]);
        String title;
        if (s.leadMinutes > 0) {
          at = at.subtract(Duration(minutes: s.leadMinutes));
          title = tr('notif_prayer_before')
              .replaceAll('{n}', '${s.leadMinutes}')
              .replaceAll('{p}', name);
        } else {
          title = tr('notif_prayer_now').replaceAll('{p}', name);
        }
        if (at.isBefore(now)) continue;
        await _at(1000 + d * 10 + i, title, tr('notif_prayer_body'), at, prayerDetails);
      }
    }

    // الأذكار الدورية
    if (s.azkarInterval > 0 && azkar.isNotEmpty) {
      var pool = azkar.where((z) => s.reminderIds.contains(z.id)).toList();
      if (pool.isEmpty) {
        pool = azkar
            .where((z) => z.category == 'morning_evening' || z.category == 'general')
            .toList();
      }
      if (pool.isEmpty) pool = azkar;
      final azkarDetails = _details('azkar', s.soundOn, 'Azkar');
      var n = 0;
      for (var d = 0; d < 7 && n < 150; d++) {
        for (var h = s.azkarFrom; h <= s.azkarTo && n < 150; h += s.azkarInterval) {
          final at = DateTime(now.year, now.month, now.day + d, h);
          if (at.isAfter(now)) {
            final z = pool[n % pool.length];
            var body = z.arabic;
            if (body.length > 140) body = '${body.substring(0, 140)}…';
            await _at(2000 + n, tr('notif_azkar_title'), body, at, azkarDetails);
          }
          n++;
        }
      }
    }
  }
}
