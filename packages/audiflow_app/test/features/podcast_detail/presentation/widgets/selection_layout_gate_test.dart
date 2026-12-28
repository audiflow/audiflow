import 'package:audiflow_app/features/podcast_detail/presentation/widgets/selection_layout_gate.dart';
import 'package:checks/checks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? selected;

  setUp(() => selected = null);

  Widget area(List<String> texts) => SelectionArea(
    onSelectionChanged: (content) => selected = content?.plainText,
    child: SelectionLayoutGate(
      child: Column(children: [for (final text in texts) Text(text)]),
    ),
  );

  Future<void> selectAll(WidgetTester tester) async {
    tester
        .state<SelectableRegionState>(find.byType(SelectableRegion))
        .selectAll(SelectionChangedCause.toolbar);
    await tester.pumpAndSettle();
  }

  testWidgets('a visible page selects all texts in screen order', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: area(['one', 'two'])));
    await tester.pumpAndSettle();

    await selectAll(tester);

    check(selected).equals('onetwo');
  });

  testWidgets('texts added and removed later follow the selection area', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: area(['one', 'two'])));
    await tester.pumpAndSettle();

    await tester.pumpWidget(MaterialApp(home: area(['one', 'two', 'three'])));
    await tester.pumpAndSettle();
    await selectAll(tester);
    check(selected).equals('onetwothree');

    await tester.pumpWidget(MaterialApp(home: area(['one'])));
    await tester.pumpAndSettle();
    await selectAll(tester);
    check(selected).equals('one');
    check(tester.takeException()).isNull();
  });

  testWidgets('texts changed under an opaque page select once revealed', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final texts = ValueNotifier(['one', 'two']);
    addTearDown(texts.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Navigator(
          key: navigatorKey,
          onDidRemovePage: (_) {},
          pages: [
            MaterialPage<void>(
              child: ValueListenableBuilder(
                valueListenable: texts,
                builder: (_, value, _) => area(value),
              ),
            ),
            const MaterialPage<void>(child: Text('cover')),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    check(tester.takeException()).isNull();

    texts.value = ['one', 'two', 'three'];
    await tester.pumpAndSettle();
    texts.value = ['one', 'two'];
    await tester.pumpAndSettle();
    check(tester.takeException()).isNull();

    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    await selectAll(tester);

    check(tester.takeException()).isNull();
    check(selected).equals('onetwo');
  });

  testWidgets('works without a selection area above', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SelectionLayoutGate(child: Text('plain'))),
    );

    check(find.text('plain').evaluate()).length.equals(1);
    check(tester.takeException()).isNull();
  });
}
