import 'package:flutter/material.dart';

import '../models/models.dart';
import 'sketchy_widgets.dart';

class MessageChoiceStage extends StatefulWidget {
  const MessageChoiceStage({
    super.key,
    required this.scenario,
    required this.contactName,
    required this.onSubmit,
  });

  final Scenario scenario;
  final String contactName;
  final ValueChanged<String> onSubmit;

  @override
  State<MessageChoiceStage> createState() => _MessageChoiceStageState();
}

class _MessageChoiceStageState extends State<MessageChoiceStage> {
  static const _panel = Color(0xFF080E18);
  static const _incoming = Color(0xFFEFF3F7);
  static const _ink = Color(0xFF17212D);
  static const _light = Color(0xFFF4F8FF);
  static const _muted = Color(0xFFB6C3D1);
  static const _outline = Color(0xFF647488);
  static const _blue = Color(0xFF096FB9);

  static const _messageStyle = TextStyle(
    inherit: false,
    color: _light,
    fontSize: 16,
    height: 1.4,
    textBaseline: TextBaseline.alphabetic,
  );
  static const _incomingShape = BorderRadiusDirectional.only(
    topStart: Radius.circular(21),
    topEnd: Radius.circular(21),
    bottomEnd: Radius.circular(21),
    bottomStart: Radius.circular(6),
  );
  static const _replyShape = BorderRadiusDirectional.only(
    topStart: Radius.circular(21),
    topEnd: Radius.circular(21),
    bottomStart: Radius.circular(21),
    bottomEnd: Radius.circular(6),
  );

  final _draft = TextEditingController();
  bool _promptComplete = false;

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

  @override
  Widget build(BuildContext context) {
    final scenario = widget.scenario;

    return LayoutBuilder(
      // A short panel keeps its room for the messages, not the contact card.
      builder: (context, panel) =>
          _buildPanel(scenario, short: panel.maxHeight < 360),
    );
  }

  Widget _buildPanel(Scenario scenario, {required bool short}) {
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, short ? 8 : 18, 16, 14),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bubbleWidth = constraints.maxWidth * 0.88;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!short) ...[
                        Center(
                          child: ClipOval(
                            child: ArtworkImage(
                              assetPath: characterPortraitAssetForStage(
                                scenario.ageStage,
                                'neutral',
                              ),
                              width: 70,
                              height: 70,
                              fallbackBuilder: (_) => const CircleAvatar(
                                radius: 35,
                                backgroundColor: _blue,
                                foregroundColor: _light,
                                child: Icon(Icons.person_outline_rounded),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Semantics(
                        header: true,
                        child: Text(
                          widget.contactName,
                          textAlign: TextAlign.center,
                          style: _messageStyle.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!short) ...[
                        const SizedBox(height: 2),
                        Text(
                          scenario.title,
                          textAlign: TextAlign.center,
                          style: _messageStyle.copyWith(
                            color: _muted,
                            fontSize: 14,
                          ),
                        ),
                      ],
                      SizedBox(height: short ? 8 : 24),
                      if (scenario.description.isNotEmpty)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: SizedBox(
                            width: bubbleWidth,
                            child: DecoratedBox(
                              decoration: const BoxDecoration(
                                color: _incoming,
                                borderRadius: _incomingShape,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 12,
                                ),
                                child: TypewriterText(
                                  text: scenario.description,
                                  style: _messageStyle.copyWith(color: _ink),
                                  onCompleted: () =>
                                      setState(() => _promptComplete = true),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (_canReply && scenario.presetChoices.isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const SizedBox(height: 18),
                            Text(
                              'Choose a reply',
                              textAlign: TextAlign.end,
                              style: _messageStyle.copyWith(
                                color: _muted,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...cascade([
                              for (final choice in scenario.presetChoices)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 5),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: bubbleWidth,
                                    ),
                                    child: TextButton(
                                      style: TextButton.styleFrom(
                                        foregroundColor: _light,
                                        backgroundColor: _blue,
                                        overlayColor: _light,
                                        minimumSize: const Size(0, 48),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 15,
                                          vertical: 10,
                                        ),
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: _replyShape,
                                        ),
                                      ),
                                      onPressed: () => _send(choice),
                                      child: Text(choice, style: _messageStyle),
                                    ),
                                  ),
                                ),
                            ]),
                          ],
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildComposer() {
    const composerBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(22)),
      borderSide: BorderSide(color: _outline),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _draft,
              enabled: _canReply,
              style: _messageStyle,
              cursorColor: _light,
              maxLines: 3,
              minLines: 1,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Write a reply…',
                hintStyle: _messageStyle.copyWith(color: _muted, fontSize: 14),
                filled: true,
                fillColor: const Color(0x50080E18),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 12,
                ),
                enabledBorder: composerBorder,
                disabledBorder: composerBorder,
                focusedBorder: composerBorder.copyWith(
                  borderSide: const BorderSide(color: _light, width: 2),
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _draft,
            builder: (context, value, child) => IconButton(
              tooltip: 'Send reply',
              style: IconButton.styleFrom(
                foregroundColor: _light,
                disabledForegroundColor: _outline,
                minimumSize: const Size.square(48),
              ),
              onPressed: _canReply && value.text.trim().isNotEmpty
                  ? () => _send(value.text)
                  : null,
              icon: const Icon(Icons.send_rounded, size: 25),
            ),
          ),
        ],
      ),
    );
  }
}
