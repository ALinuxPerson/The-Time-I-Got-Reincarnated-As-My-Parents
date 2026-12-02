// Responsive layout audit: renders every screen at many window sizes.
//
// Not part of `flutter test`. Run it with:
//
//   flutter test tool/responsive_audit_test.dart \
//     --dart-define=AUDIT_OUT=/some/dir \
//     --dart-define=FLUTTER_ROOT=/path/to/flutter
//
// AUDIT_OUT/fonts must hold the PatrickHand and VT323 .ttf files that
// google_fonts cached on a device (see the app's Application Support folder).
// Results go to AUDIT_OUT/report.jsonl and AUDIT_OUT/shots/*.png.
// Optional: --dart-define=AUDIT_ONLY=<regex over "state@device">,
// --dart-define=AUDIT_PERSONA=short.

// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/database_helper.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/scenario_seed.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/models/models.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/models/pronouns.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/screens/ending_screen.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/screens/game_screen.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/screens/home_screen.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/screens/onboarding_screen.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/screens/past_lives_screen.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/screens/roadmap_screen.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/screens/settings_screen.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/services/ai_service.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/services/sound_service.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/theme/omori_theme.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/widgets/sketchy_widgets.dart';

const _out = String.fromEnvironment('AUDIT_OUT');
const _flutterRoot = String.fromEnvironment('FLUTTER_ROOT');
const _only = String.fromEnvironment('AUDIT_ONLY');

// ---------------------------------------------------------------- devices

class Device {
  const Device(
    this.id,
    this.width,
    this.height, {
    this.insets = EdgeInsets.zero,
    this.textScale = 1,
    this.keyboard = 0,
    this.touch = true,
  });
  final String id;
  final double width;
  final double height;
  final EdgeInsets insets;
  final double textScale;
  final double keyboard;
  final bool touch;

  Device scaled(double scale) => Device(
    '$id-text${(scale * 100).round()}',
    width,
    height,
    insets: insets,
    textScale: scale,
    touch: touch,
  );

  Device typing(double keyboardHeight) => Device(
    '$id-keyboard',
    width,
    height,
    insets: insets,
    keyboard: keyboardHeight,
    touch: touch,
  );
}

const _portrait = EdgeInsets.only(top: 47, bottom: 34);
const _landscape = EdgeInsets.fromLTRB(47, 0, 47, 21);
const _smallStatus = EdgeInsets.only(top: 20);

const phoneSE = Device('phone-320x568', 320, 568, insets: _smallStatus);
const phoneAndroid = Device('phone-360x740', 360, 740, insets: _portrait);
const phone = Device('phone-390x844', 390, 844, insets: _portrait);
const phoneMax = Device('phone-430x932', 430, 932, insets: _portrait);
const landSE = Device('land-568x320', 568, 320);
const landAndroid = Device('land-740x360', 740, 360, insets: _landscape);
const landPhone = Device('land-844x390', 844, 390, insets: _landscape);
const foldable = Device('fold-673x841', 673, 841);
const tablet = Device('tablet-768x1024', 768, 1024, insets: _smallStatus);
const tabletLand = Device('tablet-1024x768', 1024, 768, insets: _smallStatus);
const tabletPro = Device('tablet-1024x1366', 1024, 1366, insets: _smallStatus);
const splitView = Device('split-507x1024', 507, 1024, insets: _smallStatus);
const winTiny = Device('win-400x300', 400, 300, touch: false);
const winDefault = Device('win-800x600', 800, 600, touch: false);
const laptop = Device('desk-1440x900', 1440, 900, touch: false);
const fullHd = Device('desk-1920x1080', 1920, 1080, touch: false);
const quadHd = Device('desk-2560x1440', 2560, 1440, touch: false);
const ultrawide = Device('desk-3440x1440', 3440, 1440, touch: false);

const _sizes = [
  phoneSE, phoneAndroid, phone, phoneMax, //
  landSE, landAndroid, landPhone, //
  foldable, splitView, tablet, tabletLand, tabletPro, //
  winTiny, winDefault, laptop, fullHd, quadHd, ultrawide,
];

final _devices = <Device>[
  ..._sizes,
  for (final scale in [1.3, 2.0])
    for (final device in [phoneAndroid, phone, tablet, winDefault])
      device.scaled(scale),
];

final _keyboardDevices = <Device>[
  phoneSE.typing(260),
  phoneAndroid.typing(300),
  phone.typing(336),
  landPhone.typing(200),
  tabletLand.typing(350),
];

// ---------------------------------------------------------------- data

final _created = DateTime(2026);
/// `--dart-define=AUDIT_PERSONA=short` swaps the long stress-test text for
/// typical input, to tell layout bugs apart from long-content ones.
const _short = String.fromEnvironment('AUDIT_PERSONA') == 'short';
const _name = _short ? 'Rene' : 'Alexandria-Josephine';
const _dream = _short
    ? 'Write a novel.'
    : 'A confident illustrator who finishes the things they start and calls '
          'home without being asked to.';

Player _player({String sex = 'Female', String name = _name}) => Player(
  playerId: 1,
  name: name,
  sex: sex,
  age: 30,
  dreamSelfSummary: _dream,
  createdAt: _created,
);

GameSession _session({String status = 'in_progress'}) => GameSession(
  sessionId: 1,
  playerId: 1,
  targetAge: 30,
  status: status,
  currentAge: 12,
  happiness: 100,
  health: 100,
  smarts: 100,
  ambition: 100,
  createdAt: _created,
);

/// Every seeded moment, including ones an age-30 life never reaches.
final List<Scenario> _run = () {
  final all = [
    for (var i = 0; i < seedScenarios.length; i++)
      scenarioWithPronouns(
          Scenario(
            scenarioId: i + 1,
            title: seedScenarios[i].title,
            description: seedScenarios[i].description,
            ageStage: seedScenarios[i].ageStage,
            theme: seedScenarios[i].theme,
            minAge: seedScenarios[i].minAge,
            maxAge: seedScenarios[i].maxAge,
            presetChoices: seedScenarios[i].presetChoices,
          ),
          Pronouns.she,
        ),
  ];
  return all;
}();

Scenario _titled(String title) => _run.firstWhere((s) => s.title == title);

DecisionWithDetails _decided(Scenario scenario, int id) => DecisionWithDetails(
  scenario: scenario,
  decision: Decision(
    decisionId: id,
    sessionId: 1,
    scenarioId: scenario.scenarioId!,
    choiceText: scenario.presetChoices.first,
    ageAtDecision: scenario.minAge,
    createdAt: _created,
  ),
  analysis: AiAnalysis(
    decisionId: id,
    interpretation:
        'You chose closeness over rest, and the pattern of showing up when '
        'it costs you something began here.',
    childReaction:
        'Her crying softens into hiccups. Small fingers curl around your '
        'collar and hold on as if the dark has finally agreed to wait.',
    happinessDelta: 8,
    healthDelta: -4,
    smartsDelta: 3,
    ambitionDelta: -6,
  ),
);

late String _story;
late String _reflection;

class _Db implements DatabaseHelper {
  _Db({
    this.scenarios = const [],
    this.decisions = const [],
    this.saved = true,
    this.past = 3,
    this.sex = 'Female',
    this.name = _name,
  });

  final String name;

  final List<Scenario> scenarios;
  final List<DecisionWithDetails> decisions;
  final bool saved;
  final int past;
  final String sex;

  @override
  Future<GameSession?> getSession(int id) async => _session();

  @override
  Future<Player?> getPlayer(int id) async => _player(sex: sex, name: name);

  @override
  Future<GameSession?> getLatestInProgressSession() async =>
      saved ? _session() : null;

  @override
  Future<List<Scenario>> getScenariosForTargetAge(int age) async => scenarios;

  @override
  Future<List<DecisionWithDetails>> getDecisionsForSession(int id) async =>
      decisions;

  @override
  Future<List<PastLifeSummary>> getCompletedPastLives() async => [
    for (var i = 0; i < past; i++)
      PastLifeSummary(
        session: _session(status: 'completed'),
        player: _player(name: name),
        roadmap: StoryRoadmap(
          sessionId: 1,
          generatedStory: _story,
          endingType: i.isEven ? 'dream_achieved' : 'dream_unfulfilled',
          moralReflection: 'Live it fully.',
          createdAt: _created,
        ),
        decisionCount: 8,
      ),
  ];

  @override
  Future<FullRoadmapView?> getFullRoadmap(int id) async => FullRoadmapView(
    player: _player(),
    session: _session(status: 'completed'),
    roadmap: StoryRoadmap(
      sessionId: 1,
      generatedStory: _story,
      endingType: 'dream_unfulfilled',
      moralReflection: _reflection,
      createdAt: _created,
    ),
    events: [
      for (var i = 0; i < 8; i++)
        StoryEventWithDetails(
          event: StoryEvent(
            roadmapId: 1,
            decisionId: i + 1,
            sequenceOrder: i + 1,
            eventSummary: 'That night stayed with her for years.',
          ),
          decisionDetails: _decided(_run[i], i + 1),
        ),
    ],
  );

  @override
  Future<Decision> insertDecision({
    required int sessionId,
    required int scenarioId,
    required String choiceText,
    required int ageAtDecision,
  }) async => Decision(
    decisionId: 1,
    sessionId: sessionId,
    scenarioId: scenarioId,
    choiceText: choiceText,
    ageAtDecision: ageAtDecision,
    createdAt: _created,
  );

  @override
  Future<AiAnalysis> insertAiAnalysis({
    required int decisionId,
    required String interpretation,
    required String childReaction,
    required String mood,
    int happinessDelta = 0,
    int healthDelta = 0,
    int smartsDelta = 0,
    int ambitionDelta = 0,
  }) async => AiAnalysis(
    decisionId: decisionId,
    interpretation: interpretation,
    childReaction: childReaction,
    mood: mood,
  );

  @override
  Future<void> updateSessionProgress({
    required int sessionId,
    required int currentAge,
    required int happiness,
    required int health,
    required int smarts,
    required int ambition,
  }) async {}

  @override
  Future<Player> createPlayer({
    required String name,
    String sex = 'Unspecified',
    required int age,
    required String dreamSelfSummary,
  }) async => _player();

  @override
  Future<GameSession> createSession({
    required int playerId,
    required int targetAge,
  }) async => _session();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ---------------------------------------------------------------- states

typedef Steps = Future<void> Function(WidgetTester tester);

class Case {
  const Case(this.id, this.db, this.build, [this.steps, this.typing = false]);
  final String id;
  final DatabaseHelper Function() db;
  final Widget Function() build;
  final Steps? steps;

  /// Also render with the on-screen keyboard up.
  final bool typing;
}

Future<void> _settle(WidgetTester t, [int times = 8]) async {
  for (var i = 0; i < times; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

/// Skips any typewriter text, then lets reveals and cascades finish.
Future<void> _skipText(WidgetTester t) async {
  await _settle(t, 3);
  for (final element in find.byType(TypewriterText).evaluate().toList()) {
    if (!element.mounted) continue;
    // Typing continues on a timer, so waiting finishes it even when off screen.
    final text = (element.widget as TypewriterText).text;
    await t.pump(TypewriterText.defaultCharDelay * (text.length + 2));
    for (var i = 0; i < text.length + 2; i++) {
      await t.pump(TypewriterText.defaultCharDelay);
    }
  }
  await _settle(t, 8);
}

Future<void> _tap(WidgetTester t, Finder finder) async {
  expect(finder, findsWidgets, reason: 'harness could not find $finder');
  await t.ensureVisible(finder.first);
  await t.pump(const Duration(milliseconds: 400));
  await t.tap(finder.first, warnIfMissed: false);
  await _settle(t, 4);
}

/// Presses a button even if the layout has pushed it off screen, so later
/// states can still be audited.
Future<void> _press(WidgetTester t, String label) async {
  final sketch = find.widgetWithText(SketchButton, label);
  if (sketch.evaluate().isNotEmpty) {
    t.widget<SketchButton>(sketch.first).onPressed!();
  } else {
    t.widget<TextButton>(find.widgetWithText(TextButton, label).first)
        .onPressed!();
  }
  await _settle(t, 4);
}

Future<void> _onboardTo(WidgetTester t, int step, {int? beat}) async {
  await _skipText(t);
  if (step == 0) return;
  await _tap(t, find.text('begin →'));
  await _skipText(t);
  if (step == 1) return;
  await t.enterText(find.byType(TextField), _name);
  await _tap(t, find.text('next →'));
  await _skipText(t);
  if (step == 2) return;
  await _tap(t, find.text('Would rather not say'));
  await _tap(t, find.text('next →'));
  await _skipText(t);
  if (step == 3) return;
  await t.enterText(find.byType(TextField), '30');
  await _tap(t, find.text('next →'));
  await _skipText(t);
  if (step == 4) return;
  await t.enterText(find.byType(TextField), _dream);
  await _tap(t, find.text('step into the rain →'));
  await _skipText(t);
  for (var i = 0; i < beat!; i++) {
    await _press(t, 'continue →');
    await _skipText(t);
  }
}

Case _game(
  String id,
  String title, {
  Steps? after,
  bool typing = false,
  String sex = 'Female',
}) => Case(
  id,
  () => _Db(scenarios: [_titled(title)], sex: sex),
  () => const GameScreen(sessionId: 1),
  (t) async {
    await _skipText(t);
    if (after != null) await after(t);
  },
  typing,
);

final _cases = <Case>[
  Case('home-saved', () => _Db(), () => const HomeScreen()),
  Case('home-new', () => _Db(saved: false, past: 0), () => const HomeScreen()),
  Case('settings', () => _Db(), () => const SettingsScreen(), null, true),
  Case('past-empty', () => _Db(past: 0), () => const PastLivesScreen()),
  Case('past-list', () => _Db(), () => const PastLivesScreen()),
  for (var step = 0; step <= 4; step++)
    Case(
      'onboard-$step',
      () => _Db(),
      () => const OnboardingScreen(),
      (t) => _onboardTo(t, step),
      step == 1 || step >= 3,
    ),
  for (var beat = 0; beat <= 6; beat++)
    Case(
      'intro-$beat',
      () => _Db(),
      () => const OnboardingScreen(),
      (t) => _onboardTo(t, 5, beat: beat),
    ),
  _game('game-cribside', 'The 3:00 AM Crying'),
  _game('game-fridge', 'Crayon on the Living Room Wall'),
  _game('game-note-folded', 'The Second-Place Ribbon'),
  _game(
    'game-note-open',
    'The Second-Place Ribbon',
    after: (t) async {
      await _tap(t, find.text('unfold the note'));
      await _skipText(t);
    },
  ),
  _game('game-messages', 'Past Curfew in the Rain', typing: true),
  _game('game-dropdown-closed', 'The Fork in the Road', sex: 'Male'),
  _game(
    'game-dropdown-open',
    'The Fork in the Road',
    after: (t) async {
      await _tap(t, find.text('what do you do?'));
      await _settle(t, 8);
    },
  ),
  _game(
    'game-dropdown-custom',
    'The Fork in the Road',
    typing: true,
    after: (t) async {
      await _tap(t, find.text('what do you do?'));
      await _settle(t, 8);
      await _tap(t, find.text('write your own...'));
      await _settle(t, 8);
    },
  ),
  _game('game-table', 'The Unspoken Apology', sex: 'Male'),
  _game(
    'game-reaction',
    'The Unspoken Apology',
    after: (t) async {
      await _tap(t, find.text('…  say nothing'));
      await _skipText(t);
    },
  ),
  Case(
    'past-list-short-name',
    () => _Db(name: 'Rene'),
    () => const PastLivesScreen(),
  ),
  _game(
    'game-table-custom',
    'The Unspoken Apology',
    typing: true,
    after: (t) async {
      await _tap(t, find.text('say something else…'));
    },
  ),
  _game('game-call-ringing', 'The 11:00 PM Burnout Call'),
  _game(
    'game-call-answered',
    'The 11:00 PM Burnout Call',
    after: (t) async {
      await _tap(t, find.text('answer'));
      await _skipText(t);
    },
  ),
  Case(
    'board-live',
    () => _Db(
      scenarios: _run.take(8).toList(),
      name: 'Rene',
      decisions: [for (var i = 0; i < 4; i++) _decided(_run[i], i + 1)],
    ),
    () => const GameScreen(sessionId: 1),
    (t) async {
      await _settle(t, 4);
      await _tap(t, find.byTooltip('Life Board'));
      await _settle(t, 8);
    },
  ),
  Case(
    'board-finished',
    () => _Db(),
    () => const RoadmapScreen(sessionId: 1),
  ),
  Case(
    'board-tile-dialog',
    () => _Db(),
    () => const RoadmapScreen(sessionId: 1),
    (t) async {
      await _settle(t, 4);
      await t.tap(find.text('8'), warnIfMissed: false);
      await _settle(t, 4);
      if (find.byType(Dialog).evaluate().isEmpty) {
        final badge = find.ancestor(
          of: find.text('8'),
          matching: find.byType(GestureDetector),
        );
        t.widget<GestureDetector>(badge.first).onTap!();
        await _settle(t, 4);
      }
    },
  ),
  Case(
    'board-ending-dialog',
    () => _Db(),
    () => const RoadmapScreen(sessionId: 1),
    (t) async {
      await _settle(t, 4);
      await _tap(t, find.textContaining('read it'));
    },
  ),
  for (var beat = 0; beat <= 2; beat++)
    Case(
      'ending-$beat',
      () => _Db(),
      () => const EndingScreen(sessionId: 1),
      (t) async {
        await _skipText(t);
        for (var i = 0; i < beat; i++) {
          await _press(t, 'Continue');
          await _skipText(t);
        }
      },
    ),
];

// ---------------------------------------------------------------- inspection

String _describe(Element element) {
  final texts = <String>[];
  void visit(Element child) {
    final widget = child.widget;
    if (widget is Text && widget.data != null) texts.add(widget.data!);
    if (widget is Tooltip && widget.message != null) texts.add(widget.message!);
    child.visitChildren(visit);
  }

  visit(element);
  var label = texts.join(' ').replaceAll('\n', ' ');
  if (label.length > 50) label = '${label.substring(0, 50)}…';
  return '${element.widget.runtimeType} "$label"';
}

bool _isControl(Widget widget) =>
    widget is ButtonStyleButton ||
    widget is IconButton ||
    widget is TextField ||
    widget is SketchButton ||
    (widget is InkWell && widget.onTap != null) ||
    (widget is GestureDetector && widget.onTap != null);

Map<String, Object> _inspect(WidgetTester t, Device device) {
  final screen = Rect.fromLTWH(0, 0, device.width, device.height);
  final safe = Rect.fromLTRB(
    device.insets.left,
    device.insets.top,
    device.width - device.insets.right,
    device.height - (device.keyboard > 0 ? device.keyboard : device.insets.bottom),
  );

  final offscreen = <String>{};
  final unsafe = <String>{};
  final small = <String>{};
  final broken = <String>{};
  final truncated = <String>{};
  final scrolls = <String>[];
  var maxLine = 0.0;

  for (final element in find.byElementPredicate((_) => true).evaluate()) {
    final widget = element.widget;
    final render = element.renderObject;

    if (_isControl(widget) &&
        render is RenderBox &&
        render.hasSize &&
        render.attached) {
      // Report only the outermost control, not the ink wells inside it.
      var nested = false;
      var scrolls_ = false;
      var invisible = false;
      var pannable = false;
      element.visitAncestorElements((ancestor) {
        final parent = ancestor.widget;
        if (_isControl(parent)) nested = true;
        if (parent is Scrollable) scrolls_ = true;
        if (parent is InteractiveViewer) pannable = true;
        if (parent is IgnorePointer && parent.ignoring) invisible = true;
        if (parent is Offstage && parent.offstage) invisible = true;
        return true;
      });
      // Skip widgets on covered routes.
      final route = ModalRoute.of(element);
      if (route != null && !route.isCurrent) continue;
      if (!nested && !invisible && !pannable && render.size.shortestSide > 0) {
        final rect = MatrixUtils.transformRect(
          render.getTransformTo(null),
          Offset.zero & render.size,
        );
        final label = _describe(element);
        // The full-screen tap-to-skip detector is not a button.
        final isSkip = element.findAncestorWidgetOfExactType<TypewriterText>() !=
            null;
        if (!isSkip) {
          final inside = rect.intersect(screen);
          final visible = inside.width > 4 && inside.height > 4;
          final cut =
              !visible ||
              rect.left < screen.left - 1 ||
              rect.right > screen.right + 1 ||
              rect.top < screen.top - 1 ||
              rect.bottom > screen.bottom + 1;
          if (cut && !scrolls_) offscreen.add(label);
          if (!scrolls_ &&
              visible &&
              (rect.top < safe.top - 1 || rect.bottom > safe.bottom + 1)) {
            unsafe.add(label);
          }
          if (device.touch && render.size.shortestSide < 43.5) {
            small.add(
              '$label ${render.size.width.round()}x${render.size.height.round()}',
            );
          }
        }
      }
    }

    if (widget is RichText && render is RenderParagraph && render.hasSize) {
      final text = render.text.toPlainText();
      if (render.didExceedMaxLines) truncated.add(text);
      if (text.length > 40) {
        // Rough characters per line, to flag unreadably long measures.
        final fontSize = render.text.style?.fontSize ?? 16;
        final natural = render.getMaxIntrinsicWidth(double.infinity);
        final perChar = natural / text.length;
        if (natural > render.size.width && perChar > 0 && fontSize > 0) {
          final chars = render.size.width / perChar;
          if (chars > maxLine) maxLine = chars;
        }
      }
      // A single word wider than its box gets split in the middle.
      if (render.size.width > 0 &&
          render.getMinIntrinsicWidth(double.infinity) >
              render.size.width + 0.5 &&
          text.trim().isNotEmpty) {
        broken.add('$text (box ${render.size.width.round()}px)');
      }
    }

    if (widget is Scrollable && widget.axis == Axis.vertical) {
      final route = ModalRoute.of(element);
      if (route != null && !route.isCurrent) continue;
      if (element is StatefulElement) {
        final state = element.state as ScrollableState;
        final position = state.position;
        final inField =
            element.findAncestorWidgetOfExactType<EditableText>() != null;
        if (!inField && position.hasViewportDimension) {
          scrolls.add(
            'viewport=${position.viewportDimension.round()} '
            'hidden=${position.maxScrollExtent.round()}',
          );
        }
      }
    }
  }

  return {
    'offscreen': offscreen.toList(),
    'unsafe': unsafe.toList(),
    'smallTargets': small.toList(),
    'brokenWords': broken.toList(),
    'truncated': truncated.toList(),
    'scrolls': scrolls,
    'charsPerLine': maxLine.round(),
  };
}

// ---------------------------------------------------------------- runner

final _artwork = [
  for (final folder in ['assets/images', 'assets/images/window'])
    for (final file in Directory(folder).listSync().whereType<File>())
      if (RegExp(r'\.(png|jpg|gif|webp)$').hasMatch(file.path)) file.path,
];

class _Paths extends PathProviderPlatform {
  @override
  Future<String?> getApplicationSupportPath() async => '$_out/fonts';

  @override
  Future<String?> getTemporaryPath() async => '$_out/tmp';
}

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(
      File(path).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
    );
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    expect(_out, isNotEmpty, reason: 'pass --dart-define=AUDIT_OUT=...');
    Directory('$_out/shots').createSync(recursive: true);
    File('$_out/report.jsonl').writeAsStringSync('');

    final messenger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    for (final channel in [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(channel),
        (_) async => null,
      );
    }
    SoundService.enabled = false;
    PathProviderPlatform.instance = _Paths();
    GoogleFonts.config.allowRuntimeFetching = false;

    const material = '$_flutterRoot/bin/cache/artifacts/material_fonts';
    await _loadFont('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
    // Stand in for the platform font used by unstyled Material text.
    for (final family in ['Roboto', 'FlutterTest', 'Ahem']) {
      await _loadFont(family, [
        '$material/Roboto-Regular.ttf',
        '$material/Roboto-Bold.ttf',
      ]);
    }
    OmoriTheme.hand();
    OmoriTheme.pixel();
    await GoogleFonts.pendingFonts();

    final result = await AiService().generateStoryRoadmap(
      player: _player(),
      targetAge: 30,
      decisions: [for (var i = 0; i < 8; i++) _decided(_run[i], i + 1)],
    );
    _story = result.generatedStory;
    _reflection = result.moralReflection;
    File('$_out/story.txt').writeAsStringSync('$_story\n---\n$_reflection');
  });

  final only = RegExp(_only);
  for (final state in _cases) {
    for (final device in [
      ..._devices,
      if (state.typing) ..._keyboardDevices,
    ]) {
      final id = '${state.id}@${device.id}';
      if (_only.isNotEmpty && !only.hasMatch(id)) continue;

      testWidgets(id, (tester) async {
        final database = DatabaseHelper.instance;
        DatabaseHelper.instance = state.db();
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(device.width, device.height);
        final keyboardUp = device.keyboard > 0;
        tester.view.padding = FakeViewPadding(
          left: device.insets.left,
          top: device.insets.top,
          right: device.insets.right,
          bottom: keyboardUp ? 0 : device.insets.bottom,
        );
        tester.view.viewPadding = FakeViewPadding(
          left: device.insets.left,
          top: device.insets.top,
          right: device.insets.right,
          bottom: device.insets.bottom,
        );
        tester.platformDispatcher.textScaleFactorTestValue = device.textScale;

        final errors = <String>{};
        final other = <String>{};
        final previous = FlutterError.onError;
        FlutterError.onError = (details) {
          final full = details.toString();
          final overflow = RegExp(
            r'A (\w+) overflowed by ([\d.]+|Infinity) pixels on the (\w+)',
          ).firstMatch(full);
          if (overflow != null) {
            final source = RegExp(
              r'lib/[\w/]+\.dart:\d+',
            ).firstMatch(full)?.group(0);
            errors.add(
              '${overflow.group(1)} ${overflow.group(2)}px '
              '${overflow.group(3)} $source',
            );
          } else {
            other.add(details.exceptionAsString().split('\n').first);
          }
        };

        final key = GlobalKey();
        Map<String, Object> found = {};
        String? failure;
        try {
          // Decode artwork up front so screenshots show it. This has to happen
          // before any widget starts loading it under the fake clock.
          await tester.pumpWidget(const MaterialApp(home: SizedBox()));
          final context = tester.element(find.byType(SizedBox).first);
          await tester.runAsync(() async {
            for (final asset in _artwork) {
              // Not awaited: an animated image only delivers its first frame
              // once the test pumps one.
              precacheImage(AssetImage(asset), context, onError: (_, _) {});
            }
          });
          for (var i = 0; i < 5; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 100));
          }
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: OmoriTheme.build(),
                home: state.build(),
              ),
            ),
          );
          await _settle(tester, 4);
          await state.steps?.call(tester);
          if (keyboardUp) {
            tester.view.viewInsets = FakeViewPadding(bottom: device.keyboard);
            await _settle(tester, 4);
          }
          await _settle(tester, 4);

          // Flutter reports each overflow only once, usually mid-typing. Ask
          // again so only the settled frame is measured.
          errors.clear();
          for (final view in tester.binding.renderViews) {
            view.reassemble();
          }
          await tester.pump();
          found = _inspect(tester, device);

          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final ratio = device.width > 1000 ? 600 / device.width : 0.75;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: ratio);
            if (keyboardUp) {
              // Paint where the keyboard would cover the app.
              final recorder = ui.PictureRecorder();
              final canvas = Canvas(recorder);
              canvas.drawImage(image, Offset.zero, Paint());
              canvas.drawRect(
                Rect.fromLTRB(
                  0,
                  (device.height - device.keyboard) * ratio,
                  image.width.toDouble(),
                  image.height.toDouble(),
                ),
                Paint()..color = const Color(0xDD555B66),
              );
              final covered = await recorder.endRecording().toImage(
                image.width,
                image.height,
              );
              final bytes = await covered.toByteData(
                format: ui.ImageByteFormat.png,
              );
              File('$_out/shots/$id.png').writeAsBytesSync(
                bytes!.buffer.asUint8List(),
              );
              return;
            }
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            File('$_out/shots/$id.png').writeAsBytesSync(
              bytes!.buffer.asUint8List(),
            );
          });
        } catch (error) {
          failure = error.toString().split('\n').take(3).join(' ');
        } finally {
          File('$_out/report.jsonl').writeAsStringSync(
            '${jsonEncode({'state': state.id, 'device': device.id, 'overflow': errors.toList(), 'other': other.toList(), 'harnessFailure': failure, ...found})}\n',
            mode: FileMode.append,
            flush: true,
          );
          // Tear down inside the test so pending timers can finish.
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 5));
          while (tester.takeException() != null) {}
          FlutterError.onError = previous;
          DatabaseHelper.instance = database;
          tester.view.reset();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        }
      });
    }
  }
}
