import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:local_notifier_example/main.dart';

void main() {
  testWidgets('create, report callbacks and destroy notifications', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    final example = localNotifier.listeners
        .whereType<LocalNotification>()
        .single;
    expect(find.text(example.identifier), findsOneWidget);
    expect(example.actions!.map((a) => a.text), ['Yes', 'No']);

    example.onClickAction!(1);
    await tester.pump();
    expect(
      find.text('onClickAction ${example.identifier} - 1'),
      findsOneWidget,
    );

    await tester.tap(find.text('New notification'));
    await tester.pump();
    expect(find.text('show'), findsNWidgets(2));
    expect(find.text('close'), findsNWidgets(2));
    await tester.tap(find.text('destroy').first);
    await tester.pumpAndSettle();
    expect(localNotifier.listeners, isNot(contains(example)));
    expect(find.text('destroy'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(localNotifier.hasListeners, isFalse);
  });
}
