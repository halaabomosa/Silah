class City {
  final String id, ar, en;
  final double lat, lng;
  const City(this.id, this.ar, this.en, this.lat, this.lng);
}

const kCities = <City>[
  City('cairo', 'القاهرة', 'Cairo', 30.0444, 31.2357),
  City('giza', 'الجيزة', 'Giza', 30.0131, 31.2089),
  City('alex', 'الإسكندرية', 'Alexandria', 31.2001, 29.9187),
  City('damietta', 'دمياط', 'Damietta', 31.4165, 31.8133),
  City('mansoura', 'المنصورة', 'Mansoura', 31.0409, 31.3785),
  City('tanta', 'طنطا', 'Tanta', 30.7865, 31.0004),
  City('portsaid', 'بورسعيد', 'Port Said', 31.2653, 32.3019),
  City('suez', 'السويس', 'Suez', 29.9668, 32.5498),
  City('luxor', 'الأقصر', 'Luxor', 25.6872, 32.6396),
  City('aswan', 'أسوان', 'Aswan', 24.0889, 32.8998),
  City('makkah', 'مكة المكرمة', 'Makkah', 21.3891, 39.8579),
  City('madinah', 'المدينة المنورة', 'Madinah', 24.5247, 39.5692),
  City('riyadh', 'الرياض', 'Riyadh', 24.7136, 46.6753),
  City('dubai', 'دبي', 'Dubai', 25.2048, 55.2708),
];

City? cityById(String id) {
  for (final c in kCities) {
    if (c.id == id) return c;
  }
  return null;
}
