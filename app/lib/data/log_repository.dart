import 'package:firebase_database/firebase_database.dart';
import '../core/utils.dart';
import 'models.dart';

class LogRepository {
  LogRepository(this.uid, this._db);
  final String uid;
  final FirebaseDatabase _db;
  DatabaseReference get _u => _db.ref('users/$uid');
  bool _busy = false;

  Stream<Map<String, Set<String>>> logsStream() =>
      _u.child('prayerLogs').onValue.map((e) {
        final out = <String, Set<String>>{};
        final v = e.snapshot.value;
        if (v is Map) {
          v.forEach((date, prayers) {
            if (prayers is Map) {
              out[date.toString()] = prayers.keys.map((k) => k.toString()).toSet();
            }
          });
        }
        return out;
      });

  Stream<Map<String, Claim>> claimsStream() =>
      _u.child('claims').onValue.map((e) {
        final out = <String, Claim>{};
        final v = e.snapshot.value;
        if (v is Map) {
          v.forEach((k, val) {
            if (val is Map) out[k.toString()] = Claim.fromMap(k.toString(), val);
          });
        }
        return out;
      });

  Stream<Set<String>> azkarDaysStream() =>
      _u.child('azkarDays').onValue.map((e) {
        final v = e.snapshot.value;
        return v is Map ? v.keys.map((k) => k.toString()).toSet() : <String>{};
      });

  Future<void> setPrayer(String date, String prayer, bool on,
      {String source = 'manual', String? sessionKey}) async {
    final r = _u.child('prayerLogs/$date/$prayer');
    if (on) {
      await r.set({
        'source': source,
        if (sessionKey != null) 'sessionKey': sessionKey,
        'at': ServerValue.timestamp,
      });
    } else {
      await r.remove();
    }
  }

  /// بيمسح الصلوات والجلسات المنسوبة وأيام الأذكار (ومعاها النقاط والسلسلة والشارات
  /// والتقارير، لأنها كلها محسوبة منهم). الإعدادات والحساب بيفضلوا.
  /// resetAt بيمنع الجلسات القديمة (المحفوظة في الجهاز) من الرجوع تاني.
  Future<void> resetAll() => _u.update({
        'prayerLogs': null,
        'claims': null,
        'azkarDays': null,
        'resetAt': ServerValue.timestamp,
      });

  Future<void> markAzkarDay(String date) => _u.child('azkarDays/$date').set(true);

  Stream<int> resetAtStream() => _u.child('resetAt').onValue.map(
      (e) => e.snapshot.value is num ? (e.snapshot.value as num).toInt() : 0);

  /// الجلسات المنتهية بدري بتتسجل لوحدها (ركعاتها بس، مش صلاة).
  /// الجلسات المكتملة بتستنى إجابة المستخدم: فرض ولا سنة (classifySession).
  Future<void> syncSessions(List<SessionEntry> sessions) async {
    if (_busy) return;
    _busy = true;
    try {
      final snap = await _u.child('claims').get();
      final claimed = <String>{};
      if (snap.value is Map) {
        claimed.addAll((snap.value as Map).keys.map((e) => e.toString()));
      }
      final raSnap = await _u.child('resetAt').get();
      final resetAt = raSnap.value is num ? (raSnap.value as num).toInt() : 0;
      final fresh = sessions
          .where((s) => !s.completed && !claimed.contains(s.key) && s.ts > resetAt)
          .toList();
      for (final s in fresh) {
        await _u.update({
          'claims/${s.key}': {
            'date': ymd(s.time),
            'prayer': '',
            'type': 'partial',
            'target': s.target,
            'rakats': s.rakats,
            'completed': false,
            'duration': s.duration,
            'ts': s.ts,
          },
        });
      }
    } catch (_) {
      // هنحاول تاني مع أول تحديث جاي
    } finally {
      _busy = false;
    }
  }

  /// بعد ما المستخدم يجاوب: فرض (بيتسجل كصلاة) أو سنة/نافلة (ركعات بس).
  Future<void> classifySession(
    SessionEntry s, {
    required bool fard,
    String? prayer,
    String? date,
  }) async {
    final d = date ?? ymd(s.time);
    final updates = <String, Object?>{
      'claims/${s.key}': {
        'date': d,
        'prayer': fard ? (prayer ?? '') : '',
        'type': fard ? 'fard' : 'sunnah',
        'target': s.target,
        'rakats': s.rakats,
        'completed': s.completed,
        'duration': s.duration,
        'ts': s.ts,
      },
    };
    if (fard && prayer != null) {
      final existing = await _u.child('prayerLogs/$d/$prayer').get();
      if (!existing.exists) {
        updates['prayerLogs/$d/$prayer'] = {
          'source': 'device',
          'sessionKey': s.key,
          'at': ServerValue.timestamp,
        };
      }
    }
    await _u.update(updates);
  }
}

String todayKey() => ymd(DateTime.now());
