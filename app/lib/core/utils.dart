String _p2(int n) => n.toString().padLeft(2, '0');

/// yyyy-MM-dd بأرقام إنجليزية دايماً (مفتاح في Firebase).
String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_p2(d.month)}-${_p2(d.day)}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String fmtTime(DateTime t, String lang) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final ap = t.hour < 12 ? (lang == 'ar' ? 'ص' : 'AM') : (lang == 'ar' ? 'م' : 'PM');
  return '$h:${_p2(t.minute)} $ap';
}

String fmtDuration(int seconds) {
  if (seconds < 0) seconds = 0;
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  return h > 0 ? '${_p2(h)}:${_p2(m)}:${_p2(s)}' : '${_p2(m)}:${_p2(s)}';
}

String fmtCountdown(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  return '${_p2(s ~/ 3600)}:${_p2((s % 3600) ~/ 60)}:${_p2(s % 60)}';
}
