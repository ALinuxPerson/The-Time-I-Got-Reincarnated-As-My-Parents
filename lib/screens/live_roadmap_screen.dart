import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/sound_service.dart';
import '../theme/omori_theme.dart';
import '../widgets/sketchy_widgets.dart';

/// The interactive Life Board, for the current run or a finished one.
class LiveRoadmapScreen extends StatelessWidget {
  final Player player;
  final GameSession session;
  final List<Scenario> scenarios;
  final List<int> milestoneAges;
  final List<DecisionWithDetails> decisions;

  /// How a finished life turned out; null while it is still being lived.
  final StoryRoadmap? ending;

  /// What each moment led to, keyed by decision id.
  final Map<int, String> eventSummaries;

  final Widget? footer;

  const LiveRoadmapScreen({
    super.key,
    required this.player,
    required this.session,
    required this.scenarios,
    required this.milestoneAges,
    required this.decisions,
    this.ending,
    this.eventSummaries = const {},
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OmoriColors.whiteSpace,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${player.name}’s Life Board',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OmoriTheme.hand(
                        size: 20,
                        color: OmoriColors.mutedInk,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close Life Board',
                    icon: const Icon(
                      Icons.close_rounded,
                      color: OmoriColors.mutedInk,
                      size: 20,
                    ),
                    onPressed: SoundService.withUiSound(
                      UiSound.back,
                      () => Navigator.pop(context),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _GameOfLifeBoardView(
                player: player,
                scenarios: scenarios,
                milestoneAges: milestoneAges,
                decisions: decisions,
                targetAge: session.targetAge,
                session: session,
                ending: ending,
                eventSummaries: eventSummaries,
              ),
            ),
            ?footer,
          ],
        ),
      ),
    );
  }
}

/// Game-of-Life-inspired winding colorful ribbon path with yellow Start/Finish
/// medallions, blue/pink/green curved tile segments, and black numbered badges.
/// Zoomed in and freely pannable; tapping any shape opens a rich detail popup.
class _GameOfLifeBoardView extends StatefulWidget {
  final Player player;
  final List<Scenario> scenarios;
  final List<int> milestoneAges;
  final List<DecisionWithDetails> decisions;
  final int targetAge;
  final GameSession session;
  final StoryRoadmap? ending;
  final Map<int, String> eventSummaries;

  const _GameOfLifeBoardView({
    required this.player,
    required this.scenarios,
    required this.milestoneAges,
    required this.decisions,
    required this.targetAge,
    required this.session,
    required this.ending,
    required this.eventSummaries,
  });

  @override
  State<_GameOfLifeBoardView> createState() => _GameOfLifeBoardViewState();
}

class _GameOfLifeBoardViewState extends State<_GameOfLifeBoardView> {
  static const Color _tileBlue = Color(0xFF29C5F6);
  static const Color _tilePink = Color(0xFFF7A6C4);
  static const Color _tileGreen = Color(0xFF22C07A);
  static const Color _tileLocked = Color(0xFFE7ECF2);
  static const Color _medallionYellow = Color(0xFFFFC107);

  static const double _boardWidth = 640;
  static const double _boardHeight = 860;
  static const double _ribbonWidth = 74;
  static const double _medallionSize = 96;

  final TransformationController _transformController =
      TransformationController();
  bool _initializedTransform = false;
  late int? _selectedDecisionIndex = widget.decisions.isEmpty
      ? null
      : widget.decisions.length - 1;

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  Path _buildWindingPath() {
    const double left = _boardWidth * 0.16;
    const double right = _boardWidth * 0.84;
    const double row1Y = _boardHeight * 0.13;
    const double row2Y = _boardHeight * 0.42;
    const double row3Y = _boardHeight * 0.71;
    const double row4Y = _boardHeight * 0.90;

    return Path()
      ..moveTo(left, row1Y)
      ..cubicTo(
        _boardWidth * 0.42,
        row1Y + 48,
        _boardWidth * 0.64,
        row1Y - 48,
        right,
        row1Y + 14,
      )
      ..cubicTo(
        _boardWidth * 0.97,
        row1Y + 74,
        _boardWidth * 0.95,
        row2Y - 62,
        right - 22,
        row2Y,
      )
      ..cubicTo(
        _boardWidth * 0.62,
        row2Y + 50,
        _boardWidth * 0.38,
        row2Y - 50,
        left,
        row2Y + 10,
      )
      ..cubicTo(
        _boardWidth * 0.03,
        row2Y + 70,
        _boardWidth * 0.05,
        row3Y - 62,
        left + 20,
        row3Y,
      )
      ..cubicTo(
        _boardWidth * 0.42,
        row3Y - 48,
        _boardWidth * 0.66,
        row3Y + 48,
        right - 10,
        row3Y + 12,
      )
      ..cubicTo(
        _boardWidth * 0.96,
        row3Y + 62,
        _boardWidth * 0.94,
        row4Y - 36,
        right - 14,
        row4Y,
      );
  }

  Path _buildTilePolygon(PathMetric metric, double d0, double d1) {
    const halfW = _ribbonWidth * 0.5;
    const samples = 22;
    final leftPts = <Offset>[];
    final rightPts = <Offset>[];

    for (int s = 0; s <= samples; s++) {
      final d = d0 + (d1 - d0) * (s / samples);
      final t = metric.getTangentForOffset(d);
      if (t == null) continue;
      final nx = -t.vector.dy;
      final ny = t.vector.dx;
      leftPts.add(
        Offset(t.position.dx + nx * halfW, t.position.dy + ny * halfW),
      );
      rightPts.add(
        Offset(t.position.dx - nx * halfW, t.position.dy - ny * halfW),
      );
    }

    final poly = Path();
    if (leftPts.length < 2) return poly;
    poly.moveTo(leftPts.first.dx, leftPts.first.dy);
    for (int i = 1; i < leftPts.length; i++) {
      poly.lineTo(leftPts[i].dx, leftPts[i].dy);
    }
    for (int i = rightPts.length - 1; i >= 0; i--) {
      poly.lineTo(rightPts[i].dx, rightPts[i].dy);
    }
    poly.close();
    return poly;
  }

  String _portraitForStage(String ageStage, {String mood = 'neutral'}) =>
      characterPortraitAssetForStage(ageStage, mood);

  Widget _buildDetailBanner({
    required String backgroundAsset,
    String? portraitAsset,
    String? fullBleedAsset,
    bool locked = false,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: double.infinity,
        height: 146,
        child: fullBleedAsset != null
            ? Image.asset(
                fullBleedAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    Container(color: OmoriColors.pastelLavender),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  ArtworkImage(
                    assetPath: backgroundAsset,
                    fit: BoxFit.cover,
                    fallbackBuilder: (_) =>
                        Container(color: OmoriColors.pastelLavender),
                  ),
                  if (locked)
                    Container(
                      color: OmoriColors.whiteSpace.withValues(alpha: 0.65),
                      alignment: Alignment.center,
                      child: Text(
                        '?',
                        style: OmoriTheme.hand(
                          size: 38,
                          weight: FontWeight.w700,
                          color: OmoriColors.mutedInk,
                        ),
                      ),
                    )
                  else if (portraitAsset != null)
                    Center(
                      child: Container(
                        width: 106,
                        height: 106,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: OmoriColors.paper,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: ArtworkImage(
                            assetPath: portraitAsset,
                            fit: BoxFit.cover,
                            fallbackBuilder: (_) =>
                                Container(color: OmoriColors.warmPaper),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  void _showTileDetailDialog(_BoardTileData tile) {
    SoundService.playUi(tile.isDone ? UiSound.memory : UiSound.select);
    if (tile.isDone) {
      setState(() => _selectedDecisionIndex = tile.index);
    }
    final decision =
        tile.isDone && tile.index < widget.decisions.length
        ? widget.decisions[tile.index]
        : null;
    final scenario = widget.scenarios[tile.index];
    final mood = decision?.analysis?.mood ?? 'neutral';
    final backgroundAsset = WindowSceneBackground.backgroundAsset;
    final portraitAsset = _portraitForStage(
      scenario.ageStage,
      mood: tile.isDone || tile.isCurrent ? mood : 'neutral',
    );

    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: OmoriColors.paper,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: tile.isDone || tile.isCurrent
                    ? tile.color
                    : OmoriColors.subtleLine,
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tile.isDone || tile.isCurrent
                              ? OmoriColors.ink
                              : OmoriColors.mutedInk,
                        ),
                        child: Text(
                          '${tile.index + 1}',
                          style: OmoriTheme.hand(
                            size: 14,
                            weight: FontWeight.w700,
                            color: OmoriColors.paper,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          tile.isDone || tile.isCurrent
                              ? '${tile.ageLabel} — ${scenario.title}'
                              : '${tile.ageLabel} — Upcoming Moment',
                          style: OmoriTheme.hand(
                            size: 20,
                            weight: FontWeight.w700,
                            color: OmoriColors.ink,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: OmoriColors.mutedInk,
                        ),
                        onPressed: SoundService.withUiSound(
                          UiSound.back,
                          () => Navigator.pop(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildDetailBanner(
                    backgroundAsset: backgroundAsset,
                    portraitAsset: portraitAsset,
                    locked: !tile.isDone && !tile.isCurrent,
                  ),
                  const SizedBox(height: 14),
                  if (decision != null) ...[
                    Text(
                      scenario.description,
                      style: OmoriTheme.hand(
                        size: 16,
                        color: OmoriColors.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: OmoriColors.pastelLavender.withValues(
                          alpha: 0.7,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '“${decision.decision.choiceText}”',
                        style: OmoriTheme.hand(
                          size: 17,
                          weight: FontWeight.w700,
                          color: OmoriColors.dreamIndigo,
                        ),
                      ),
                    ),
                    if (decision.analysis != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        decision.analysis!.childReaction,
                        style: OmoriTheme.hand(
                          size: 16,
                          color: OmoriColors.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        decision.analysis!.interpretation,
                        style: OmoriTheme.hand(
                          size: 15,
                          color: OmoriColors.mutedInk,
                        ),
                      ),
                      if (widget.eventSummaries[decision.decision.decisionId]
                          case final summary?
                          when summary != decision.analysis!.interpretation) ...[
                        const SizedBox(height: 8),
                        Text(
                          summary,
                          style: OmoriTheme.hand(
                            size: 15,
                            color: OmoriColors.ink,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      StatDeltaChips(
                        happinessDelta: decision.analysis!.happinessDelta,
                        healthDelta: decision.analysis!.healthDelta,
                        smartsDelta: decision.analysis!.smartsDelta,
                        ambitionDelta: decision.analysis!.ambitionDelta,
                      ),
                    ],
                  ] else if (tile.isCurrent) ...[
                    Text(
                      scenario.description,
                      style: OmoriTheme.hand(size: 17, color: OmoriColors.ink),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Currently unfolding — return to the main screen to choose.',
                      style: OmoriTheme.hand(
                        size: 15,
                        color: OmoriColors.dreamIndigo,
                      ),
                    ),
                  ] else ...[
                    Text(
                      'This moment has not arrived yet. Keep living forward to uncover what happens at ${tile.ageLabel}.',
                      style: OmoriTheme.hand(
                        size: 16,
                        color: OmoriColors.mutedInk,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _endingTitle(StoryRoadmap ending) => ending.dreamAchieved
      ? 'Ending A • Dream achieved'
      : 'Ending B • Dream unfulfilled';

  void _showMedallionDialog({required bool isStart}) {
    SoundService.playUi(UiSound.memory);
    final ending = isStart ? null : widget.ending;
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: OmoriColors.paper,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _medallionYellow, width: 3),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isStart
                              ? 'Birth — ${widget.player.name}'
                              : 'The Rain — Age ${widget.targetAge}',
                          style: OmoriTheme.hand(
                            size: 21,
                            weight: FontWeight.w700,
                            color: OmoriColors.ink,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: OmoriColors.mutedInk,
                        ),
                        onPressed: SoundService.withUiSound(
                          UiSound.back,
                          () => Navigator.pop(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildDetailBanner(
                    backgroundAsset: WindowSceneBackground.backgroundAsset,
                    portraitAsset: isStart
                        ? characterPortraitAssetForStage('Infancy', 'neutral')
                        : null,
                    fullBleedAsset: isStart
                        ? null
                        : ending == null
                        ? 'assets/images/crosswalk_rain.jpg'
                        : ending.dreamAchieved
                        ? 'assets/images/ending_dream_achieved.jpg'
                        : 'assets/images/ending_dream_unfulfilled.jpg',
                  ),
                  const SizedBox(height: 12),
                  if (ending != null) ...[
                    Text(
                      _endingTitle(ending),
                      style: OmoriTheme.hand(
                        size: 17,
                        weight: FontWeight.w700,
                        color: OmoriColors.dreamIndigo,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ending.generatedStory,
                      style: OmoriTheme.hand(size: 16, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      ending.moralReflection,
                      style: OmoriTheme.hand(
                        size: 16,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    LifeStatsStrip(
                      happiness: widget.session.happiness,
                      health: widget.session.health,
                      smarts: widget.session.smarts,
                      ambition: widget.session.ambition,
                    ),
                  ] else
                    Text(
                      isStart
                          ? 'Reborn as your own parents to raise ${widget.player.name} from age 0.\n\nDream self: “${widget.player.dreamSelfSummary}”'
                          : 'At age ${widget.targetAge}, the rainy crosswalk arrives once more. Every choice along this board shapes who ${widget.player.name} has become by that moment.',
                      style: OmoriTheme.hand(
                        size: 16,
                        color: OmoriColors.mutedInk,
                      ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalSteps = widget.scenarios.length;
    final completedCount = widget.decisions.length;

    final path = _buildWindingPath();
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return const SizedBox.shrink();
    final metric = metrics.first;
    final totalLen = metric.length;

    const double startPad = 56;
    const double endPad = 56;
    final usableLen = math.max(totalLen - startPad - endPad, 1.0);
    final tileCount = math.max(totalSteps, 1);
    final segLen = usableLen / tileCount;

    final tiles = <_BoardTileData>[];
    for (int i = 0; i < totalSteps; i++) {
      final d0 = startPad + i * segLen;
      final d1 = startPad + (i + 1) * segLen;
      final dMid = (d0 + d1) * 0.5;
      final tangent = metric.getTangentForOffset(dMid);
      if (tangent == null) continue;

      final isDone = i < completedCount;
      final isCurrent = i == completedCount;
      final isCrossroad = i % 3 == 2;
      final Color fill;
      if (!isDone && !isCurrent) {
        fill = _tileLocked;
      } else if (isCrossroad) {
        fill = _tileGreen;
      } else if (i.isEven) {
        fill = _tileBlue;
      } else {
        fill = _tilePink;
      }

      final scenario = widget.scenarios[i];
      final age = i < widget.milestoneAges.length
          ? widget.milestoneAges[i]
          : scenario.minAge;

      final u = tangent.vector;
      final normal = i.isEven ? Offset(-u.dy, u.dx) : Offset(u.dy, -u.dx);
      final badgePos = tangent.position + normal * (_ribbonWidth * 0.5 + 4);
      final screenAngle = math.atan2(u.dy, u.dx);
      final polygon = _buildTilePolygon(metric, d0 + 2.5, d1 - 2.5);

      tiles.add(
        _BoardTileData(
          index: i,
          startDist: d0,
          endDist: d1,
          center: tangent.position,
          angle: screenAngle,
          badgePos: badgePos,
          polygon: polygon,
          title: isDone || isCurrent ? scenario.title : '???',
          ageLabel: 'age $age',
          color: fill,
          isDone: isDone,
          isCurrent: isCurrent,
          isCrossroad: isCrossroad,
          isSelected: isDone && _selectedDecisionIndex == i,
        ),
      );
    }

    final startPos =
        metric.getTangentForOffset(14)?.position ?? const Offset(102, 112);
    final endPos =
        metric.getTangentForOffset(totalLen - 14)?.position ??
        const Offset(525, 770);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!_initializedTransform &&
            constraints.maxWidth > 0 &&
            constraints.maxHeight > 0) {
          _initializedTransform = true;
          // Open nicely zoomed in, focused on the current/latest milestone.
          final initialScale = constraints.maxWidth >= 820 ? 1.45 : 1.12;
          final focusIdx = completedCount
              .clamp(0, math.max(tiles.length - 1, 0))
              .toInt();
          final focus = tiles.isNotEmpty ? tiles[focusIdx].center : startPos;
          final tx = constraints.maxWidth * 0.5 - focus.dx * initialScale;
          final ty = constraints.maxHeight * 0.45 - focus.dy * initialScale;
          _transformController.value = Matrix4.identity()
            ..setEntry(0, 3, tx)
            ..setEntry(1, 3, ty)
            ..setEntry(0, 0, initialScale)
            ..setEntry(1, 1, initialScale);
        }

        return Stack(
          children: [
            InteractiveViewer(
              transformationController: _transformController,
              constrained: false,
              boundaryMargin: const EdgeInsets.all(280),
              minScale: 0.65,
              maxScale: 2.6,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTapUp: (details) {
                  final pos = details.localPosition;
                  for (final tile in tiles) {
                    if (tile.polygon.contains(pos)) {
                      _showTileDetailDialog(tile);
                      return;
                    }
                  }
                },
                child: SizedBox(
                  width: _boardWidth,
                  height: _boardHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 1. Smooth curved colorful ribbon tiles
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _GameOfLifeBoardPainter(tiles: tiles),
                        ),
                      ),

                      // 2. Upright-clamped tile labels
                      for (final tile in tiles)
                        Positioned(
                          left: tile.center.dx - 58,
                          top: tile.center.dy - 30,
                          width: 116,
                          height: 60,
                          child: IgnorePointer(
                            child: Transform.rotate(
                              angle: _readableAngle(tile.angle),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        tile.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: OmoriTheme.hand(
                                          size: 12,
                                          weight: FontWeight.w700,
                                          height: 1.05,
                                          color: tile.isDone || tile.isCurrent
                                              ? OmoriColors.ink
                                              : OmoriColors.mutedInk,
                                        ),
                                      ),
                                      Text(
                                        tile.ageLabel,
                                        style: OmoriTheme.hand(
                                          size: 10,
                                          weight: FontWeight.w700,
                                          height: 1.05,
                                          color: OmoriColors.ink.withValues(
                                            alpha: tile.isDone || tile.isCurrent
                                                ? 0.72
                                                : 0.45,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                      // 3. Black circular numbered milestone badges
                      for (final tile in tiles)
                        Positioned(
                          left: tile.badgePos.dx - 14,
                          top: tile.badgePos.dy - 14,
                          width: 28,
                          height: 28,
                          child: GestureDetector(
                            onTap: () => _showTileDetailDialog(tile),
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: tile.isSelected
                                    ? OmoriColors.dreamIndigo
                                    : (tile.isDone || tile.isCurrent
                                          ? OmoriColors.ink
                                          : OmoriColors.mutedInk.withValues(
                                              alpha: 0.55,
                                            )),
                                border: Border.all(
                                  color: OmoriColors.paper,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                '${tile.index + 1}',
                                style: OmoriTheme.hand(
                                  size: 11.5,
                                  weight: FontWeight.w700,
                                  height: 1.0,
                                  color: OmoriColors.paper,
                                ),
                              ),
                            ),
                          ),
                        ),

                      // 4. Yellow circular Start medallion (Birth)
                      Positioned(
                        left: startPos.dx - _medallionSize / 2,
                        top: startPos.dy - _medallionSize / 2,
                        width: _medallionSize,
                        height: _medallionSize,
                        child: GestureDetector(
                          onTap: () => _showMedallionDialog(isStart: true),
                          child: _BoardMedallion(
                            color: _medallionYellow,
                            title: 'Start',
                            subtitle: 'Birth · 0',
                          ),
                        ),
                      ),

                      // 5. Yellow circular Finish medallion (Target Age)
                      Positioned(
                        left: endPos.dx - _medallionSize / 2,
                        top: endPos.dy - _medallionSize / 2,
                        width: _medallionSize,
                        height: _medallionSize,
                        child: GestureDetector(
                          onTap: () => _showMedallionDialog(isStart: false),
                          child: _BoardMedallion(
                            color: _medallionYellow,
                            title: 'The Rain',
                            subtitle: 'Age ${widget.targetAge}',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            if (widget.ending case final ending?)
              Positioned(
                left: 12,
                right: 12,
                top: 8,
                child: Center(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: OmoriColors.ink,
                      foregroundColor: OmoriColors.paper,
                    ),
                    onPressed: () => _showMedallionDialog(isStart: false),
                    child: Text(
                      '${_endingTitle(ending)} — read it',
                      textAlign: TextAlign.center,
                      style: OmoriTheme.hand(
                        size: 15,
                        color: OmoriColors.paper,
                      ),
                    ),
                  ),
                ),
              ),

            // Quiet floating hint pill at bottom
            Positioned(
              left: 0,
              right: 0,
              bottom: 14,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: OmoriColors.paper.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'drag to pan • pinch/scroll to zoom • click any tile for details',
                      style: OmoriTheme.hand(
                        size: 14,
                        color: OmoriColors.mutedInk,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Keeps rotated text upright even when the winding path runs right-to-left.
  double _readableAngle(double rawAngle) {
    var a = rawAngle;
    while (a > math.pi / 2) {
      a -= math.pi;
    }
    while (a < -math.pi / 2) {
      a += math.pi;
    }
    return a * 0.72;
  }
}

class _BoardMedallion extends StatelessWidget {
  final Color color;
  final String title;
  final String subtitle;

  const _BoardMedallion({
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: OmoriTheme.hand(
              size: 14,
              weight: FontWeight.w700,
              height: 1.05,
              color: OmoriColors.ink,
            ),
          ),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: OmoriTheme.hand(
              size: 11,
              weight: FontWeight.w700,
              height: 1.1,
              color: OmoriColors.ink.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _BoardTileData {
  final int index;
  final double startDist;
  final double endDist;
  final Offset center;
  final double angle;
  final Offset badgePos;
  final Path polygon;
  final String title;
  final String ageLabel;
  final Color color;
  final bool isDone;
  final bool isCurrent;
  final bool isCrossroad;
  final bool isSelected;

  const _BoardTileData({
    required this.index,
    required this.startDist,
    required this.endDist,
    required this.center,
    required this.angle,
    required this.badgePos,
    required this.polygon,
    required this.title,
    required this.ageLabel,
    required this.color,
    required this.isDone,
    required this.isCurrent,
    required this.isCrossroad,
    required this.isSelected,
  });
}

class _GameOfLifeBoardPainter extends CustomPainter {
  final List<_BoardTileData> tiles;

  const _GameOfLifeBoardPainter({required this.tiles});

  @override
  void paint(Canvas canvas, Size size) {
    for (final tile in tiles) {
      final poly = tile.polygon;

      // Subtle soft drop shadow under the board ribbon
      canvas.drawPath(
        poly.shift(const Offset(0, 3)),
        Paint()..color = Colors.black.withValues(alpha: 0.06),
      );

      // Colored tile fill
      canvas.drawPath(poly, Paint()..color = tile.color);

      // Selected or current tile crisp highlight border
      if (tile.isSelected || tile.isCurrent) {
        canvas.drawPath(
          poly,
          Paint()
            ..color = tile.isSelected
                ? OmoriColors.dreamIndigo
                : OmoriColors.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GameOfLifeBoardPainter oldDelegate) => true;
}
