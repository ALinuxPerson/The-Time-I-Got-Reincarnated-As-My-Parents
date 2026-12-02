import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/sound_service.dart';
import '../theme/omori_theme.dart';
import 'sketchy_widgets.dart';

/// Choice screens that change shape with the child's life stage.
enum LifeStageChoiceKind { cribside, fridge, backpackNote, table, phoneCall }

/// Sent when the parent answers an across-the-table moment with silence.
const String silentReply = 'Stay quiet and let the silence sit.';

/// Returns null for stages that have their own screen elsewhere.
LifeStageChoiceKind? lifeStageChoiceKindFor(Scenario scenario) {
  return switch (scenario.ageStage) {
    'Infancy' => LifeStageChoiceKind.cribside,
    'Early Childhood' => LifeStageChoiceKind.fridge,
    'Childhood' => LifeStageChoiceKind.backpackNote,
    // Only the late-night call happens over the phone.
    'Adulthood' =>
      scenario.title == 'The 11:00 PM Burnout Call'
          ? LifeStageChoiceKind.phoneCall
          : LifeStageChoiceKind.table,
    _ => null,
  };
}

const _night = Color(0xFF1B2140);
const _nightDeep = Color(0xFF080E18);
const _moonlight = Color(0xFFF4F8FF);
const _dusk = Color(0xFFB6C3D1);
const _enamel = Color(0xFFE4ECEA);
const _noteLine = Color(0xFFB9CBE4);
const _crayonRed = Color(0xFFC83737);
const _wood = Color(0xFF8A5A3B);

class LifeStageChoiceStage extends StatefulWidget {
  const LifeStageChoiceStage({
    super.key,
    required this.kind,
    required this.scenario,
    required this.contactName,
    required this.onSubmit,
  });

  final LifeStageChoiceKind kind;
  final Scenario scenario;
  final String contactName;
  final ValueChanged<String> onSubmit;

  @override
  State<LifeStageChoiceStage> createState() => _LifeStageChoiceStageState();
}

class _LifeStageChoiceStageState extends State<LifeStageChoiceStage> {
  final _draft = TextEditingController();
  bool _opened = false; // Note unfolded or call answered.
  bool _promptComplete = false;
  bool _writing = false;

  bool get _canReply => _promptComplete || widget.scenario.description.isEmpty;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _send(String text) {
    final reply = text.trim();
    if (!_canReply || reply.isEmpty) return;
    FocusScope.of(context).unfocus();
    widget.onSubmit(reply);
  }

  void _open() {
    SoundService.playUi(UiSound.select);
    setState(() => _opened = true);
  }

  @override
  Widget build(BuildContext context) {
    return switch (widget.kind) {
      LifeStageChoiceKind.cribside => _buildCribside(),
      LifeStageChoiceKind.fridge => _buildFridge(),
      LifeStageChoiceKind.backpackNote => _buildBackpackNote(),
      LifeStageChoiceKind.table => _buildTable(),
      LifeStageChoiceKind.phoneCall => _buildPhoneCall(),
    };
  }

  // --- Shared pieces ---

  Widget _title(Color color) => Semantics(
    header: true,
    child: Text(
      widget.scenario.title,
      textAlign: TextAlign.center,
      style: OmoriTheme.hand(size: 21, weight: FontWeight.w600, color: color),
    ),
  );

  // Full width, so a tap can skip the typing even before any letters show.
  Widget _prompt(Color color, {TextAlign textAlign = TextAlign.center}) =>
      SizedBox(
        width: double.infinity,
        child: TypewriterText(
          text: widget.scenario.description,
          textAlign: textAlign,
          style: OmoriTheme.hand(size: 17, height: 1.5, color: color),
          onCompleted: () {
            if (mounted) setState(() => _promptComplete = true);
          },
        ),
      );

  Widget _caption(String text, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: OmoriTheme.hand(size: 14, color: color),
    ),
  );

  /// Replies only appear once the scene has finished being told.
  Widget _replies(List<Widget> children) {
    if (!_canReply) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: cascade(children),
    );
  }

  Widget _writeYourOwn({
    required String invitation,
    required String hint,
    required Color ink,
    required Color paper,
  }) {
    if (!_writing) {
      return Center(
        child: TextButton(
          style: TextButton.styleFrom(foregroundColor: ink),
          onPressed: SoundService.withUiSound(
            UiSound.select,
            () => setState(() => _writing = true),
          ),
          child: Text(invitation, style: OmoriTheme.hand(size: 16, color: ink)),
        ),
      );
    }

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: ink.withValues(alpha: 0.5)),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: TextField(
        controller: _draft,
        autofocus: true,
        minLines: 1,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        cursorColor: ink,
        style: OmoriTheme.hand(size: 16, color: ink),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: OmoriTheme.hand(
            size: 15,
            color: ink.withValues(alpha: 0.65),
          ),
          fillColor: paper,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: ink, width: 2),
          ),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _draft,
            builder: (context, value, child) => IconButton(
              tooltip: 'Send reply',
              color: ink,
              disabledColor: ink.withValues(alpha: 0.3),
              onPressed: value.text.trim().isEmpty
                  ? null
                  : () => _send(value.text),
              icon: const Icon(Icons.send_rounded),
            ),
          ),
        ),
      ),
    );
  }

  Widget _choiceCard({
    required String label,
    required VoidCallback onTap,
    required Color color,
    required Color ink,
    IconData? icon,
    BorderSide side = BorderSide.none,
    double radius = 10,
    double tilt = 0,
    TextAlign textAlign = TextAlign.start,
  }) {
    final text = Text(
      label,
      textAlign: textAlign,
      style: OmoriTheme.hand(size: 16, color: ink),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Transform.rotate(
        angle: tilt,
        child: Material(
          color: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: side,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              child: icon == null
                  ? text
                  : Row(
                      children: [
                        Icon(icon, size: 22, color: ink),
                        const SizedBox(width: 13),
                        Expanded(child: text),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  // --- Infancy: cribside cues ---

  static IconData _gestureIcon(String choice) {
    final lower = choice.toLowerCase();
    if (lower.contains('rock')) return Icons.child_friendly_outlined;
    if (lower.contains('humming')) return Icons.music_note_rounded;
    if (lower.contains('light')) return Icons.lightbulb_outline_rounded;
    if (lower.contains('bed')) return Icons.bed_outlined;
    return Icons.back_hand_outlined;
  }

  Widget _buildCribside() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: _night,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              const SizedBox(
                height: 40,
                width: double.infinity,
                child: CustomPaint(painter: _CribMobilePainter()),
              ),
              Text(
                'waaah…',
                semanticsLabel: 'A cry from the crib',
                style: OmoriTheme.hand(size: 30, color: _moonlight),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
                child: Column(
                  children: [
                    _title(_moonlight),
                    const SizedBox(height: 8),
                    _prompt(_moonlight),
                  ],
                ),
              ),
              const SizedBox(
                height: 34,
                width: double.infinity,
                child: CustomPaint(painter: _CribRailPainter()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _replies([
          for (final choice in widget.scenario.presetChoices)
            _choiceCard(
              label: choice,
              icon: _gestureIcon(choice),
              color: OmoriColors.warmPaper,
              ink: OmoriColors.ink,
              radius: 24,
              onTap: () => _send(choice),
            ),
          _writeYourOwn(
            invitation: 'do something else…',
            hint: 'what do your hands do?',
            ink: OmoriColors.ink,
            paper: OmoriColors.warmPaper,
          ),
        ]),
      ],
    );
  }

  // --- Early childhood: fridge drawings ---

  Widget _buildFridge() {
    const slipColors = [
      Color(0xFFFFF6C9),
      Color(0xFFE4F2FF),
      Color(0xFFFFE6E6),
      Color(0xFFE8F6DF),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _enamel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF8FA3A0), width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              alignment: Alignment.topCenter,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 9, bottom: 12),
                  child: Material(
                    color: OmoriColors.paper,
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      child: Column(
                        children: [
                          _title(OmoriColors.ink),
                          SizedBox(
                            height: 78,
                            width: double.infinity,
                            child: ExcludeSemantics(
                              child: CustomPaint(
                                painter: _CrayonDoodlePainter(
                                  schoolGate:
                                      widget.scenario.theme == 'Independence',
                                ),
                              ),
                            ),
                          ),
                          _prompt(OmoriColors.ink),
                        ],
                      ),
                    ),
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    color: _crayonRed,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(dimension: 18),
                ),
              ],
            ),
            _replies([
              for (var i = 0; i < widget.scenario.presetChoices.length; i++)
                _choiceCard(
                  label: widget.scenario.presetChoices[i],
                  color: slipColors[i % slipColors.length],
                  ink: OmoriColors.ink,
                  radius: 2,
                  tilt: i.isEven ? -0.008 : 0.008,
                  textAlign: TextAlign.center,
                  onTap: () => _send(widget.scenario.presetChoices[i]),
                ),
              _writeYourOwn(
                invitation: 'write your own slip…',
                hint: 'in your own handwriting…',
                ink: OmoriColors.ink,
                paper: OmoriColors.paper,
              ),
            ]),
          ],
        ),
      ),
    );
  }

  // --- Childhood: folded backpack notes ---

  Widget _buildBackpackNote() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeInOutSine,
      alignment: Alignment.topCenter,
      child: _opened ? _buildOpenNote() : _buildFoldedNote(),
    );
  }

  Widget _buildFoldedNote() {
    return Semantics(
      button: true,
      child: Material(
        color: OmoriColors.warmPaper,
        elevation: 3,
        child: InkWell(
          onTap: _open,
          child: CustomPaint(
            foregroundPainter: const _FoldPainter(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
              child: Column(
                children: [
                  Text(
                    'found in ${widget.contactName}’s backpack',
                    textAlign: TextAlign.center,
                    style: OmoriTheme.hand(
                      size: 15,
                      color: OmoriColors.mutedInk,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _title(OmoriColors.ink),
                  const SizedBox(height: 18),
                  Text(
                    'unfold the note',
                    style: OmoriTheme.hand(
                      size: 17,
                      color: OmoriColors.dreamIndigo,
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

  Widget _buildOpenNote() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: OmoriColors.warmPaper,
          elevation: 3,
          child: CustomPaint(
            painter: const _RuledPaperPainter(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(36, 16, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _title(OmoriColors.ink),
                  const SizedBox(height: 10),
                  _prompt(OmoriColors.ink, textAlign: TextAlign.start),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _replies([
          Center(
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              color: OmoriColors.warmPaper,
              child: Text(
                'write back, or bring it up at home',
                textAlign: TextAlign.center,
                style: OmoriTheme.hand(size: 14, color: OmoriColors.mutedInk),
              ),
            ),
          ),
          for (final choice in widget.scenario.presetChoices)
            _choiceCard(
              label: choice,
              icon: Icons.edit_outlined,
              color: OmoriColors.warmPaper,
              ink: OmoriColors.ink,
              side: const BorderSide(color: _noteLine, width: 1.5),
              radius: 3,
              onTap: () => _send(choice),
            ),
          _writeYourOwn(
            invitation: 'write your own…',
            hint: 'dear ${widget.contactName}…',
            ink: OmoriColors.ink,
            paper: OmoriColors.warmPaper,
          ),
        ]),
      ],
    );
  }

  // --- Adulthood: a conversation across the table ---

  Widget _buildTable() {
    return Material(
      color: OmoriColors.warmPaper,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _title(OmoriColors.ink),
            const SizedBox(height: 8),
            const SizedBox(
              height: 112,
              child: ExcludeSemantics(
                child: CustomPaint(painter: _TablePainter()),
              ),
            ),
            const SizedBox(height: 12),
            _prompt(OmoriColors.ink),
            const SizedBox(height: 16),
            _replies([
              for (final choice in widget.scenario.presetChoices)
                _choiceCard(
                  label: choice,
                  color: OmoriColors.paper,
                  ink: OmoriColors.ink,
                  side: const BorderSide(color: OmoriColors.subtleLine),
                  textAlign: TextAlign.center,
                  onTap: () => _send(choice),
                ),
              _choiceCard(
                label: '…  say nothing',
                color: Colors.transparent,
                ink: OmoriColors.mutedInk,
                textAlign: TextAlign.center,
                onTap: () => _send(silentReply),
              ),
              _writeYourOwn(
                invitation: 'say something else…',
                hint: 'across the table, you say…',
                ink: OmoriColors.ink,
                paper: OmoriColors.paper,
              ),
            ]),
          ],
        ),
      ),
    );
  }

  // --- Adulthood: the late-night burnout call ---

  Widget _buildPhoneCall() {
    return Material(
      color: _nightDeep,
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: ClipOval(
                child: ArtworkImage(
                  assetPath: characterPortraitAssetForStage(
                    widget.scenario.ageStage,
                    'neutral',
                  ),
                  width: 76,
                  height: 76,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              widget.contactName,
              textAlign: TextAlign.center,
              style: OmoriTheme.hand(
                size: 24,
                weight: FontWeight.w600,
                color: _moonlight,
              ),
            ),
            _caption(_opened ? 'on call' : 'incoming call · 11:00 PM', _dusk),
            if (!_opened) ...[
              const SizedBox(height: 28),
              Center(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF23804A),
                    foregroundColor: _moonlight,
                    minimumSize: const Size(160, 52),
                  ),
                  onPressed: _open,
                  icon: const Icon(Icons.call_rounded),
                  label: Text(
                    'answer',
                    style: OmoriTheme.hand(size: 18, color: _moonlight),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ] else ...[
              _title(_dusk),
              const SizedBox(height: 10),
              _prompt(_moonlight),
              const SizedBox(height: 18),
              _replies([
                _caption('what do you say?', _dusk),
                for (final choice in widget.scenario.presetChoices)
                  _choiceCard(
                    label: choice,
                    color: _night,
                    ink: _moonlight,
                    radius: 22,
                    textAlign: TextAlign.center,
                    onTap: () => _send(choice),
                  ),
                _writeYourOwn(
                  invitation: 'say it your way…',
                  hint: 'into the phone, you say…',
                  ink: _moonlight,
                  paper: _nightDeep,
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void _star(Canvas canvas, Offset center, double radius, Paint paint) {
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final angle = -math.pi / 2 + i * math.pi / 5;
    final r = i.isEven ? radius : radius * 0.45;
    final point = center + Offset(math.cos(angle), math.sin(angle)) * r;
    i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
  }
  canvas.drawPath(path..close(), paint);
}

/// Stars on strings hanging over the crib.
class _CribMobilePainter extends CustomPainter {
  const _CribMobilePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final string = _stroke(const Color(0x66F4F8FF), 1);
    final star = Paint()..color = const Color(0xFFFFE58F);
    const drops = [0.45, 0.72, 0.55, 0.78, 0.5];
    for (var i = 0; i < drops.length; i++) {
      final x = size.width * (0.18 + i * 0.16);
      final y = size.height * drops[i];
      canvas.drawLine(Offset(x, 0), Offset(x, y), string);
      _star(canvas, Offset(x, y + 4), 6, star);
    }
  }

  @override
  bool shouldRepaint(_CribMobilePainter oldDelegate) => false;
}

class _CribRailPainter extends CustomPainter {
  const _CribRailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final wood = _stroke(const Color(0xFFC9A27E), 4);
    canvas.drawLine(const Offset(0, 3), Offset(size.width, 3), wood);
    for (var x = 12.0; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 3), Offset(x, size.height), wood);
    }
  }

  @override
  bool shouldRepaint(_CribRailPainter oldDelegate) => false;
}

/// A child's crayon drawing: a house under stars, or the school gate.
class _CrayonDoodlePainter extends CustomPainter {
  const _CrayonDoodlePainter({required this.schoolGate});

  final bool schoolGate;

  @override
  void paint(Canvas canvas, Size size) {
    final red = _stroke(_crayonRed, 2.6);
    final blue = _stroke(OmoriColors.dreamIndigo, 2.6);
    final mid = size.width / 2;
    final ground = size.height - 8;

    canvas.drawLine(
      Offset(mid - 100, ground + 2),
      Offset(mid + 100, ground - 1),
      _stroke(const Color(0xFF4F8F46), 3),
    );

    if (schoolGate) {
      // Posts and bars, then a grown-up and a small child holding on.
      for (var x = mid + 16; x <= mid + 76; x += 15) {
        canvas.drawLine(Offset(x, 16), Offset(x + 1, ground), blue);
      }
      canvas.drawLine(Offset(mid + 12, 28), Offset(mid + 80, 26), blue);
      void person(double x, double height) {
        final head = ground - height;
        canvas.drawCircle(Offset(x, head), 7, red);
        canvas.drawLine(Offset(x, head + 7), Offset(x, ground - 14), red);
        canvas.drawLine(Offset(x, ground - 14), Offset(x - 7, ground), red);
        canvas.drawLine(Offset(x, ground - 14), Offset(x + 7, ground), red);
      }

      person(mid - 56, 56);
      person(mid - 20, 40);
      canvas.drawLine(
        Offset(mid - 56, ground - 32),
        Offset(mid - 20, ground - 24),
        red,
      );
      return;
    }

    canvas.drawRect(Rect.fromLTRB(mid - 32, 36, mid + 30, ground), red);
    canvas.drawPath(
      Path()
        ..moveTo(mid - 40, 38)
        ..lineTo(mid - 2, 8)
        ..lineTo(mid + 38, 37),
      red,
    );
    canvas.drawRect(Rect.fromLTRB(mid - 8, ground - 20, mid + 8, ground), blue);
    _star(canvas, Offset(mid - 72, 24), 10, red);
    _star(canvas, Offset(mid + 68, 18), 8, blue);
    _star(canvas, Offset(mid + 86, 46), 6, red);
  }

  @override
  bool shouldRepaint(_CrayonDoodlePainter oldDelegate) =>
      oldDelegate.schoolGate != schoolGate;
}

/// Creases across a note that has been folded twice.
class _FoldPainter extends CustomPainter {
  const _FoldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Kept inside the top margin so it never strikes through the writing.
    canvas.drawLine(
      const Offset(0, 24),
      Offset(size.width, 24),
      _stroke(const Color(0x33111111), 1),
    );
    final corner = Path()
      ..moveTo(size.width - 26, 0)
      ..lineTo(size.width - 26, 26)
      ..lineTo(size.width, 26)
      ..close();
    canvas.drawPath(corner, Paint()..color = const Color(0xFFE9E2D0));
  }

  @override
  bool shouldRepaint(_FoldPainter oldDelegate) => false;
}

class _RuledPaperPainter extends CustomPainter {
  const _RuledPaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rule = _stroke(_noteLine.withValues(alpha: 0.6), 1);
    for (var y = 30.0; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }
    canvas.drawLine(
      const Offset(26, 0),
      Offset(26, size.height),
      _stroke(const Color(0x88C83737), 1),
    );
  }

  @override
  bool shouldRepaint(_RuledPaperPainter oldDelegate) => false;
}

/// Two people facing each other over coffee.
class _TablePainter extends CustomPainter {
  const _TablePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.width / 2;
    final reach = math.min(size.width * 0.36, 130.0);
    final top = size.height * 0.68;
    final figure = Paint()..color = const Color(0xFF3B4052);

    for (final side in const [-1.0, 1.0]) {
      final x = mid + side * reach;
      canvas.drawCircle(Offset(x, top - 46), 15, figure);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(x - 22, top - 28, x + 22, top),
          topLeft: const Radius.circular(20),
          topRight: const Radius.circular(20),
        ),
        figure,
      );

      final cup = mid + side * 30;
      canvas.drawRect(
        Rect.fromLTRB(cup - 8, top - 14, cup + 8, top),
        Paint()..color = _crayonRed,
      );
      canvas.drawPath(
        Path()
          ..moveTo(cup, top - 19)
          ..quadraticBezierTo(cup - 7, top - 27, cup, top - 34)
          ..quadraticBezierTo(cup + 7, top - 41, cup, top - 48),
        _stroke(const Color(0x885C5C5C), 1.5),
      );
    }

    final wood = _stroke(_wood, 6);
    canvas.drawLine(
      Offset(mid - reach - 12, top + 3),
      Offset(mid + reach + 12, top + 3),
      wood,
    );
    for (final side in const [-1.0, 1.0]) {
      final x = mid + side * reach * 0.6;
      canvas.drawLine(Offset(x, top + 6), Offset(x, size.height - 3), wood);
    }
  }

  @override
  bool shouldRepaint(_TablePainter oldDelegate) => false;
}
