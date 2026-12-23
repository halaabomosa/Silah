import 'dart:math';

const _kaabaLat = 21.4225;
const _kaabaLng = 39.8262;

/// زاوية القبلة (0-360) من الشمال الحقيقي.
double qiblaBearing(double lat, double lng) {
  final p1 = lat * pi / 180;
  final p2 = _kaabaLat * pi / 180;
  final dl = (_kaabaLng - lng) * pi / 180;
  final y = sin(dl) * cos(p2);
  final x = cos(p1) * sin(p2) - sin(p1) * cos(p2) * cos(dl);
  final deg = atan2(y, x) * 180 / pi;
  return (deg + 360) % 360;
}
