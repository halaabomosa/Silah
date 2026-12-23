import 'package:firebase_database/firebase_database.dart';
import 'models.dart';

/// مين صاحب الجهاز (الحساب المربوط بيه) ومن إمتى.
class DeviceOwner {
  final String uid;
  final int at; // ms. الجلسات الأقدم من كده متظهرش للحساب ده
  const DeviceOwner(this.uid, this.at);
}

class DeviceRepository {
  DeviceRepository(this.deviceId, this._db)
      : _ref = _db.ref('devices/$deviceId');

  final String deviceId;
  final FirebaseDatabase _db;
  final DatabaseReference _ref;

  Stream<LiveState?> liveStream() => _ref.child('live').onValue.map((e) {
        final v = e.snapshot.value;
        return v is Map ? LiveState.fromMap(v) : null;
      });

  Stream<List<SessionEntry>> sessionsStream() => _ref
          .child('sessions')
          .orderByChild('ts')
          .limitToLast(300)
          .onValue
          .map((e) {
        final v = e.snapshot.value;
        final out = <SessionEntry>[];
        if (v is Map) {
          v.forEach((k, val) {
            if (val is Map) out.add(SessionEntry.fromMap(k.toString(), val));
          });
        }
        out.sort((a, b) => b.ts.compareTo(a.ts));
        return out;
      });

  DeviceOwner? _parseOwner(Object? v) {
    if (v is Map && v['uid'] is String) {
      return DeviceOwner(
          v['uid'] as String, v['at'] is num ? (v['at'] as num).toInt() : 0);
    }
    return null;
  }

  Stream<DeviceOwner?> ownerStream() =>
      _ref.child('owner').onValue.map((e) => _parseOwner(e.snapshot.value));

  Future<DeviceOwner?> getOwner() async =>
      _parseOwner((await _ref.child('owner').get()).value);

  /// ربط الجهاز بحساب. fresh=true: الجلسات القديمة متظهرش للحساب.
  Future<void> claim(String uid, {bool fresh = true}) => _ref.child('owner').set({
        'uid': uid,
        'at': fresh ? ServerValue.timestamp : 0,
      });

  /// فك الربط (لو الحساب ده هو صاحب الجهاز).
  Future<void> release(String uid) async {
    final o = await getOwner();
    if (o != null && o.uid == uid) await _ref.child('owner').remove();
  }

  Stream<int> serverOffsetStream() =>
      _db.ref('.info/serverTimeOffset').onValue.map((e) {
        final v = e.snapshot.value;
        return v is num ? v.toInt() : 0;
      });

  /// seq بيزيد 1 في كل أمر (transaction). مهم: الـ ESP32 بيقرأه كـ int 32-bit
  /// فمينفعش نستخدم epoch بالملي ثانية.
  Future<void> sendCommand(String action, {int? target}) async {
    await _ref.child('command').runTransaction((Object? current) {
      final m = current is Map ? current : const {};
      final prev = m['seq'] is num ? (m['seq'] as num).toInt() : 0;
      return Transaction.success({
        'action': action,
        'seq': prev + 1,
        if (target != null) 'target': target,
      });
    });
  }
}
