import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/core/utils/formatters.dart';
import 'package:kulak/core/widgets/money_text.dart';

void main() {
  testWidgets('formatRupiah merender string Rp 12.500 pada widget MoneyText', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MoneyText(amount: 12500),
        ),
      ),
    );

    expect(find.text('Rp 12.500'), findsOneWidget);
  });

  test('unit test fungsi formatRupiah untuk berbagai nilai nominal', () {
    expect(formatRupiah(12500), 'Rp 12.500');
    expect(formatRupiah(0), 'Rp 0');
    expect(formatRupiah(-12500), '-Rp 12.500');
  });
}
