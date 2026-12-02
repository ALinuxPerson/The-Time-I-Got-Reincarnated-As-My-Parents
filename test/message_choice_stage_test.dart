import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/scenario_seed.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/widgets/message_choice_stage.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/widgets/sketchy_widgets.dart';

void main() {
  testWidgets('reveals replies and sends the original preset choice', (
    tester,
  ) async {
    final scenario = seedScenarios.firstWhere(
      (scenario) => scenario.ageStage == 'Pre-Teen',
    );
    final submitted = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: 540,
              child: MessageChoiceStage(
                scenario: scenario,
                contactName: 'Alex',
                onSubmit: submitted.add,
              ),
            ),
          ),
        ),
      ),
    );

    final reply = scenario.presetChoices.first;
    final panel = find.descendant(
      of: find.byType(MessageChoiceStage),
      matching: find.byType(Material),
    ).first;
    expect(tester.widget<Material>(panel).color?.a, 1.0);
    expect(find.text('Alex'), findsOneWidget);
    expect(find.byType(ClipOval), findsOneWidget);
    expect(find.text(reply), findsNothing);
    await tester.tap(find.byType(TypewriterText));
    await tester.pumpAndSettle();
    expect(find.text(scenario.description), findsOneWidget);
    expect(
      tester.getCenter(find.text(reply)).dx,
      greaterThan(tester.getCenter(find.text(scenario.description)).dx),
    );
    await tester.ensureVisible(find.text(reply));
    await tester.tap(find.text(reply));
    expect(submitted, [reply]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('enables sending only when a custom reply has text', (
    tester,
  ) async {
    final scenario = seedScenarios.firstWhere(
      (scenario) => scenario.ageStage == 'Teenager',
    );
    final submitted = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 260,
              height: 480,
              child: MessageChoiceStage(
                scenario: scenario,
                contactName: 'Alex',
                onSubmit: submitted.add,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TypewriterText));
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    final send = find.widgetWithIcon(IconButton, Icons.send_rounded);
    final composerPosition = tester.getCenter(field);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(tester.getCenter(field), composerPosition);
    await tester.enterText(field, '   ');
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(send).onPressed, isNull);

    await tester.enterText(field, '  I am listening.  ');
    await tester.pumpAndSettle();
    await tester.tap(send);
    expect(submitted, ['I am listening.']);
    expect(tester.takeException(), isNull);
  });
}
