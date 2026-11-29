import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vetmatch/features/common/place_field.dart';

void main() {
  String? chosen = 'Hatay';

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                PlaceField(
                  label: 'İl',
                  places: const ['Hatay', 'Zonguldak'],
                  initial: 'Hatay',
                  onSelected: (v) => chosen = v,
                ),
                const Spacer(),
                const TextField(key: Key('other')),
              ],
            ),
          ),
        ),
      );

  String boxText(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField).first).controller!.text;

  testWidgets('tapping empties the box, leaving puts the choice back', (tester) async {
    await pump(tester);
    expect(boxText(tester), 'Hatay');

    await tester.tap(find.byType(TextField).first);
    await tester.pumpAndSettle();
    expect(boxText(tester), '');

    await tester.enterText(find.byType(TextField).first, 'zon');
    await tester.tap(find.byKey(const Key('other')));
    await tester.pumpAndSettle();
    expect(boxText(tester), 'Hatay');
  });

  testWidgets('typing and picking selects the new place', (tester) async {
    await pump(tester);
    await tester.tap(find.byType(TextField).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'zon');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zonguldak').last);
    await tester.pumpAndSettle();
    expect(chosen, 'Zonguldak');
    expect(boxText(tester), 'Zonguldak');
  });
}
