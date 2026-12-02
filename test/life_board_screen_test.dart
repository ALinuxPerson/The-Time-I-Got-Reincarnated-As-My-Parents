import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/scenario_seed.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/models/models.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/screens/live_roadmap_screen.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/services/sound_service.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/theme/omori_theme.dart';

void main() {
  testWidgets('opens directly on the Life Board and shows a saved choice', (
    tester,
  ) async {
    final usedFallbackFonts = OmoriTheme.useSystemFallbackFonts;
    final soundWasEnabled = SoundService.enabled;
    OmoriTheme.useSystemFallbackFonts = true;
    SoundService.enabled = false;
    addTearDown(() {
      OmoriTheme.useSystemFallbackFonts = usedFallbackFonts;
      SoundService.enabled = soundWasEnabled;
    });

    final createdAt = DateTime(2026);
    final scenario = seedScenarios.first;
    final choice = scenario.presetChoices.first;
    await tester.pumpWidget(
      MaterialApp(
        home: LiveRoadmapScreen(
          player: Player(
            name: 'Alex',
            age: 20,
            dreamSelfSummary: 'Write a novel.',
            createdAt: createdAt,
          ),
          session: GameSession(
            playerId: 1,
            targetAge: 20,
            status: 'in_progress',
            createdAt: createdAt,
          ),
          scenarios: [scenario],
          milestoneAges: const [1],
          decisions: [
            DecisionWithDetails(
              scenario: scenario,
              decision: Decision(
                sessionId: 1,
                scenarioId: 1,
                choiceText: choice,
                ageAtDecision: 1,
                createdAt: createdAt,
              ),
            ),
          ],
        ),
      ),
    );

    expect(find.text('Alex’s Life Board'), findsOneWidget);
    expect(find.text('Story Map'), findsNothing);
    expect(find.text('Memory Journal'), findsNothing);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    expect(find.text('“$choice”'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
