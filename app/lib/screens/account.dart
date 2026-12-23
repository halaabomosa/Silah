import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/cities.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/device_repository.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import 'about.dart';
import 'reports.dart';
import 'reset_dialog.dart';
import 'welcome.dart';

/// ربط الجهاز بالحساب الحالي (أو فكه لو الخانة فاضية).
Future<void> _linkDevice(BuildContext context, WidgetRef ref, String id) async {
  final tr = ref.read(trProvider);
  final n = ref.read(settingsProvider.notifier);
  final db = ref.read(dbProvider);
  final u = FirebaseAuth.instance.currentUser;
  if (u == null) return;
  final messenger = ScaffoldMessenger.of(context);
  if (u.isAnonymous) {
    // الضيف مينفعش يربط جهاز (بياناته بتضيع لما يسجل خروج)
    messenger.showSnackBar(SnackBar(content: Text(tr('device_guest_needs_account'))));
    return;
  }
  final oldId = ref.read(settingsProvider).deviceId;
  try {
    if (oldId.isNotEmpty && oldId != id) {
      await DeviceRepository(oldId, db).release(u.uid);
    }
    if (id.isEmpty) {
      n.update((x) => x.copyWith(deviceId: ''));
      ref.invalidate(deviceOwnerProvider);
      messenger.showSnackBar(SnackBar(content: Text(tr('device_unlinked_ok'))));
      return;
    }
    final repo = DeviceRepository(id, db);
    final owner = await repo.getOwner();
    if (owner != null && owner.uid != u.uid) {
      if (!context.mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(tr('device_takeover_title')),
          content: Text(tr('device_takeover_body')),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(tr('cancel'))),
            TextButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(tr('device_takeover_confirm'))),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (owner?.uid != u.uid) await repo.claim(u.uid);
    n.update((x) => x.copyWith(deviceId: id));
    ref.invalidate(deviceOwnerProvider); // اشتراك جديد عشان الحالة تتحدّث فوراً
    messenger.showSnackBar(SnackBar(content: Text(tr('device_linked_ok'))));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(tr('device_link_error'))));
  }
}

/// خانة معرّف الجهاز + حالة الربط + زرار ربط واضح.
class _DeviceLinkTile extends ConsumerStatefulWidget {
  const _DeviceLinkTile();
  @override
  ConsumerState<_DeviceLinkTile> createState() => _DeviceLinkTileState();
}

class _DeviceLinkTileState extends ConsumerState<_DeviceLinkTile> {
  late final TextEditingController _c;
  final _focus = FocusNode();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: ref.read(settingsProvider).deviceId);
    _c.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    await _linkDevice(context, ref, _c.text.trim());
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final savedId = ref.watch(settingsProvider.select((s) => s.deviceId));
    final ownerAsync = ref.watch(deviceOwnerProvider);
    final mine = ref.watch(deviceMineProvider);
    final user = ref.watch(authStateProvider).valueOrNull;
    final uid = user?.uid;
    final isGuest = user == null || user.isAnonymous;

    // لو الإعدادات اتحدّثت من السحابة وإحنا مش بنكتب، حدّث الخانة
    ref.listen<String>(settingsProvider.select((s) => s.deviceId), (p, nxt) {
      if (!_focus.hasFocus && _c.text != nxt) _c.text = nxt;
    });

    String status;
    Color color;
    if (isGuest) {
      status = tr('device_guest_needs_account');
      color = Colors.orangeAccent;
    } else if (savedId.isEmpty) {
      status = tr('device_status_none');
      color = Colors.white60;
    } else if (ownerAsync.isLoading) {
      status = '...';
      color = Colors.white60;
    } else if (mine) {
      status = tr('device_status_mine');
      color = Colors.greenAccent;
    } else if (ownerAsync.valueOrNull != null && ownerAsync.value!.uid != uid) {
      status = tr('device_status_other');
      color = Colors.orangeAccent;
    } else {
      status = tr('device_status_free');
      color = Colors.orangeAccent;
    }

    final typed = _c.text.trim();
    final label = typed.isEmpty && savedId.isNotEmpty
        ? tr('device_unlink_btn')
        : tr('device_link_btn');
    final canTap = !_busy && !isGuest && !(typed.isEmpty && savedId.isEmpty);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        controller: _c,
        focusNode: _focus,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
            labelText: tr('device_id'), border: const OutlineInputBorder()),
        onSubmitted: (_) => _submit(),
      ),
      const SizedBox(height: 8),
      Text(status, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      FilledButton(
        onPressed: canTap ? _submit : null,
        child: _busy
            ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2))
            : Text(label),
      ),
    ]);
  }
}

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider);
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final city = cityById(s.cityId);

    Widget row(String label, Widget trailing) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 16))),
        trailing,
      ]),
    );

    return IslamicBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(tr('account'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          StreamBuilder<User?>(
            initialData: FirebaseAuth.instance.currentUser,
            stream: userChangesStream,
            builder: (c, snap) {
              final u = snap.data;
              final guest = u == null || u.isAnonymous;
              return AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Container(
                      width: 60,
                      height: 60,
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle, gradient: AppColors.goldGradient),
                      child: Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [AppColors.mist, Color(0xFFB9C4D8)]),
                        ),
                        child: const Icon(Icons.person_rounded,
                            size: 36, color: AppColors.steel),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(guest ? tr('guest') : (u.email ?? ''),
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  if (guest)
                    GoldButton(
                      onPressed: () => showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => const AuthSheet(register: true)),
                      child: Text(tr('upgrade_account')),
                    ),
                  if (guest) Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(tr('guest_warning'), style: const TextStyle(fontSize: 12)),
                  ),
                  if (!guest && (u.email ?? '').isNotEmpty)
                    TextButton(
                      onPressed: () async {
                        try {
                          await ref.read(authRepoProvider).resetPassword(u.email!);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(tr('reset_sent').replaceAll('{e}', u.email!))));
                          }
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(tr('reset_error'))));
                          }
                        }
                      },
                      child: Text(tr('change_password')),
                    ),
                  TextButton(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (d) => AlertDialog(
                          title: Text(tr('sign_out')),
                          content: Text(guest ? tr('guest_warning') : tr('sign_out_q')),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(d, false), child: Text(tr('cancel'))),
                            TextButton(onPressed: () => Navigator.pop(d, true), child: Text(tr('ok'))),
                          ],
                        ),
                      );
                      if (ok == true) await ref.read(authRepoProvider).signOut();
                    },
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.logout_rounded, size: 20),
                      const SizedBox(width: 8),
                      Text(tr('sign_out')),
                    ]),
                  ),
                ]),
              );
            },
          ),
          const SizedBox(height: 12),
          const StatsCard(),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => confirmAndReset(context, ref),
            icon: const Icon(Icons.restart_alt_rounded),
            label: Text(tr('reset_stats')),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.bad,
              side: const BorderSide(color: AppColors.bad),
              minimumSize: const Size.fromHeight(50),
            ),
          ),

          SectionTitle(tr('appearance')),
          AppCard(child: Column(children: [
            row(tr('language'), SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'ar', label: Text(tr('arabic'))),
                ButtonSegment(value: 'en', label: Text(tr('english'))),
              ],
              selected: {s.lang},
              onSelectionChanged: (v) => n.update((x) => x.copyWith(lang: v.first)),
            )),
            row(tr('font_size'), SegmentedButton<double>(
              segments: const [
                ButtonSegment(value: 1.0, label: Text('A')),
                ButtonSegment(value: 1.2, label: Text('A+')),
                ButtonSegment(value: 1.4, label: Text('A++')),
              ],
              selected: {s.fontScale},
              onSelectionChanged: (v) => n.update((x) => x.copyWith(fontScale: v.first)),
            )),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('dark_mode')),
              value: s.darkMode,
              onChanged: (v) => n.update((x) => x.copyWith(darkMode: v)),
            ),
            row(tr('report_layout'), SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'bars', label: Text(tr('bars'))),
                ButtonSegment(value: 'lines', label: Text(tr('lines'))),
              ],
              selected: {s.reportLayout},
              onSelectionChanged: (v) => n.update((x) => x.copyWith(reportLayout: v.first)),
            )),
          ])),

          SectionTitle(tr('location')),
          AppCard(child: Column(children: [
            row(tr('current_place'), Text(
                s.useGps ? tr('my_location') : (s.lang == 'ar' ? city?.ar : city?.en) ?? '',
                style: const TextStyle(fontWeight: FontWeight.w800))),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final loc = await LocationService.acquire();
                    if (loc != null) {
                      n.setLocation(loc.lat, loc.lng, gps: true);
                    } else if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(tr('no_location'))));
                    }
                  },
                  icon: const Icon(Icons.my_location_rounded),
                  label: Text(tr('use_gps')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    builder: (_) => SafeArea(
                      child: ListView(children: [
                        for (final c in kCities)
                          ListTile(
                            leading: Icon(
                                !s.useGps && s.cityId == c.id
                                    ? Icons.check_circle_rounded
                                    : Icons.location_city_rounded),
                            title: Text(s.lang == 'ar' ? c.ar : c.en),
                            onTap: () {
                              n.setLocation(c.lat, c.lng, gps: false, cityId: c.id);
                              Navigator.pop(context);
                            },
                          ),
                      ]),
                    ),
                  ),
                  icon: const Icon(Icons.location_city_rounded),
                  label: Text(tr('choose_city')),
                ),
              ),
            ]),
          ])),

          SectionTitle(tr('notifications')),
          AppCard(child: Column(children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('sound')),
              value: s.soundOn,
              onChanged: (v) => n.update((x) => x.copyWith(soundOn: v)),
            ),
            Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(tr('prayer_alerts'), style: const TextStyle(fontWeight: FontWeight.w800))),
            for (var i = 0; i < kPrayers.length; i++)
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(tr(kPrayers[i])),
                value: s.prayerAlerts[i],
                onChanged: (v) {
                  final l = [...s.prayerAlerts];
                  l[i] = v;
                  n.update((x) => x.copyWith(prayerAlerts: l));
                },
              ),
            row(tr('alert_before'), DropdownButton<int>(
              value: s.leadMinutes,
              items: [
                for (final m in const [0, 5, 10, 15, 30])
                  DropdownMenuItem(value: m, child: Text(m == 0 ? tr('at_time') : '$m ${tr('minutes')}')),
              ],
              onChanged: (v) => n.update((x) => x.copyWith(leadMinutes: v)),
            )),
            const Divider(),
            Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(tr('azkar_reminders'), style: const TextStyle(fontWeight: FontWeight.w800))),
            row(tr('every_hours'), DropdownButton<int>(
              value: s.azkarInterval,
              items: [
                for (final h in const [0, 1, 2, 3, 4, 6])
                  DropdownMenuItem(value: h, child: Text(h == 0 ? tr('off') : '$h')),
              ],
              onChanged: (v) => n.update((x) => x.copyWith(azkarInterval: v)),
            )),
            if (s.azkarInterval > 0) ...[
              row(tr('from_hour'), DropdownButton<int>(
                value: s.azkarFrom,
                items: [for (var h = 0; h < 24; h++) DropdownMenuItem(value: h, child: Text('$h:00'))],
                onChanged: (v) => n.update((x) => x.copyWith(azkarFrom: v)),
              )),
              row(tr('to_hour'), DropdownButton<int>(
                value: s.azkarTo,
                items: [for (var h = 0; h < 24; h++) DropdownMenuItem(value: h, child: Text('$h:00'))],
                onChanged: (v) => n.update((x) => x.copyWith(azkarTo: v)),
              )),
              Text(tr('reminder_pick_hint'), style: const TextStyle(fontSize: 12)),
            ],
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final ok = await NotificationService.instance.requestPermissions();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(ok ? tr('perm_ok') : tr('perm_denied'))));
                    }
                  },
                  child: Text(tr('grant')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => NotificationService.instance.showNow(
                      3001, tr('app_name'), tr('test_body'), sound: s.soundOn),
                  child: Text(tr('test_notif')),
                ),
              ),
            ]),
            TextButton(
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const BatteryScreen())),
              child: Text(tr('battery_title')),
            ),
          ])),

          SectionTitle(tr('device')),
          AppCard(child: Column(children: [
            const _DeviceLinkTile(),
            const SizedBox(height: 10),
            row(tr('streak_rule'), SegmentedButton<int>(
              segments: [
                ButtonSegment(value: 1, label: Text(tr('one_prayer'))),
                ButtonSegment(value: 5, label: Text(tr('five_prayers'))),
              ],
              selected: {s.streakMin},
              onSelectionChanged: (v) => n.update((x) => x.copyWith(streakMin: v.first)),
            )),
          ])),

          const SizedBox(height: 12),
          AppCard(
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const AboutScreen())),
            child: Row(children: [
              const GoldRingIcon(Icons.info_outline_rounded, size: 40),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(tr('about'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              Icon(Icons.chevron_right_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  textDirection: Directionality.of(context)),
            ]),
          ),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}
