import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/utils.dart';
import '../core/widgets.dart';
import '../data/device_repository.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../services/home_widget_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import 'account.dart';
import 'azkar.dart';
import 'classify_sheet.dart';
import 'device.dart';
import 'home.dart';
import 'reports.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tab = 0;
  Timer? _debounce;
  int _celebrated = -1;
  bool _asking = false;
  final Set<String> _asked = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(settingsProvider.notifier).pullFromCloud();
      await _firstRun();
      ref.read(prayerRepoProvider).prefetch().then((_) {
        if (mounted) ref.invalidate(dayTimesProvider);
        _scheduleSoon();
      });
      _scheduleSoon();
      _maybeAsk();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _firstRun() async {
    final prefs = ref.read(sharedPrefsProvider);
    if (prefs.getBool('onboarded') == true || !mounted) return;
    final tr = ref.read(trProvider);
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: Text(tr('perm_title')),
        content: Text(tr('perm_body')),
        actions: [
          ElevatedButton(
              onPressed: () => Navigator.pop(c, true), child: Text(tr('grant'))),
        ],
      ),
    );
    await NotificationService.instance.requestPermissions();
    final loc = await LocationService.acquire();
    if (loc != null) {
      ref.read(settingsProvider.notifier).setLocation(loc.lat, loc.lng, gps: true);
    }
    await prefs.setBool('onboarded', true);
  }

  void _scheduleSoon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), _reschedule);
  }

  Future<void> _reschedule() async {
    try {
      final s = ref.read(settingsProvider);
      final repo = ref.read(prayerRepoProvider);
      final tr = ref.read(trProvider);
      final data = await ref.read(azkarProvider.future);
      await NotificationService.instance.scheduleAll(s, repo, data.items, tr);
      final now = DateTime.now();
      final days = [
        await repo.timesForDate(now),
        await repo.timesForDate(dateOnly(now).add(const Duration(days: 1, hours: 1))),
      ];
      await HomeWidgetService.update(days, tr);
    } catch (_) {}
  }

  /// إشعار بس. سؤال "فرض ولا سنة؟" بيطلع من _maybeAsk أول ما الجلسة توصل من الجهاز.
  void _onDone(LiveState n) {
    final tr = ref.read(trProvider);
    final sound = ref.read(settingsProvider).soundOn;
    NotificationService.instance.showNow(
        3000, tr('notif_session_done'), tr('notif_session_done_body'),
        sound: sound);
  }

  /// بيسأل عن الجلسات المكتملة اللي لسه ما اتصنفتش، واحدة واحدة.
  /// لو المستخدم قفل الورقة ("اسألني لاحقاً") مبنسألش عنها تاني إلا في المرة الجاية.
  Future<void> _maybeAsk() async {
    if (_asking || !mounted) return;
    SessionEntry? next;
    for (final s in ref.read(pendingSessionsProvider)) {
      if (!_asked.contains(s.key)) {
        next = s;
        break;
      }
    }
    if (next == null) return;
    _asking = true;
    _asked.add(next.key);
    await showClassifySheet(context, ref, next);
    _asking = false;
    if (mounted) _maybeAsk();
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);

    // ترحيل الحسابات القديمة: لو الجهاز لسه مالوش صاحب وده حساب إيميل، يتربط بيه
    // (من غير ما يخسر جلساته القديمة). حسابات الضيف مبتربطش تلقائي.
    ref.listen<AsyncValue<DeviceOwner?>>(deviceOwnerProvider, (prev, next) {
      final id = ref.read(settingsProvider).deviceId;
      final u = FirebaseAuth.instance.currentUser;
      if (id.isNotEmpty &&
          u != null &&
          !u.isAnonymous &&
          next.hasValue &&
          next.value == null) {
        ref.read(deviceRepoProvider).claim(u.uid, fresh: false).catchError((_) {});
      }
    });
    ref.listen<AsyncValue<List<SessionEntry>>>(sessionsProvider, (prev, next) {
      next.whenData((list) {
        ref.read(logRepoProvider)?.syncSessions(list);
      });
    });
    ref.listen<AsyncValue<LiveState?>>(liveProvider, (prev, next) {
      final p = prev?.valueOrNull;
      final n = next.valueOrNull;
      if (n != null &&
          p != null &&
          n.done &&
          (!p.done || p.session != n.session) &&
          n.session != _celebrated) {
        _celebrated = n.session;
        _onDone(n);
      }
    });
    ref.listen<List<SessionEntry>>(pendingSessionsProvider, (prev, next) {
      if (next.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAsk());
      }
    });
    ref.listen<String>(
        settingsProvider.select((s) => s.scheduleKey), (_, __) => _scheduleSoon());

    final pages = const [
      HomeScreen(),
      DeviceScreen(),
      AzkarScreen(),
      ReportsScreen(),
      AccountScreen(),
    ];
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: IslamicBackdrop(
          child: SafeArea(child: IndexedStack(index: _tab, children: pages))),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
              top: BorderSide(color: cs.primary.withValues(alpha: 0.25))),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, -4)),
          ],
        ),
        child: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_rounded), label: tr('home')),
          NavigationDestination(icon: const Icon(Icons.sensors_rounded), label: tr('device')),
          NavigationDestination(icon: const Icon(Icons.menu_book_rounded), label: tr('azkar')),
          NavigationDestination(icon: const Icon(Icons.insights_rounded), label: tr('reports')),
          NavigationDestination(icon: const Icon(Icons.person_rounded), label: tr('account')),
        ],
      ),
      ),
    );
  }
}
