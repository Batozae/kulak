import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/utils/formatters.dart';

void main() {
  group('RupiahInputFormatter', () {
    final formatter = RupiahInputFormatter();

    TextEditingValue apply(String input) {
      return formatter.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: input,
          selection: TextSelection.collapsed(offset: input.length),
        ),
      );
    }

    test('formats 1000 to 1.000 and 1000000 to 1.000.000 with cursor at end', () {
      final res1 = apply('1000');
      expect(res1.text, '1.000');
      expect(res1.selection.baseOffset, 5);

      final res2 = apply('1000000');
      expect(res2.text, '1.000.000');
      expect(res2.selection.baseOffset, 9);
    });

    test('strips non-digits and keeps empty text empty', () {
      final res = apply('Rp 25.000abc');
      expect(res.text, '25.000');
      expect(res.selection.baseOffset, 6);

      final empty = apply('');
      expect(empty.text, '');
      expect(empty.selection.baseOffset, 0);
    });

    test('parseRupiahInput and formatRupiahInput round-trip integers', () {
      expect(formatRupiahInput(1250000), '1.250.000');
      expect(parseRupiahInput('1.250.000'), 1250000);
      expect(parseRupiahInput(''), isNull);
    });
  });
}
