part of 'responsive_audit_test.dart';

const _wizardNames = ['welcome', 'name', 'sex', 'age', 'dream-self'];
const _introNames = [
  'white-space-at-the-crosswalk',
  'the-last-thought',
  'crosswalk-accident',
  'rewind-and-parents-meet',
  'parents-grow-closer',
  'parents-start-family',
  'rebirth',
];

String _slug(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');

Case _wizard(
  String name,
  int step, {
  Steps? after,
  int? beat,
  bool duringRebirth = false,
  String? pending,
}) => Case(
  name,
  () => _Db(pending: pending),
  () => const OnboardingScreen(),
  (tester) async {
    await _onboardTo(tester, step, beat: beat, duringRebirth: duringRebirth);
    await after?.call(tester);
  },
  false,
  !duringRebirth,
);

Future<void> _draft(WidgetTester tester, String text) async {
  final field = find.byType(TextField).last;
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await _settle(tester, 4);
  await tester.ensureVisible(field);
}

Case _scenarioCapture(
  int index,
  String state, {
  Steps? steps,
  String? pending,
}) {
  final scenario = _run[index];
  final order = (index + 1).toString().padLeft(2, '0');
  return Case(
    'game/$order-${_slug(scenario.title)}/$state',
    () => _Db(
      scenarios: [scenario, if (index + 1 < _run.length) _run[index + 1]],
      pending: pending,
    ),
    () => const GameScreen(sessionId: 1),
    (tester) async {
      await _skipText(tester);
      await steps?.call(tester);
    },
  );
}

Iterable<Case> _scenarioCaptures(int index) sync* {
  final scenario = _run[index];
  final kind = lifeStageChoiceKindFor(scenario);
  final opening = switch (kind) {
    LifeStageChoiceKind.backpackNote => 'unfold the note',
    LifeStageChoiceKind.phoneCall => 'answer',
    _ => scenario.ageStage == 'Young Adult' ? 'what do you do?' : null,
  };
  final custom = switch (kind) {
    LifeStageChoiceKind.cribside => 'do something else…',
    LifeStageChoiceKind.fridge => 'write your own slip…',
    LifeStageChoiceKind.backpackNote => 'write your own…',
    LifeStageChoiceKind.table => 'say something else…',
    LifeStageChoiceKind.phoneCall => 'say it your way…',
    null => opening == null ? null : 'write your own...',
  };
  Future<void> open(WidgetTester tester) async {
    if (opening == null) return;
    await _tap(tester, find.text(opening));
    await _skipText(tester);
    expect(find.text(scenario.presetChoices.first), findsOneWidget);
  }

  Future<void> submit(WidgetTester tester, String label) async {
    await open(tester);
    await _tap(tester, find.text(label));
  }

  yield _scenarioCapture(index, switch (kind) {
    LifeStageChoiceKind.backpackNote => 'note-folded',
    LifeStageChoiceKind.phoneCall => 'call-ringing',
    _ => opening == null ? 'scene' : 'choices-collapsed',
  });
  if (opening != null) {
    yield _scenarioCapture(index, switch (kind) {
      LifeStageChoiceKind.backpackNote => 'note-unfolded',
      LifeStageChoiceKind.phoneCall => 'call-answered',
      _ => 'choices-expanded',
    }, steps: open);
  }
  yield _scenarioCapture(
    index,
    'custom-reply',
    steps: (tester) async {
      await open(tester);
      if (custom != null) await _tap(tester, find.text(custom));
      await _draft(tester, 'Tell me what you need right now. I’m here.');
    },
  );

  final replies = [
    for (final (i, choice) in scenario.presetChoices.indexed)
      ('reaction-choice-${i + 1}', choice),
    if (kind == LifeStageChoiceKind.table)
      ('reaction-silence', '…  say nothing'),
  ];
  for (final (name, choice) in replies) {
    yield _scenarioCapture(
      index,
      name,
      steps: (tester) async {
        await submit(tester, choice);
        await _skipText(tester);
        expect(
          find.text(index == _run.length - 1 ? 'age 30 →' : 'continue →'),
          findsOneWidget,
        );
      },
    );
  }
  if (index == 0) {
    yield _scenarioCapture(
      index,
      'reply-processing',
      pending: 'choice',
      steps: (tester) async {
        await submit(tester, scenario.presetChoices.first);
        expect(find.byKey(const ValueKey('stage_submitting')), findsOneWidget);
      },
    );
  }
}

Future<void> _boardDialog(WidgetTester tester, String label) async {
  final viewerFinder = find.byType(InteractiveViewer);
  final controller = tester
      .widget<InteractiveViewer>(viewerFinder)
      .transformationController!;
  final target = find.descendant(of: viewerFinder, matching: find.text(label));
  final delta = tester.getCenter(viewerFinder) - tester.getCenter(target);
  controller.value = controller.value.clone()
    ..setTranslationRaw(
      controller.value.getTranslation().x + delta.dx,
      controller.value.getTranslation().y + delta.dy,
      0,
    );
  await tester.pump();
  await tester.tap(target.hitTestable());
  await _settle(tester, 4);
  expect(find.byType(Dialog), findsOneWidget);
}

Future<void> _boardOverview(WidgetTester tester) async {
  final finder = find.byType(InteractiveViewer);
  final viewer = tester.widget<InteractiveViewer>(finder);
  final viewport = tester.getSize(finder);
  final board = tester.getSize(find.byWidget(viewer.child!));
  final scale = viewer.minScale;
  viewer.transformationController!.value = Matrix4.identity()
    ..setEntry(0, 0, scale)
    ..setEntry(1, 1, scale)
    ..setTranslationRaw(
      (viewport.width - board.width * scale) / 2,
      (viewport.height - board.height * scale) / 2,
      0,
    );
  await tester.pump();
}

Case _captureBoard(
  String state, {
  bool live = false,
  String endingType = 'dream_not_achieved',
  Steps? after,
}) => Case(
  'life-board/$state',
  () => _Db(
    name: _name,
    endingType: endingType,
    scenarios: _run,
    decisions: [for (var i = 0; i < 4; i++) _decided(_run[i], i + 1)],
  ),
  () =>
      live ? const GameScreen(sessionId: 1) : const RoadmapScreen(sessionId: 1),
  (tester) async {
    if (live) {
      await _tap(tester, find.byTooltip('Life Board'));
      await _settle(tester, 4);
    }
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await after?.call(tester);
  },
);

const _endingLabels = ['who-they-became', 'the-rain-returns', 'what-remains'];
const _outcomes = {
  'dream-achieved': 'dream_achieved',
  'dream-unfulfilled': 'dream_not_achieved',
};

final _screenshotCases = <Case>[
  Case(
    'title/new-game',
    () => _Db(saved: false, past: 0),
    () => const HomeScreen(),
  ),
  Case('title/saved-game', () => _Db(), () => const HomeScreen()),
  Case('title/loading', () => _Db(pending: 'title'), () => const HomeScreen()),
  Case('settings/story-engine', () => _Db(), () => const SettingsScreen()),
  Case(
    'settings/story-engine-editing',
    () => _Db(),
    () => const SettingsScreen(),
    (tester) => _draft(tester, 'sample-key'),
  ),
  Case('past-lives/empty', () => _Db(past: 0), () => const PastLivesScreen()),
  Case(
    'past-lives/completed-lives',
    () => _Db(),
    () => const PastLivesScreen(),
  ),
  Case(
    'past-lives/loading',
    () => _Db(pending: 'album'),
    () => const PastLivesScreen(),
  ),
  for (final (step, name) in _wizardNames.indexed)
    _wizard('onboarding/${step + 1}-$name', step),
  for (final (step, name, invalidInput, error) in [
    (1, 'name', null, 'please write your name.'),
    (2, 'sex', null, 'please select an option.'),
    (3, 'age', '9', 'enter an age between 10 and 30.'),
    (4, 'dream-self', null, 'describe your dream self in a short sentence.'),
  ])
    _wizard(
      'onboarding/${step + 1}-$name-validation',
      step,
      after: (tester) async {
        if (invalidInput != null) await _draft(tester, invalidInput);
        await _press(tester, step == 4 ? 'step into the rain →' : 'next →');
        expect(find.text(error), findsOneWidget);
      },
    ),
  for (final (step, text) in [(1, _name), (3, '30'), (4, _dream)])
    _wizard(
      'onboarding/${step + 1}-${_wizardNames[step]}-editing',
      step,
      after: (tester) => _draft(tester, text),
    ),
  for (final option in ['Male', 'Female', 'Non-binary', 'Would rather not say'])
    _wizard(
      'onboarding/3-sex-selected-${_slug(option)}',
      2,
      after: (tester) => _tap(tester, find.text(option)),
    ),
  _wizard(
    'onboarding/5-dream-self-saving',
    4,
    pending: 'onboarding',
    after: (tester) async {
      await _draft(tester, _dream);
      await _press(tester, 'step into the rain →');
      expect(find.text('remembering...'), findsOneWidget);
    },
  ),
  for (final (beat, name) in _introNames.indexed)
    _wizard('intro/${beat + 1}-$name', 5, beat: beat),
  _wizard('intro/7-rebirth-animation', 5, beat: 6, duringRebirth: true),
  Case(
    'game/loading',
    () => _Db(pending: 'session'),
    () => const GameScreen(sessionId: 1),
  ),
  Case('game/no-scenarios', () => _Db(), () => const GameScreen(sessionId: 1)),
  for (final (layout, scenario) in [
    ('daylight', 'Clinging at the School Gate'),
    ('messages', 'Past Curfew in the Rain'),
  ])
    for (final (source, generatedByAi, tooltip) in [
      ('ai', true, 'AI-generated response'),
      ('offline', false, 'Offline response'),
      ('unknown', null, 'Response source unavailable'),
    ])
      Case(
        'game/response-source/$layout-$source',
        () => _Db(
          scenarios: [_run.first, _titled(scenario)],
          decisions: [_decided(_run.first, 1, generatedByAi: generatedByAi)],
        ),
        () => const GameScreen(sessionId: 1),
        (tester) async {
          await _skipText(tester);
          expect(find.byTooltip(tooltip), findsOneWidget);
        },
      ),
  for (var i = 0; i < _run.length; i++) ..._scenarioCaptures(i),
  Case(
    'life-board/loading',
    () => _Db(pending: 'board'),
    () => const RoadmapScreen(sessionId: 1),
  ),
  _captureBoard('live', live: true),
  _captureBoard('live-zoomed-out', live: true, after: _boardOverview),
  for (final (name, label) in [
    ('birth', 'Start'),
    ('completed-milestone', '4'),
    ('current-milestone', '5'),
    ('upcoming-milestone', '6'),
    ('the-rain', 'The Rain'),
  ])
    _captureBoard(
      'live-$name-dialog',
      live: true,
      after: (tester) => _boardDialog(tester, label),
    ),
  for (final outcome in _outcomes.entries) ...[
    _captureBoard('finished-${outcome.key}', endingType: outcome.value),
    _captureBoard(
      'finished-${outcome.key}-ending-dialog',
      endingType: outcome.value,
      after: (tester) async {
        await _tap(tester, find.textContaining('read it'));
        expect(find.byType(Dialog), findsOneWidget);
      },
    ),
  ],
  _captureBoard(
    'finished-milestone-dialog',
    after: (tester) => _boardDialog(tester, '8'),
  ),
  _captureBoard('finished-zoomed-out', after: _boardOverview),
  Case(
    'ending/gathering-years',
    () => _Db(pending: 'ending'),
    () => const EndingScreen(sessionId: 1),
    (tester) async =>
        expect(find.textContaining('Gathering all the years'), findsOneWidget),
  ),
  for (final outcome in _outcomes.entries)
    for (final (beat, label) in _endingLabels.indexed)
      Case(
        'ending/${outcome.key}/${beat + 1}-$label',
        () => _Db(endingType: outcome.value),
        () => const EndingScreen(sessionId: 1),
        (tester) async {
          await _skipText(tester);
          for (var i = 0; i < beat; i++) {
            await _press(tester, 'Continue');
            await _skipText(tester);
          }
        },
      ),
];
