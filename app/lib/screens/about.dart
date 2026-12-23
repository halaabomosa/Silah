import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/ornaments.dart';
import '../core/widgets.dart';
import '../data/providers.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider);
    return IslamicBackdrop(
      mosque: true,
      mosqueHeight: 120,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(tr('about'))),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 140), children: [
          const Center(
            child: SizedBox(
                width: 64, height: 72, child: CustomPaint(painter: ArchLogoPainter())),
          ),
          const SizedBox(height: 10),
          Text(tr('app_name'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          AppCard(child: Text(tr('about_body'), style: const TextStyle(fontSize: 16, height: 1.6))),
          SectionTitle(tr('sources')),
          AppCard(child: Text(tr('sources_body'), style: const TextStyle(fontSize: 15, height: 1.6))),
          SectionTitle(tr('azkar')),
          AppCard(child: Text(tr('reviewed_note'), style: const TextStyle(fontSize: 15, height: 1.6))),
        ]),
      ),
    );
  }
}

class BatteryScreen extends ConsumerWidget {
  const BatteryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider);
    return IslamicBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(tr('battery_title'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Center(child: GoldRingIcon(Icons.battery_saver_rounded, size: 72)),
          const SizedBox(height: 18),
          AppCard(child: Text(tr('battery_body'), style: const TextStyle(fontSize: 17, height: 1.8))),
        ]),
      ),
    );
  }
}
