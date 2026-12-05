import 'package:flutter_test/flutter_test.dart';
import 'package:saafera/util.dart';

void main() {
  test('rupees uses Indian digit grouping', () {
    expect(rupees(0), 'Free');
    expect(rupees(950), '₹950');
    expect(rupees(1200), '₹1,200');
    expect(rupees(123456), '₹1,23,456');
    expect(rupees(null), '—');
  });

  test('duration reads naturally', () {
    expect(duration(45), '45 min');
    expect(duration(60), '1 h');
    expect(duration(135), '2 h 15 min');
  });

  test('titleCase tidies slugs', () {
    expect(titleCase('hill_station'), 'Hill Station');
    expect(titleCase('day-trip'), 'Day Trip');
  });
}
