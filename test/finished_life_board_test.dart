import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/database_helper.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/scenario_seed.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/models/models.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/screens/roadmap_screen.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/services/sound_service.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/theme/omori_theme.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/widgets/sketchy_widgets.dart';

void main() {
  testWidgets('shows a finished life, with its ending, on the Life Board', (
    tester,
  ) async {
    final database = DatabaseHelper.instance;
    final usedFallbackFonts = OmoriTheme.useSystemFallbackFonts;
    final soundWasEnabled = SoundService.enabled;
    DatabaseHelper.instance = _FinishedLifeDatabase();
    OmoriTheme.useSystemFallbackFonts = true;
    SoundService.enabled = false;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(() {
      DatabaseHelper.instance = database;
      OmoriTheme.useSystemFallbackFonts = usedFallbackFonts;
      SoundService.enabled = soundWasEnabled;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(home: RoadmapScreen(sessionId: 1)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alex’s Life Board'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('MEMORY TIMELINE'), findsNothing);
    expect(find.text('Live Another Life'), findsOneWidget);
    expect(find.text('Return to Title'), findsOneWidget);

    await tester.tap(find.text('Ending A • Dream achieved — read it'));
    await tester.pumpAndSettle();
    expect(find.text('She wrote the novel.'), findsOneWidget);
    expect(find.text('Live it fully.'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(ArtworkImage), findsNothing);
    expect(find.textContaining('Pick her up'), findsOneWidget);
    expect(find.text('She settles.'), findsOneWidget);
    expect(find.byType(StatDeltaChips), findsOneWidget);
    expect(find.textContaining('You have work in three hours'), findsNothing);
    expect(find.text('A warm choice.'), findsNothing);
    expect(find.text('That night stayed with her.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _FinishedLifeDatabase implements DatabaseHelper {
  @override
  Future<FullRoadmapView?> getFullRoadmap(int sessionId) async {
    final createdAt = DateTime(2026);
    return FullRoadmapView(
      player: Player(
        name: 'Alex',
        sex: 'Female',
        age: 20,
        dreamSelfSummary: 'Write a novel.',
        createdAt: createdAt,
      ),
      session: GameSession(
        playerId: 1,
        targetAge: 20,
        status: 'completed',
        createdAt: createdAt,
      ),
      roadmap: StoryRoadmap(
        sessionId: 1,
        generatedStory: 'She wrote the novel.',
        endingType: 'dream_achieved',
        moralReflection: 'Live it fully.',
        createdAt: createdAt,
      ),
      events: [
        StoryEventWithDetails(
          event: const StoryEvent(
            roadmapId: 1,
            decisionId: 1,
            sequenceOrder: 1,
            eventSummary: 'That night stayed with her.',
          ),
          decisionDetails: DecisionWithDetails(
            scenario: seedScenarios.first,
            decision: Decision(
              decisionId: 1,
              sessionId: 1,
              scenarioId: 1,
              choiceText: 'Pick her up.',
              ageAtDecision: 1,
              createdAt: createdAt,
            ),
            analysis: const AiAnalysis(
              decisionId: 1,
              interpretation: 'A warm choice.',
              childReaction: 'She settles.',
            ),
          ),
        ),
      ],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
