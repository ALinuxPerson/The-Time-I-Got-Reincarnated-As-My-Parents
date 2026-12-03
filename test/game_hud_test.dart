import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/database_helper.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/scenario_seed.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/models/models.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/screens/game_screen.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/services/sound_service.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/theme/omori_theme.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/widgets/sketchy_widgets.dart';

void main() {
  testWidgets('centers the desktop HUD and keeps four stat bars on mobile', (
    tester,
  ) async {
    final database = DatabaseHelper.instance;
    final usedFallbackFonts = OmoriTheme.useSystemFallbackFonts;
    DatabaseHelper.instance = _GameHudDatabase();
    OmoriTheme.useSystemFallbackFonts = true;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 720);
    addTearDown(() {
      DatabaseHelper.instance = database;
      OmoriTheme.useSystemFallbackFonts = usedFallbackFonts;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const MaterialApp(home: GameScreen(sessionId: 1)));
    await tester.pump();

    final pill = find.text('age 15 · happy');
    final character = find.byWidgetPredicate(
      (widget) =>
          widget is ArtworkImage &&
          widget.assetPath ==
              'assets/images/window/undisclosed_teen_happy.webp',
    );
    final bars = find.byType(LinearProgressIndicator);
    expect(
      tester.getCenter(find.byTooltip('No response yet')).dx,
      lessThan(tester.getCenter(find.byTooltip('Life Board')).dx),
    );
    expect(
      tester
          .widget<WindowSceneBackground>(find.byType(WindowSceneBackground))
          .dimmed,
      isTrue,
    );
    expect(
      find.ancestor(
        of: character,
        matching: find.byWidgetPredicate(
          (widget) => widget is Opacity && widget.opacity < 1,
        ),
      ),
      findsNothing,
    );
    expect(tester.getCenter(pill).dx, tester.getCenter(character).dx);
    expect(
      tester.getTopLeft(character).dy,
      greaterThan(tester.getBottomLeft(bars.last).dy),
    );
    expect(
      tester.widgetList<LinearProgressIndicator>(bars).map((bar) => bar.value),
      [0.96, 0.78, 0, 1],
    );
    for (var index = 1; index < 4; index++) {
      expect(
        tester.getCenter(bars.at(index)).dy,
        greaterThan(tester.getCenter(bars.at(index - 1)).dy),
      );
    }

    tester.view.physicalSize = const Size(360, 740);
    await tester.pump();
    expect(bars, findsNWidgets(4));
    // Character first, then the age and stats beside it.
    final portrait = find.byType(StandingCharacter);
    expect(
      tester.getTopRight(portrait).dx,
      lessThan(tester.getTopLeft(pill).dx),
    );
    expect(
      tester.getTopRight(portrait).dx,
      lessThan(tester.getTopLeft(bars.first).dx),
    );
    expect(
      tester.getBottomLeft(portrait).dy,
      greaterThan(tester.getBottomLeft(bars.last).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the recorded source next to the Life Board', (tester) async {
    final database = DatabaseHelper.instance;
    final usedFallbackFonts = OmoriTheme.useSystemFallbackFonts;
    OmoriTheme.useSystemFallbackFonts = true;
    addTearDown(() {
      DatabaseHelper.instance = database;
      OmoriTheme.useSystemFallbackFonts = usedFallbackFonts;
    });

    for (final (generatedByAi, tooltip, icon) in [
      (true, 'AI-generated response', Icons.auto_awesome_rounded),
      (false, 'Offline response', Icons.cloud_off_outlined),
      (null, 'Response source unavailable', Icons.auto_awesome_outlined),
    ]) {
      DatabaseHelper.instance = _GameHudDatabase(
        lastAnalysis: AiAnalysis(
          decisionId: 1,
          interpretation: 'A defining moment.',
          childReaction: 'They smile.',
          generatedByAi: generatedByAi,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: const GameScreen(sessionId: 1)),
      );
      await tester.pump();
      final status = find.byTooltip(tooltip);
      expect(status, findsOneWidget);
      expect(
        find.descendant(of: status, matching: find.byIcon(icon)),
        findsOneWidget,
      );
      expect(
        tester.getCenter(status).dx,
        lessThan(tester.getCenter(find.byTooltip('Life Board')).dx),
      );
    }
  });

  testWidgets('shuffles the replies between visits', (tester) async {
    final database = DatabaseHelper.instance;
    final usedFallbackFonts = OmoriTheme.useSystemFallbackFonts;
    final soundWasEnabled = SoundService.enabled;
    DatabaseHelper.instance = _GameHudDatabase();
    OmoriTheme.useSystemFallbackFonts = true;
    SoundService.enabled = false;
    addTearDown(() {
      DatabaseHelper.instance = database;
      OmoriTheme.useSystemFallbackFonts = usedFallbackFonts;
      SoundService.enabled = soundWasEnabled;
    });

    final orders = <String>{};
    for (var visit = 0; visit < 12; visit++) {
      await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: const GameScreen(sessionId: 1)),
      );
      await tester.pump();
      await tester.tap(find.byType(TypewriterText));
      await tester.pumpAndSettle();
      final replies = tester.widgetList<Text>(
        find.descendant(
          of: find.byType(TextButton),
          matching: find.byType(Text),
        ),
      );
      expect(replies, hasLength(4));
      orders.add(replies.map((reply) => reply.data).join('|'));
    }

    // Twelve identical shuffles of four replies is effectively impossible.
    expect(orders.length, greaterThan(1));
  });

  testWidgets('words the scenario for the chosen sex', (tester) async {
    final database = DatabaseHelper.instance;
    final usedFallbackFonts = OmoriTheme.useSystemFallbackFonts;
    final soundWasEnabled = SoundService.enabled;
    DatabaseHelper.instance = _GameHudDatabase(sex: 'Female');
    OmoriTheme.useSystemFallbackFonts = true;
    SoundService.enabled = false;
    addTearDown(() {
      DatabaseHelper.instance = database;
      OmoriTheme.useSystemFallbackFonts = usedFallbackFonts;
      SoundService.enabled = soundWasEnabled;
    });

    await tester.pumpWidget(const MaterialApp(home: GameScreen(sessionId: 1)));
    await tester.pump();
    await tester.tap(find.byType(TypewriterText));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Throw a dry towel over her shoulders'),
      findsOneWidget,
    );
  });
}

class _GameHudDatabase implements DatabaseHelper {
  _GameHudDatabase({this.sex = 'Unspecified', this.lastAnalysis});

  final String sex;
  final AiAnalysis? lastAnalysis;

  @override
  Future<GameSession?> getSession(int sessionId) async => GameSession(
    sessionId: sessionId,
    playerId: 1,
    targetAge: 18,
    status: 'in_progress',
    happiness: 96,
    health: 78,
    smarts: 0,
    ambition: 100,
    createdAt: DateTime(2026),
  );

  @override
  Future<Player?> getPlayer(int playerId) async => Player(
    playerId: playerId,
    name: 'Rene',
    sex: sex,
    age: 18,
    dreamSelfSummary: 'Write a novel.',
    createdAt: DateTime(2026),
  );

  @override
  Future<List<Scenario>> getScenariosForTargetAge(int targetAge) async => [
    if (lastAnalysis != null) seedScenarios.first,
    seedScenarios.firstWhere(
      (scenario) => scenario.title == 'Past Curfew in the Rain',
    ),
  ];

  @override
  Future<List<DecisionWithDetails>> getDecisionsForSession(
    int sessionId,
  ) async => [
    if (lastAnalysis case final analysis?)
      DecisionWithDetails(
        decision: Decision(
          sessionId: sessionId,
          scenarioId: 1,
          choiceText: 'Sit beside the crib.',
          ageAtDecision: 1,
          createdAt: DateTime(2026),
        ),
        scenario: seedScenarios.first,
        analysis: analysis,
      ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
