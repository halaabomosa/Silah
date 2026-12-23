import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/cities.dart';
import '../core/ornaments.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/widgets.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../logic/prayer_logic.dart';
import '../services/geocode_service.dart';
import '../services/location_service.dart';
import 'azkar.dart';
import 'qibla.dart';
import 'tasbih.dart';
import 'account.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _t;
  bool _locating = false;
  String? _gpsName; // اسم المدينة من الـ GPS
  String _gpsKey = '';

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _useGps() async {
    final tr = ref.read(trProvider);
    setState(() {
      _locating = true;
      _gpsKey = ''; // يعيد جلب اسم المدينة
    });
    final loc = await LocationService.acquire();
    if (loc != null) {
      ref.read(settingsProvider.notifier).setLocation(loc.lat, loc.lng, gps: true);
    } else if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('no_location'))));
    }
    if (mounted) setState(() => _locating = false);
  }

  Future<void> _resolveName(double lat, double lng, String lang, String key) async {
    final name = await GeocodeService.cityName(lat, lng, lang);
    if (!mounted || _gpsKey != key) return;
    setState(() => _gpsName = name);
  }

  void _push(Widget w) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final s = ref.watch(settingsProvider);
    final times = ref.watch(dayTimesProvider);
    final logs = ref.watch(logsProvider).valueOrNull ?? {};
    final city = cityById(s.cityId);
    if (s.useGps) {
      final key =
          '${s.lat.toStringAsFixed(2)},${s.lng.toStringAsFixed(2)},${s.lang}';
      if (key != _gpsKey) {
        _gpsKey = key;
        _gpsName = null;
        _resolveName(s.lat, s.lng, s.lang, key);
      }
    }
    final place = s.useGps
        ? (_gpsName ?? tr('my_location'))
        : (s.lang == 'ar' ? city?.ar : city?.en) ?? '';

    return IslamicBackdrop(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          // ---------- Profile header ----------
          Row(children: [
            StreamBuilder<User?>(
              initialData: FirebaseAuth.instance.currentUser,
              stream: userChangesStream,
              builder: (c, snap) {
                final u = snap.data;
                final guest = u == null || u.isAnonymous;
                final email = u?.email ?? '';
                final name = guest
                    ? tr('guest')
                    : (email.contains('@') ? email.split('@').first : email);
                return Row(mainAxisSize: MainAxisSize.min, children: [
                  const _Avatar(),
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.36),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(tr('greeting'),
                            style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.65))),
                        Text(name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 19, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ]);
              },
            ),
            Expanded(
              child: place.isEmpty
                  ? const SizedBox.shrink()
                  : Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Pill(place,
                          color: AppColors.goldLight,
                          icon: Icons.place_rounded),
                    ),
            ),
            IconButton(
              tooltip: tr('use_gps'),
              onPressed: _locating ? null : _useGps,
              icon: _locating
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.my_location_rounded),
            ),
          ]),
          const SizedBox(height: 16),
          times.when(
            loading: () => const SizedBox(height: 200, child: Loading()),
            error: (e, _) => ErrorBox(
                message: tr('error_generic'),
                retryLabel: tr('retry'),
                onRetry: () => ref.invalidate(dayTimesProvider)),
            data: (days) {
              final now = DateTime.now();
              if (dateOnly(now) != days[0].date) {
                WidgetsBinding.instance
                    .addPostFrameCallback((_) => ref.invalidate(dayTimesProvider));
              }
              final next = nextPrayer(now, days[0], days[1]);
              final today = logs[ymd(now)] ?? <String>{};
              return Column(children: [
                FadeInUp(
                    child: _NextCard(next: next, tr: tr, lang: s.lang)),
                const SizedBox(height: 22),
                FadeInUp(
                  delayMs: 120,
                  child: Row(children: [
                    _Quick(Icons.explore_rounded, tr('qibla'),
                        () => _push(const QiblaScreen())),
                    _Quick(Icons.blur_circular_rounded, tr('tasbih'),
                        () => _push(const TasbihScreen())),
                    _Quick(Icons.menu_book_rounded, tr('azkar'),
                        () => _push(const AzkarScreen())),
                    _Quick(Icons.more_horiz_rounded, tr('more'),
                        () => _push(const AccountScreen())),
                  ]),
                ),
                SectionTitle(tr('prayer_times')),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  child: Column(children: [
                    _row('sunrise', days[0].t['sunrise']!, tr, s.lang, null, false, null),
                    for (final p in kPrayers)
                      _row(p, days[0].t[p]!, tr, s.lang, today.contains(p),
                          next.key == p && next.time == days[0].t[p], () {
                        ref
                            .read(logRepoProvider)
                            ?.setPrayer(ymd(now), p, !today.contains(p));
                      }),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(tr('tap_to_mark'),
                      style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6)),
                      textAlign: TextAlign.center),
                ),
              ]);
            },
          ),
        ],
      ),
    );
  }

  Widget _row(String key, DateTime t, Tr tr, String lang, bool? done,
      bool highlight, VoidCallback? onTap) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = cs.primary;
    final Widget leading;
    if (done == null) {
      leading = Icon(Icons.wb_twilight_rounded,
          color: cs.onSurface.withValues(alpha: 0.55), size: 22);
    } else if (done) {
      leading = Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
            shape: BoxShape.circle, gradient: AppColors.goldGradient),
        child: const Icon(Icons.check_rounded, size: 17, color: AppColors.navy900),
      );
    } else {
      leading = Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: accent.withValues(alpha: 0.75), width: 1.5),
        ),
        child: Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
              shape: BoxShape.circle, color: accent.withValues(alpha: 0.85)),
        ),
      );
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: highlight
            ? LinearGradient(colors: [
                accent.withValues(alpha: dark ? 0.24 : 0.18),
                accent.withValues(alpha: dark ? 0.06 : 0.04),
              ])
            : null,
        border: highlight
            ? Border.all(color: accent.withValues(alpha: 0.55))
            : null,
      ),
      child: ListTile(
        onTap: onTap,
        dense: false,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: SizedBox(width: 28, child: Center(child: leading)),
        minLeadingWidth: 28,
        title: Text(tr(key),
            style: TextStyle(
                fontSize: 17,
                color: highlight ? accent : null,
                fontWeight: highlight ? FontWeight.w800 : FontWeight.w600)),
        trailing: Text(fmtTime(t, lang),
            textDirection: TextDirection.ltr,
            style: TextStyle(
                fontSize: 17,
                color: highlight ? accent : null,
                fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar();
  @override
  Widget build(BuildContext context) => Container(
        width: 50,
        height: 50,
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
          child: const Icon(Icons.person_rounded, size: 32, color: AppColors.steel),
        ),
      );
}

class _NextCard extends StatelessWidget {
  final NextPrayer next;
  final Tr tr;
  final String lang;
  const _NextCard(
      {required this.next, required this.tr, required this.lang});

  @override
  Widget build(BuildContext context) {
    final remaining = next.time.difference(DateTime.now());
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 188),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 12)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(children: [
          // dusk sky
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.navy800,
                    AppColors.dusk1,
                    AppColors.dusk2,
                    AppColors.dusk3
                  ],
                  stops: [0.0, 0.4, 0.75, 1.0],
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: CustomPaint(
                painter: StarfieldPainter(color: AppColors.cream, density: 1.6, seed: 3)),
          ),
          // setting sun
          PositionedDirectional(
            end: 34,
            bottom: 58,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFD9A0),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFFFFC27A).withValues(alpha: 0.8),
                      blurRadius: 30,
                      spreadRadius: 8),
                ],
              ),
            ),
          ),
          // mosque silhouette
          const PositionedDirectional(
            end: -10,
            bottom: 0,
            width: 230,
            height: 110,
            child: CustomPaint(
              painter: MosqueSkylinePainter(
                color: Color(0xFF1A1433),
                windowColor: AppColors.goldLight,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(tr('next_prayer'),
                        style: const TextStyle(
                            color: AppColors.mist,
                            fontSize: 16,
                            fontWeight: FontWeight.w600)),
                  ),
                ]),
                const SizedBox(height: 4),
                Text(tr(next.key),
                    style: TextStyle(
                        fontFamily: lang == 'ar' ? null : 'serif',
                        color: AppColors.cream,
                        fontSize: 40,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        shadows: [Shadow(color: Colors.black38, blurRadius: 8)])),
                const SizedBox(height: 2),
                Text(fmtTime(next.time, lang),
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                        color: AppColors.goldLight,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.navy950.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.schedule_rounded, size: 18, color: AppColors.gold),
                    const SizedBox(width: 8),
                    Text('${tr('remaining')}  ',
                        style: const TextStyle(color: AppColors.mist, fontSize: 15)),
                    Text(fmtCountdown(remaining),
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                            color: AppColors.cream,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()])),
                  ]),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _Quick extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Quick(this.icon, this.label, this.onTap);
  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Column(children: [
              GoldRingIcon(icon),
              const SizedBox(height: 8),
              Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
            ]),
          ),
        ),
      );
}
