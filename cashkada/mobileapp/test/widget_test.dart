import 'package:cashkada/theme.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats pesos', () {
    expect(peso('11850.00'), '₱ 11,850.00');
    expect(peso(9600, decimals: false), '₱ 9,600');
  });
}
