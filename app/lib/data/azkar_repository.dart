import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'models.dart';

class AzkarRepository {
  Future<AzkarData> load() async {
    final raw = await rootBundle.loadString('assets/data/azkar.json');
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final cats = (j['categories'] as List)
        .map((c) => ZikrCategory(c['id'].toString(), c['ar'].toString(), c['en'].toString()))
        .toList();
    final items = (j['items'] as List)
        .map((e) => Zikr.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return AzkarData(cats, items);
  }
}
