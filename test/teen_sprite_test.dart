import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/widgets/sketchy_widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String assetFor(int age, String mood, String sex) =>
      WindowSceneBackground.characterAssetForAge(age, mood, sex: sex);

  test('dresses only teenage boys and girls in school uniform', () {
    for (final age in [11, 17]) {
      expect(assetFor(age, 'sad', 'Male'), endsWith('boy_teen_idle.webp'));
      expect(assetFor(age, 'proud', 'Female'), endsWith('girl_teen_happy.webp'));
    }
    expect(assetFor(10, 'happy', 'Male'), endsWith('standing_childhood.png'));
    expect(assetFor(18, 'happy', 'Female'), endsWith('standing_adult.png'));
    for (final sex in ['Non-binary', 'Prefer not to say', 'Unspecified']) {
      expect(assetFor(14, 'happy', sex), endsWith('standing_teen.png'));
    }
  });

  test('bundles each uniform sprite as a looping animation', () async {
    for (final sex in ['Male', 'Female']) {
      for (final mood in ['neutral', 'happy']) {
        final bytes = await rootBundle.load(assetFor(14, mood, sex));
        final codec = await ui.instantiateImageCodec(
          bytes.buffer.asUint8List(),
        );
        expect(codec.frameCount, 6, reason: '$sex $mood');
        expect(codec.repetitionCount, -1, reason: '$sex $mood');
        codec.dispose();
      }
    }
  });
}
