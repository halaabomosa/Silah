import '../core/utils.dart';

const kPrayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

int _i(dynamic v) => v is num ? v.toInt() : 0;

/// الحالة اللايف اللي الجهاز بيكتبها في devices/<id>/live
class LiveState {
  final int session;
  final bool active;
  final bool done;
  final int target;
  final int rakat;
  final int bend;
  final int elapsed;
  final int uptime;
  final int ts;
  final DateTime receivedAt;

  LiveState({
    required this.session,
    required this.active,
    required this.done,
    required this.target,
    required this.rakat,
    required this.bend,
    required this.elapsed,
    required this.uptime,
    required this.ts,
    required this.receivedAt,
  });

  factory LiveState.fromMap(Map m) => LiveState(
        session: _i(m['session']),
        active: m['active'] == true,
        done: m['done'] == true,
        target: _i(m['target']) == 0 ? 2 : _i(m['target']),
        rakat: _i(m['rakat']),
        bend: _i(m['bend']),
        elapsed: _i(m['elapsed']),
        uptime: _i(m['uptime']),
        ts: _i(m['ts']),
        receivedAt: DateTime.now(),
      );
}

/// جلسة مكتملة سجّلها الجهاز في devices/<id>/sessions
class SessionEntry {
  final String key;
  final int target;
  final int duration;
  final int ts;
  final int rakats; // الركعات المكتملة فعلاً
  final bool completed; // وصلت للهدف؟
  SessionEntry(this.key, this.target, this.duration, this.ts,
      {int? rakats, this.completed = true})
      : rakats = rakats ?? target;

  /// الجلسات القديمة (من غير rakats/completed) بتتعامل كجلسات مكتملة.
  factory SessionEntry.fromMap(String key, Map m) {
    final target = _i(m['target']);
    final completed = m['completed'] == false ? false : true;
    return SessionEntry(key, target, _i(m['duration']), _i(m['ts']),
        rakats: m['rakats'] is num ? (m['rakats'] as num).toInt() : target,
        completed: completed);
  }

  DateTime get time => DateTime.fromMillisecondsSinceEpoch(ts);
}

/// جلسة اتنسبت لصلاة (users/<uid>/claims)
class Claim {
  final String key;
  final String date;
  final String prayer;
  final int target;
  final int rakats;
  final bool completed;
  final String type; // fard | sunnah | partial
  Claim(this.key, this.date, this.prayer, this.target,
      {int? rakats, this.completed = true, this.type = 'fard'})
      : rakats = rakats ?? target;

  /// فرض مكتمل (بيتحسب كصلاة ونقاط).
  bool get isFard => type == 'fard' && completed;

  /// المطالبات القديمة من غير type: المكتملة = فرض، وغير المكتملة = partial.
  factory Claim.fromMap(String key, Map m) {
    final completed = m['completed'] == false ? false : true;
    return Claim(
      key,
      (m['date'] ?? '').toString(),
      (m['prayer'] ?? '').toString(),
      _i(m['target']),
      rakats: m['rakats'] is num ? (m['rakats'] as num).toInt() : null,
      completed: completed,
      type: m['type'] is String ? m['type'] as String : (completed ? 'fard' : 'partial'),
    );
  }
}

class PrayerDay {
  final DateTime date;
  final Map<String, DateTime> t; // fajr, sunrise, dhuhr, asr, maghrib, isha
  PrayerDay(this.date, this.t);
  String get key => ymd(date);
}

class ZikrCategory {
  final String id, ar, en;
  ZikrCategory(this.id, this.ar, this.en);
}

class Zikr {
  final String id, category, arabic, translation, source;
  final int repeat;
  final bool reviewed;
  Zikr({
    required this.id,
    required this.category,
    required this.arabic,
    required this.translation,
    required this.source,
    required this.repeat,
    required this.reviewed,
  });

  factory Zikr.fromJson(Map<String, dynamic> j) => Zikr(
        id: j['id'].toString(),
        category: (j['category'] ?? 'general').toString(),
        arabic: (j['arabic'] ?? '').toString(),
        translation: (j['translation'] ?? '').toString(),
        source: (j['source'] ?? '').toString(),
        repeat: j['repeat'] is num ? (j['repeat'] as num).toInt() : 1,
        reviewed: j['reviewed'] == true,
      );
}

class AzkarData {
  final List<ZikrCategory> categories;
  final List<Zikr> items;
  AzkarData(this.categories, this.items);
}
