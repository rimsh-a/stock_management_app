import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_management/screens/product_screen.dart';

void main() {
  testWidgets('product form returns the selected unit', (tester) async {
    Map<String, dynamic>? savedProduct;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                savedProduct = await showDialog<Map<String, dynamic>>(
                  context: context,
                  builder: (_) =>
                      const ProductFormDialog(categories: ['General']),
                );
              },
              child: const Text('Open product form'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open product form'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    expect(tester.widget<TextFormField>(fields.at(1)).controller?.text, '');
    await tester.enterText(fields.at(0), 'Flour');
    await tester.enterText(fields.at(1), 'kg');
    await tester.enterText(fields.at(2), '4.5');
    await tester.enterText(fields.at(3), '3');
    await tester.tap(find.text('Add Product'));
    await tester.pumpAndSettle();

    expect(savedProduct?['unit'], 'kg');
    expect(savedProduct?['category'], 'General');
  });
}
