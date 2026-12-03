import 'package:flutter_test/flutter_test.dart';
import 'package:project8/data/models.dart';

void main() {
  test('patient initials', () {
    const p = Patient(name: 'Kamala Devi', age: 78, gender: 'Female', condition: '', bloodGroup: 'B+');
    expect(p.initials, 'KD');
  });
}
