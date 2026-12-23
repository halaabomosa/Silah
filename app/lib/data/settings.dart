import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Settings {
  final String lang; // ar | en
  final double fontScale;
  final bool darkMode;
  final bool soundOn;
  final String deviceId;
  final int azkarInterval; // hours, 0 = off
  final int azkarFrom;
  final int azkarTo;
  final List<bool> prayerAlerts; // fajr..isha
  final int leadMinutes;
  final String reportLayout; // bars | lines
  final bool useGps;
  final String cityId;
  final double lat;
  final double lng;
  final int streakMin; // 1 or 5
  final List<String> favorites;
  final List<String> reminderIds;

  const Settings({
    this.lang = 'ar',
    this.fontScale = 1.2,
    this.darkMode = true,
    this.soundOn = true,
    this.deviceId = '', // الحساب الجديد مش مربوط بأي جهاز
    this.azkarInterval = 0,
    this.azkarFrom = 7,
    this.azkarTo = 21,
    this.prayerAlerts = const [true, true, true, true, true],
    this.leadMinutes = 0,
    this.reportLayout = 'bars',
    this.useGps = false,
    this.cityId = 'cairo',
    this.lat = 30.0444,
    this.lng = 31.2357,
    this.streakMin = 1,
    this.favorites = const [],
    this.reminderIds = const [],
  });

  Settings copyWith({
    String? lang,
    double? fontScale,
    bool? darkMode,
    bool? soundOn,
    String? deviceId,
    int? azkarInterval,
    int? azkarFrom,
    int? azkarTo,
    List<bool>? prayerAlerts,
    int? leadMinutes,
    String? reportLayout,
    bool? useGps,
    String? cityId,
    double? lat,
    double? lng,
    int? streakMin,
    List<String>? favorites,
    List<String>? reminderIds,
  }) =>
      Settings(
        lang: lang ?? this.lang,
        fontScale: fontScale ?? this.fontScale,
        darkMode: darkMode ?? this.darkMode,
        soundOn: soundOn ?? this.soundOn,
        deviceId: deviceId ?? this.deviceId,
        azkarInterval: azkarInterval ?? this.azkarInterval,
        azkarFrom: azkarFrom ?? this.azkarFrom,
        azkarTo: azkarTo ?? this.azkarTo,
        prayerAlerts: prayerAlerts ?? this.prayerAlerts,
        leadMinutes: leadMinutes ?? this.leadMinutes,
        reportLayout: reportLayout ?? this.reportLayout,
        useGps: useGps ?? this.useGps,
        cityId: cityId ?? this.cityId,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        streakMin: streakMin ?? this.streakMin,
        favorites: favorites ?? this.favorites,
        reminderIds: reminderIds ?? this.reminderIds,
      );

  Map<String, dynamic> toJson() => {
        'lang': lang,
        'fontScale': fontScale,
        'darkMode': darkMode,
        'soundOn': soundOn,
        'deviceId': deviceId,
        'azkarInterval': azkarInterval,
        'azkarFrom': azkarFrom,
        'azkarTo': azkarTo,
        'prayerAlerts': prayerAlerts,
        'leadMinutes': leadMinutes,
        'reportLayout': reportLayout,
        'useGps': useGps,
        'cityId': cityId,
        'lat': lat,
        'lng': lng,
        'streakMin': streakMin,
        'favorites': favorites,
        'reminderIds': reminderIds,
      };

  factory Settings.fromJson(Map<String, dynamic> j) {
    const d = Settings();
    int i(String k, int def) => j[k] is num ? (j[k] as num).toInt() : def;
    double f(String k, double def) => j[k] is num ? (j[k] as num).toDouble() : def;
    bool b(String k, bool def) => j[k] is bool ? j[k] as bool : def;
    String s(String k, String def) => j[k] is String ? j[k] as String : def;
    List<String> ls(String k) =>
        j[k] is List ? (j[k] as List).map((e) => e.toString()).toList() : <String>[];
    var alerts = d.prayerAlerts;
    if (j['prayerAlerts'] is List && (j['prayerAlerts'] as List).length == 5) {
      alerts = (j['prayerAlerts'] as List).map((e) => e == true).toList();
    }
    return Settings(
      lang: s('lang', d.lang),
      fontScale: f('fontScale', d.fontScale),
      darkMode: b('darkMode', d.darkMode),
      soundOn: b('soundOn', d.soundOn),
      deviceId: s('deviceId', d.deviceId),
      azkarInterval: i('azkarInterval', d.azkarInterval),
      azkarFrom: i('azkarFrom', d.azkarFrom),
      azkarTo: i('azkarTo', d.azkarTo),
      prayerAlerts: alerts,
      leadMinutes: i('leadMinutes', d.leadMinutes),
      reportLayout: s('reportLayout', d.reportLayout),
      useGps: b('useGps', d.useGps),
      cityId: s('cityId', d.cityId),
      lat: f('lat', d.lat),
      lng: f('lng', d.lng),
      streakMin: i('streakMin', d.streakMin),
      favorites: ls('favorites'),
      reminderIds: ls('reminderIds'),
    );
  }

  factory Settings.fromJsonString(String? raw) {
    if (raw == null) return const Settings();
    try {
      return Settings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const Settings();
    }
  }

  /// أي تغيير في القيم دي لازم نعيد جدولة الإشعارات.
  String get scheduleKey => [
        prayerAlerts.join(','),
        leadMinutes,
        azkarInterval,
        azkarFrom,
        azkarTo,
        soundOn,
        lang,
        lat.toStringAsFixed(2),
        lng.toStringAsFixed(2),
        reminderIds.join(','),
      ].join('|');
}

dynamic _norm(dynamic v) {
  if (v is Map) return v.map((k, val) => MapEntry(k.toString(), _norm(val)));
  if (v is List) return v.map(_norm).toList();
  return v;
}

class SettingsNotifier extends StateNotifier<Settings> {
  SettingsNotifier(this._prefs)
      : super(Settings.fromJsonString(_prefs.getString(_key)));

  static const _key = 'settings_v1';
  final SharedPreferences _prefs;

  void update(Settings Function(Settings s) f) {
    state = f(state);
    _save();
  }

  void setLocation(double lat, double lng, {required bool gps, String? cityId}) {
    update((s) => s.copyWith(
        lat: lat, lng: lng, useGps: gps, cityId: cityId ?? s.cityId));
  }

  void toggleFavorite(String id) {
    final l = [...state.favorites];
    l.contains(id) ? l.remove(id) : l.add(id);
    update((s) => s.copyWith(favorites: l));
  }

  void toggleReminder(String id) {
    final l = [...state.reminderIds];
    l.contains(id) ? l.remove(id) : l.add(id);
    update((s) => s.copyWith(reminderIds: l));
  }

  void _save() {
    _prefs.setString(_key, jsonEncode(state.toJson()));
    _push();
  }

  void _push() {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    FirebaseDatabase.instance
        .ref('users/${u.uid}/settings')
        .set(state.toJson())
        .catchError((_) {});
  }

  /// استرجاع الإعدادات من السحابة (لو موجودة)، وإلا نرفع الحالية.
  Future<void> pullFromCloud() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    try {
      final snap =
          await FirebaseDatabase.instance.ref('users/${u.uid}/settings').get();
      if (snap.exists && snap.value is Map) {
        state = Settings.fromJson(
            Map<String, dynamic>.from(_norm(snap.value) as Map));
        _prefs.setString(_key, jsonEncode(state.toJson()));
      } else {
        _push();
      }
    } catch (_) {}
  }
}
