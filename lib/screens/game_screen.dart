import 'package:flutter/material.dart';

import '../data/database_helper.dart';
import '../data/scenario_seed.dart';
import '../models/models.dart';
import '../models/pronouns.dart';
import '../services/ai_service.dart';
import '../services/gameplay_music.dart';
import '../services/sound_service.dart';
import '../theme/omori_theme.dart';
import '../widgets/life_stage_choice_stage.dart';
import '../widgets/message_choice_stage.dart';
import '../widgets/scroll_cue.dart';
import '../widgets/sketchy_widgets.dart';
import 'ending_screen.dart';
import 'live_roadmap_screen.dart';

class GameScreen extends StatefulWidget {
  final int sessionId;

  const GameScreen({super.key, required this.sessionId});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  final _customChoiceController = TextEditingController();
  final _stageScroll = ScrollController();
  final _aiService = AiService();
  final _music = GameplayMusic();
  ModalRoute<dynamic>? _gameRoute;
  bool _roadmapOpen = false;
  bool _leavingGame = false;

  Player? _player;
  GameSession? _session;
  List<Scenario> _scenarios = [];
  List<int> _milestoneAges = [];
  List<DecisionWithDetails> _decisions = [];

  bool _loading = true;
  bool _submitting = false;
  bool _optionsOpen = false; // Options drop down
  bool _showCustomInput = false;
  bool _stageTextDone = false;
  DecisionWithDetails? _activeReactionBeat;

  int get _nextScenarioIndex => _decisions.length;
  bool get _hasMoreScenarios => _nextScenarioIndex < _scenarios.length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSession();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _gameRoute = ModalRoute.of(context);
    _syncMusic();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _syncMusic();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _music.dispose();
    _customChoiceController.dispose();
    _stageScroll.dispose();
    super.dispose();
  }

  void _syncMusic() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final playingView =
        !_loading &&
        !_leavingGame &&
        (_roadmapOpen || (_gameRoute?.isCurrent ?? true));
    _music.update(
      age: playingView ? _displayAge() : null,
      active: lifecycle == null || lifecycle == AppLifecycleState.resumed,
    );
  }

  Future<void> _loadSession() async {
    final db = DatabaseHelper.instance;
    final session = await db.getSession(widget.sessionId);
    if (session == null) return;

    final player = await db.getPlayer(session.playerId);
    if (player == null) return;

    final pronouns = Pronouns.fromSex(player.sex);
    final scenarios = [
      for (final scenario in await db.getScenariosForTargetAge(
        session.targetAge,
      ))
        _shuffleChoices(scenarioWithPronouns(scenario, pronouns)),
    ];
    final decisions = [
      for (final item in await db.getDecisionsForSession(widget.sessionId))
        DecisionWithDetails(
          decision: item.decision,
          scenario: scenarioWithPronouns(item.scenario, pronouns),
          analysis: item.analysis,
        ),
    ];
    final ages = _computeMilestoneAges(scenarios, session.targetAge);

    if (!mounted) return;
    setState(() {
      _session = session;
      _player = player;
      _scenarios = scenarios;
      _milestoneAges = ages;
      _decisions = decisions;
      _loading = false;
    });

    if (decisions.length >= scenarios.length && scenarios.isNotEmpty) {
      _goToEnding();
    } else {
      _syncMusic();
    }
  }

  /// Mixes up the replies so no position always means the same approach.
  Scenario _shuffleChoices(Scenario scenario) => Scenario(
    scenarioId: scenario.scenarioId,
    title: scenario.title,
    description: scenario.description,
    ageStage: scenario.ageStage,
    theme: scenario.theme,
    minAge: scenario.minAge,
    maxAge: scenario.maxAge,
    presetChoices: [...scenario.presetChoices]..shuffle(),
  );

  List<int> _computeMilestoneAges(List<Scenario> scenarios, int targetAge) {
    final ages = <int>[];
    int prevAge = 0;
    for (int i = 0; i < scenarios.length; i++) {
      final s = scenarios[i];
      final remaining = scenarios.length - 1 - i;
      final maxAllowed = (targetAge - 1 - remaining).clamp(1, targetAge);
      final ideal = ((s.minAge + s.maxAge) ~/ 2).clamp(s.minAge, s.maxAge);
      final assigned = ideal.clamp(prevAge + 1, maxAllowed);
      ages.add(assigned);
      prevAge = assigned;
    }
    return ages;
  }

  Future<void> _submitDecision(String choiceText) async {
    final trimmed = choiceText.trim();
    if (trimmed.isEmpty || _submitting || !_hasMoreScenarios) return;
    SoundService.playUi(UiSound.confirm);

    final player = _player!;
    final scenario = _scenarios[_nextScenarioIndex];
    final ageAtDecision = _milestoneAges[_nextScenarioIndex];

    _scrollToTop();
    setState(() {
      _submitting = true;
      _optionsOpen = false;
      _showCustomInput = false;
    });

    final db = DatabaseHelper.instance;
    final decision = await db.insertDecision(
      sessionId: widget.sessionId,
      scenarioId: scenario.scenarioId!,
      choiceText: trimmed,
      ageAtDecision: ageAtDecision,
    );

    final aiResult = await _aiService.analyzeDecision(
      player: player,
      scenario: scenario,
      choiceText: trimmed,
      ageAtDecision: ageAtDecision,
      priorDecisions: _decisions,
    );

    final analysis = await db.insertAiAnalysis(
      decisionId: decision.decisionId!,
      interpretation: aiResult.interpretation,
      childReaction: aiResult.childReaction,
      mood: aiResult.mood,
      generatedByAi: aiResult.generatedByAi,
      happinessDelta: aiResult.happinessDelta,
      healthDelta: aiResult.healthDelta,
      smartsDelta: aiResult.smartsDelta,
      ambitionDelta: aiResult.ambitionDelta,
    );

    final updatedSession = _session!.copyWith(
      currentAge: ageAtDecision,
      happiness: (_session!.happiness + aiResult.happinessDelta).clamp(0, 100),
      health: (_session!.health + aiResult.healthDelta).clamp(0, 100),
      smarts: (_session!.smarts + aiResult.smartsDelta).clamp(0, 100),
      ambition: (_session!.ambition + aiResult.ambitionDelta).clamp(0, 100),
    );
    await db.updateSessionProgress(
      sessionId: widget.sessionId,
      currentAge: updatedSession.currentAge,
      happiness: updatedSession.happiness,
      health: updatedSession.health,
      smarts: updatedSession.smarts,
      ambition: updatedSession.ambition,
    );

    _customChoiceController.clear();

    final completedItem = DecisionWithDetails(
      decision: decision,
      scenario: scenario,
      analysis: analysis,
    );

    if (!mounted) return;
    setState(() {
      _session = updatedSession;
      _decisions = [..._decisions, completedItem];
      _activeReactionBeat = completedItem;
      _stageTextDone = false;
      _submitting = false;
    });
  }

  /// A new moment starts from the top, character and stats included.
  void _scrollToTop() {
    if (_stageScroll.hasClients) _stageScroll.jumpTo(0);
  }

  void _continueFromReaction() {
    SoundService.playUi(UiSound.advance);
    if (!_hasMoreScenarios) {
      _goToEnding();
      return;
    }
    _scrollToTop();
    setState(() {
      _activeReactionBeat = null;
      _optionsOpen = false;
      _showCustomInput = false;
      _stageTextDone = false;
    });
    _syncMusic();
  }

  Future<void> _openRoadmap() async {
    if (_roadmapOpen) return;
    SoundService.playUi(UiSound.memory);
    _roadmapOpen = true;
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LiveRoadmapScreen(
            player: _player!,
            session: _session!,
            scenarios: _scenarios,
            milestoneAges: _milestoneAges,
            decisions: _decisions,
          ),
        ),
      );
    } finally {
      _roadmapOpen = false;
      if (mounted) _syncMusic();
    }
  }

  void _leaveGame() {
    if (_leavingGame) return;
    _leavingGame = true;
    _syncMusic();
    Navigator.pop(context);
  }

  void _goToEnding() {
    if (_leavingGame) return;
    _leavingGame = true;
    _syncMusic();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => EndingScreen(sessionId: widget.sessionId),
      ),
    );
  }

  int _displayAge() {
    if (_activeReactionBeat != null) {
      return _activeReactionBeat!.decision.ageAtDecision;
    }
    if (_hasMoreScenarios) {
      return _milestoneAges[_nextScenarioIndex];
    }
    return _session?.targetAge ?? 0;
  }

  String _currentMood() {
    final activeMood = _activeReactionBeat?.analysis?.mood;
    if (activeMood != null && activeMood.isNotEmpty) return activeMood;

    if (_decisions.isNotEmpty) {
      final lastMood = _decisions.last.analysis?.mood;
      if (lastMood != null && lastMood.isNotEmpty) return lastMood;
    }

    final happiness = _session?.happiness ?? 50;
    if (happiness >= 68) return 'happy';
    if (happiness <= 34) return 'sad';
    return 'neutral';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _player == null || _session == null) {
      return const Scaffold(
        backgroundColor: OmoriColors.whiteSpace,
        body: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: OmoriColors.mutedInk,
            ),
          ),
        ),
      );
    }

    final session = _session!;
    final currentAge = _displayAge();
    final currentMood = _currentMood();
    final media = MediaQuery.of(context);
    final leftReserve = WindowSceneBackground.characterColumnWidth(
      Size(
        media.size.width - media.viewPadding.horizontal,
        media.size.height - media.viewPadding.vertical,
      ),
    );
    final hud = _CharacterHud(
      age: currentAge,
      mood: currentMood,
      session: session,
    );
    final scenario =
        !_submitting && _activeReactionBeat == null && _hasMoreScenarios
        ? _scenarios[_nextScenarioIndex]
        : null;
    final showMessages =
        scenario != null &&
        (scenario.ageStage == 'Pre-Teen' || scenario.ageStage == 'Teenager');
    final stageKind = scenario == null
        ? null
        : lifeStageChoiceKindFor(scenario);
    final dimScene = showMessages || stageKind == LifeStageChoiceKind.phoneCall;
    final toolbarInk = dimScene ? const Color(0xFFF4F8FF) : OmoriColors.ink;
    final generatedByAi = _decisions.lastOrNull?.analysis?.generatedByAi;
    final replyIsLive = !_submitting && generatedByAi == true;
    final (replyIcon, replyTooltip) = switch ((_submitting, generatedByAi)) {
      (true, _) => (Icons.hourglass_empty_rounded, 'Waiting for a response'),
      (false, true) => (Icons.auto_awesome_rounded, 'AI-generated response'),
      (false, false) => (Icons.cloud_off_outlined, 'Offline response'),
      (false, null) => (
        Icons.auto_awesome_outlined,
        _decisions.isEmpty ? 'No response yet' : 'Response source unavailable',
      ),
    };
    final replyAccent = dimScene
        ? const Color(0xFFFFDF94)
        : OmoriColors.dreamIndigo;
    // No left column for the character, so it shares a header with the stats.
    final compact = leftReserve == 0;
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: _CompactHeader(
        age: currentAge,
        mood: currentMood,
        sex: _player!.sex,
        hud: hud,
      ),
    );
    // The chat keeps its own composer pinned, so on short screens or while
    // typing it needs the header's room.
    final chatHeader =
        compact && media.viewInsets.bottom == 0 && media.size.height >= 700;

    return Scaffold(
      backgroundColor: OmoriColors.whiteSpace,
      body: WindowSceneBackground(
        age: currentAge,
        mood: currentMood,
        sex: _player!.sex,
        dimmed: dimScene,
        characterHud: leftReserve > 0 ? hud : null,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.only(left: leftReserve),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4, right: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Tooltip(
                        message: replyTooltip,
                        triggerMode: TooltipTriggerMode.tap,
                        child: SizedBox.square(
                          dimension: 48,
                          child: Center(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: replyIsLive
                                    ? replyAccent.withValues(alpha: 0.18)
                                    : Colors.transparent,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Icon(
                                  replyIcon,
                                  size: 20,
                                  color: replyIsLive
                                      ? replyAccent
                                      : toolbarInk.withValues(alpha: 0.72),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Life Board',
                        icon: Icon(
                          Icons.route_outlined,
                          color: toolbarInk,
                          size: 20,
                        ),
                        onPressed: _openRoadmap,
                      ),
                      IconButton(
                        tooltip: 'Leave',
                        icon: Icon(
                          Icons.close_rounded,
                          color: toolbarInk,
                          size: 20,
                        ),
                        onPressed: SoundService.withUiSound(
                          UiSound.back,
                          _leaveGame,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showMessages && chatHeader) header,

                if (showMessages)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: MessageChoiceStage(
                            key: ValueKey(scenario.scenarioId),
                            scenario: scenario,
                            contactName: _player!.name,
                            onSubmit: _submitDecision,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Expanded(
                    // On narrow screens the header scrolls with the story, so
                    // replies can use the whole height.
                    child: ScrollCue(
                      controller: _stageScroll,
                      // Replies append below a scene, so those stay
                      // top-anchored, as does everything under a header.
                      center: stageKind == null && !compact,
                      child: Column(
                        children: [
                          if (compact) header,
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: stageKind == null ? 30 : 12,
                              vertical: stageKind != null
                                  ? 8
                                  : (compact ? 4 : 24),
                            ),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 480),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 580),
                                switchInCurve: Curves.easeInOutSine,
                                switchOutCurve: Curves.easeInOutSine,
                                child: _submitting
                                    ? const _ReactionWaiting(
                                        key: ValueKey('stage_submitting'),
                                      )
                                    : _activeReactionBeat != null
                                    ? KeyedSubtree(
                                        key: ValueKey(
                                          'stage_reaction_${_activeReactionBeat!.decision.decisionId}',
                                        ),
                                        child: _buildReactionBeat(
                                          _activeReactionBeat!,
                                        ),
                                      )
                                    : _hasMoreScenarios
                                    ? KeyedSubtree(
                                        key: ValueKey(
                                          'stage_scenario_${_scenarios[_nextScenarioIndex].scenarioId}',
                                        ),
                                        child: stageKind == null
                                            ? _buildScenarioStage(
                                                _scenarios[_nextScenarioIndex],
                                              )
                                            : LifeStageChoiceStage(
                                                kind: stageKind,
                                                scenario:
                                                    _scenarios[_nextScenarioIndex],
                                                contactName: _player!.name,
                                                onSubmit: _submitDecision,
                                              ),
                                      )
                                    : Text(
                                        key: const ValueKey('stage_done'),
                                        'Age ${session.targetAge} arrives.\nThe sky turns gray with rain...',
                                        textAlign: TextAlign.center,
                                        style: OmoriTheme.hand(
                                          size: 21,
                                          height: 1.5,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScenarioStage(Scenario scenario) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Scenario title & typewriter narrative floating alone on the page
        Text(
          scenario.title,
          textAlign: TextAlign.center,
          style: OmoriTheme.hand(
            size: 24,
            weight: FontWeight.w600,
            color: OmoriColors.ink,
          ),
        ),
        const SizedBox(height: 14),
        TypewriterText(
          key: ValueKey(scenario.scenarioId),
          text: scenario.description,
          textAlign: TextAlign.center,
          style: OmoriTheme.hand(
            size: 20,
            height: 1.55,
            color: OmoriColors.ink,
          ),
          onCompleted: () {
            if (mounted) setState(() => _stageTextDone = true);
          },
        ),
        const SizedBox(height: 36),

        // Soft borderless dropdown trigger appears gradually after text finishes
        GradualReveal(
          visible: _stageTextDone,
          delay: const Duration(milliseconds: 180),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: SoundService.withUiSound(
              UiSound.select,
              () => setState(() => _optionsOpen = !_optionsOpen),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _optionsOpen ? 'hide choices' : 'what do you do?',
                    style: OmoriTheme.hand(
                      size: 18,
                      color: OmoriColors.dreamIndigo,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _optionsOpen
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: OmoriColors.dreamIndigo,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),

        // Dropdown options list (no borders, no lines, no dividers)
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 420),
          firstCurve: Curves.easeInOutSine,
          secondCurve: Curves.easeInOutSine,
          crossFadeState: _optionsOpen
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              // Cascades each time the dropdown is opened.
              children: cascade(visible: _optionsOpen, [
                for (final choice in scenario.presetChoices)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _SoftChoiceTile(
                      label: choice,
                      onTap: () => _submitDecision(choice),
                    ),
                  ),
                if (!_showCustomInput)
                  Center(
                    child: TextButton(
                      onPressed: SoundService.withUiSound(
                        UiSound.select,
                        () => setState(() => _showCustomInput = true),
                      ),
                      child: Text(
                        'write your own...',
                        style: OmoriTheme.hand(
                          size: 17,
                          color: OmoriColors.mutedInk,
                        ),
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      children: [
                        TextField(
                          controller: _customChoiceController,
                          maxLines: 3,
                          autofocus: true,
                          textAlign: TextAlign.center,
                          style: OmoriTheme.hand(size: 18),
                          decoration: InputDecoration(
                            hintText: 'say or do anything...',
                            filled: true,
                            fillColor: OmoriColors.pastelLavender,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton(
                              onPressed: SoundService.withUiSound(
                                UiSound.back,
                                () => setState(() => _showCustomInput = false),
                              ),
                              child: Text(
                                'cancel',
                                style: OmoriTheme.hand(
                                  size: 17,
                                  color: OmoriColors.mutedInk,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            TextButton(
                              onPressed: () =>
                                  _submitDecision(_customChoiceController.text),
                              child: Text(
                                'respond →',
                                style: OmoriTheme.hand(
                                  size: 18,
                                  weight: FontWeight.w600,
                                  color: OmoriColors.dreamIndigo,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReactionBeat(DecisionWithDetails beat) {
    final reaction = beat.analysis?.childReaction ?? '';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TypewriterText(
          key: ValueKey('reaction_${beat.decision.decisionId}'),
          text: reaction,
          textAlign: TextAlign.center,
          style: OmoriTheme.hand(
            size: 21,
            height: 1.55,
            color: OmoriColors.ink,
          ),
          onCompleted: () {
            if (mounted) setState(() => _stageTextDone = true);
          },
        ),
        const SizedBox(height: 36),
        GradualReveal(
          visible: _stageTextDone,
          delay: const Duration(milliseconds: 220),
          child: TextButton(
            onPressed: _continueFromReaction,
            child: Text(
              _hasMoreScenarios ? 'continue →' : 'age ${_session!.targetAge} →',
              style: OmoriTheme.hand(size: 19, color: OmoriColors.dreamIndigo),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReactionWaiting extends StatefulWidget {
  const _ReactionWaiting({super.key});

  @override
  State<_ReactionWaiting> createState() => _ReactionWaitingState();
}

class _ReactionWaitingState extends State<_ReactionWaiting>
    with SingleTickerProviderStateMixin {
  late final _sand = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _sand.stop();
      _sand.value = 0.45;
    } else if (!_sand.isAnimating) {
      _sand.repeat();
    }
  }

  @override
  void dispose() {
    _sand.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              size: const Size(52, 48),
              painter: _HourglassPainter(_sand),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Waiting for their reaction',
            textAlign: TextAlign.center,
            style: OmoriTheme.hand(size: 20, color: OmoriColors.mutedInk),
          ),
        ],
      ),
    );
  }
}

class _HourglassPainter extends CustomPainter {
  _HourglassPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  // Frame, upper sand, and lower sand on a 13-by-12 pixel grid.
  static const _pixels = [
    '.###########.',
    '..#.......#..',
    '..#ttttttt#..',
    '...#ttttt#...',
    '....#ttt#....',
    '.....#t#.....',
    '.....#.#.....',
    '....#.b.#....',
    '...#.bbb.#...',
    '..#.bbbbb.#..',
    '..#bbbbbbb#..',
    '.###########.',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final pixel = size.width / _pixels.first.length;
    final frame = Paint()..color = OmoriColors.dreamIndigo;
    final sand = Paint()..color = const Color(0xFFB27A30);
    final emptiedRows = (progress.value * 4).floor();
    final filledRows = 1 + emptiedRows;

    for (final (y, row) in _pixels.indexed) {
      for (var x = 0; x < row.length; x++) {
        final paint = switch (row[x]) {
          '#' => frame,
          't' when y >= 2 + emptiedRows => sand,
          'b' when y >= 11 - filledRows => sand,
          _ => null,
        };
        if (paint != null) {
          canvas.drawRect(
            Rect.fromLTWH(x * pixel, y * pixel, pixel, pixel),
            paint,
          );
        }
      }
    }

    final grainY = 6 + ((progress.value * 7 % 1) * 4).floor();
    canvas.drawRect(
      Rect.fromLTWH(6 * pixel, grainY * pixel, pixel, pixel),
      sand,
    );
  }

  @override
  bool shouldRepaint(_HourglassPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Narrow layout: the full-body character, then the age and stats beside it.
class _CompactHeader extends StatelessWidget {
  final int age;
  final String mood;
  final String sex;
  final Widget hud;

  const _CompactHeader({
    required this.age,
    required this.mood,
    required this.sex,
    required this.hud,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final characterWidth = constraints.maxWidth * 0.34;
            return Stack(
              children: [
                // The stats set the height; the character matches it.
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: characterWidth,
                  child: StandingCharacter(age: age, mood: mood, sex: sex),
                ),
                Padding(
                  padding: EdgeInsets.only(left: characterWidth + 8),
                  child: hud,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CharacterHud extends StatelessWidget {
  final int age;
  final String mood;
  final GameSession session;

  const _CharacterHud({
    required this.age,
    required this.mood,
    required this.session,
  });

  @override
  Widget build(BuildContext context) {
    const paper = Color(0xEFF8FAFD);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: paper,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            'age $age · $mood',
            textAlign: TextAlign.center,
            style: OmoriTheme.hand(size: 17, weight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 3, 10, 4),
          decoration: BoxDecoration(
            color: paper,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StatBar(
                icon: Icons.sentiment_satisfied_alt_rounded,
                label: 'Happiness',
                value: session.happiness,
                color: const Color(0xFFAD720A),
              ),
              _StatBar(
                icon: Icons.favorite_border_rounded,
                label: 'Health',
                value: session.health,
                color: const Color(0xFF32814A),
              ),
              _StatBar(
                icon: Icons.auto_stories_outlined,
                label: 'Smarts',
                value: session.smarts,
                color: OmoriColors.dreamIndigo,
              ),
              _StatBar(
                icon: Icons.local_fire_department_outlined,
                label: 'Ambition',
                value: session.ambition,
                color: OmoriColors.redAccent,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatBar extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final Color color;

  const _StatBar({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final score = value.clamp(0, 100);
    final textStyle = OmoriTheme.hand(size: 13, height: 1.25);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              children: [
                ExcludeSemantics(
                  child: Row(
                    children: [
                      Expanded(child: Text(label, style: textStyle)),
                      Text('$score', style: textStyle),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                LinearProgressIndicator(
                  value: score / 100,
                  minHeight: 5,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(4),
                  stopIndicatorRadius: 0,
                  trackGap: 0,
                  semanticsLabel: label,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SoftChoiceTile extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SoftChoiceTile({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: OmoriColors.paper.withValues(alpha: 0.84),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: OmoriTheme.hand(
              size: 18,
              color: OmoriColors.ink,
              height: 1.35,
            ),
          ),
        ),
      ),
    );
  }
}
