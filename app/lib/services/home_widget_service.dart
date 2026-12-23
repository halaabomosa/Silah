import 'package:home_widget/home_widget.dart';
import '../core/strings.dart';
import '../core/utils.dart';
import '../data/models.dart';

/// بيبعت المواقيت للويدجت (Android). الويدجت نفسه بيحسب "الصلاة القادمة" من
/// القيم دي، فبيفضل صح حتى لو التطبيق مقفول.
class HomeWidgetService {
  static Future<void> update(List<PrayerDay> days, Tr tr) async {
    try {
      var k = 0;
      final lines = StringBuffer();
      for (var di = 0; di < days.length && di < 2; di++) {
        for (final p in kPrayers) {
          final t = days[di].t[p]!;
          await HomeWidget.saveWidgetData<String>('t$k', '${t.millisecondsSinceEpoch}');
          await HomeWidget.saveWidgetData<String>('n$k', tr(p));
          if (di == 0) lines.writeln('${tr(p)}  ${fmtTime(t, tr.lang)}');
          k++;
        }
      }
      await HomeWidget.saveWidgetData<String>('list', lines.toString().trimRight());
      await HomeWidget.saveWidgetData<String>('title', tr('next_prayer'));
      await HomeWidget.updateWidget(
          name: 'PrayerWidgetProvider', androidName: 'PrayerWidgetProvider');
    } catch (_) {
      // الويدجت اختياري؛ أي خطأ هنا ميوقفش التطبيق
    }
  }
}
