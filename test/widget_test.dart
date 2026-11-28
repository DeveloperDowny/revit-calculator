import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:revitcalculator/calculator.dart';
import 'package:revitcalculator/main.dart';

void main() {
  test('formula: 25 kg item, 118 g gross, 4 g per gross', () {
    final r = calculateRevit(
      grossWeightG: 118,
      itemWeightKg: 25,
      revitPerGrossG: 4,
    );
    expect(fmt(r.gross), '211.86');
    expect(fmt(r.revitG), '847.46');
  });

  test('parsePositive rejects empty, zero and negative', () {
    expect(parsePositive(''), isNull);
    expect(parsePositive('0'), isNull);
    expect(parsePositive('-3'), isNull);
    expect(parsePositive('2,5'), 2.5);
  });

  testWidgets('calculate shows answer and adds to history', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const RevitApp());
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '118');
    await tester.enterText(fields.at(1), '25');
    await tester.tap(find.text('=  Calculate'));
    await tester.pumpAndSettle();

    expect(find.text('847.46 g'), findsOneWidget);

    await tester.tap(find.byTooltip('History'));
    await tester.pumpAndSettle();
    expect(find.text('847.46 g Revit'), findsOneWidget);
  });

  testWidgets('empty boxes show an error', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const RevitApp());
    await tester.tap(find.text('=  Calculate'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a number bigger than 0'), findsNWidgets(2));
  });
}
