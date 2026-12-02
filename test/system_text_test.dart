import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/services/sound_service.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/theme/omori_theme.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/widgets/sketchy_widgets.dart';

void main() {
  testWidgets('types the system tag in monospace and the rest as before', (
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

    const tag = '[ SYSTEM: REWINDING TIMELINE ]';
    const text = '$tag\n\nYears before you were born.';
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TypewriterText(text: text))),
    );

    List<TextSpan> spans() {
      final shown = tester.widget<Text>(find.byType(Text)).textSpan!;
      return (shown as TextSpan).children!.cast<TextSpan>();
    }

    // Partway through the tag it is already monospace.
    await tester.pump(const Duration(milliseconds: 310));
    expect(spans().single.text, tag.substring(0, 10));
    expect(spans().single.style!.fontFamily, 'monospace');

    await tester.tap(find.byType(TypewriterText));
    await tester.pump();
    expect(spans().map((span) => span.text).join(), text);
    expect(spans().first.text, tag);
    expect(spans().first.style!.fontFamily, 'monospace');
    expect(spans().last.style, isNull);
  });
}
