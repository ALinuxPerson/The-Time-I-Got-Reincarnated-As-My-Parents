import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/scenario_seed.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/models/models.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/services/sound_service.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/theme/omori_theme.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/widgets/life_stage_choice_stage.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/widgets/sketchy_widgets.dart';

void main() {
  late bool usedFallbackFonts;
  late bool soundWasEnabled;

  setUp(() {
    usedFallbackFonts = OmoriTheme.useSystemFallbackFonts;
    soundWasEnabled = SoundService.enabled;
    OmoriTheme.useSystemFallbackFonts = true;
    SoundService.enabled = false;
  });

  tearDown(() {
    OmoriTheme.useSystemFallbackFonts = usedFallbackFonts;
    SoundService.enabled = soundWasEnabled;
  });

  Scenario titled(String title) =>
      seedScenarios.firstWhere((scenario) => scenario.title == title);

  Future<List<String>> pumpStage(WidgetTester tester, Scenario scenario) async {
    final submitted = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 280,
              height: 440,
              child: SingleChildScrollView(
                child: LifeStageChoiceStage(
                  kind: lifeStageChoiceKindFor(scenario)!,
                  scenario: scenario,
                  contactName: 'Alex',
                  onSubmit: submitted.add,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return submitted;
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> finishPrompt(WidgetTester tester) async {
    await tester.ensureVisible(find.byType(TypewriterText));
    await tester.tap(find.byType(TypewriterText));
    await tester.pumpAndSettle();
  }

  test('gives each remaining life stage its own screen', () {
    const expected = {
      'Infancy': {LifeStageChoiceKind.cribside},
      'Early Childhood': {LifeStageChoiceKind.fridge},
      'Childhood': {LifeStageChoiceKind.backpackNote},
      'Pre-Teen': {null},
      'Teenager': {null},
      'Young Adult': {null},
      'Adulthood': {LifeStageChoiceKind.phoneCall, LifeStageChoiceKind.table},
    };
    for (final entry in expected.entries) {
      expect(
        seedScenarios
            .where((scenario) => scenario.ageStage == entry.key)
            .map(lifeStageChoiceKindFor)
            .toSet(),
        entry.value,
        reason: entry.key,
      );
    }
  });

  for (final scenario in seedScenarios.where(
    (scenario) => lifeStageChoiceKindFor(scenario) != null,
  )) {
    testWidgets('${scenario.title}: sends the original preset choice', (
      tester,
    ) async {
      final submitted = await pumpStage(tester, scenario);
      final reply = scenario.presetChoices.last;
      expect(find.text(reply), findsNothing);

      switch (lifeStageChoiceKindFor(scenario)) {
        case LifeStageChoiceKind.backpackNote:
          await tapText(tester, 'unfold the note');
        case LifeStageChoiceKind.phoneCall:
          await tapText(tester, 'answer');
        default:
      }
      await finishPrompt(tester);
      await tapText(tester, reply);

      expect(submitted, [reply]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('brings the replies in one after another', (tester) async {
    final scenario = titled('The 3:00 AM Crying');
    await pumpStage(tester, scenario);
    await tester.ensureVisible(find.byType(TypewriterText));
    await tester.tap(find.byType(TypewriterText));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    double opacityOf(String choice) => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.text(choice),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;

    expect(opacityOf(scenario.presetChoices.first), 1);
    expect(opacityOf(scenario.presetChoices.last), 0);
    await tester.pumpAndSettle();
    expect(scenario.presetChoices.map(opacityOf), everyElement(1));
  });

  testWidgets('allows silence as a reply across the table', (tester) async {
    final submitted = await pumpStage(tester, titled('The Unspoken Apology'));
    await finishPrompt(tester);
    await tapText(tester, '…  say nothing');
    expect(submitted, [silentReply]);
  });

  testWidgets('sends a trimmed custom reply, never a blank one', (
    tester,
  ) async {
    final submitted = await pumpStage(tester, titled('The 3:00 AM Crying'));
    await finishPrompt(tester);
    await tapText(tester, 'do something else…');

    final send = find.widgetWithIcon(IconButton, Icons.send_rounded);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(send).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '  I hold their hand.  ');
    await tester.pumpAndSettle();
    await tester.ensureVisible(send);
    await tester.tap(send);
    expect(submitted, ['I hold their hand.']);
    expect(tester.takeException(), isNull);
  });
}
