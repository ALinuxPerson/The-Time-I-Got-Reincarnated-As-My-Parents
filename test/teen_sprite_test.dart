import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/widgets/sketchy_widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String assetFor(int age, String mood, String sex) =>
      WindowSceneBackground.characterAssetForAge(age, mood, sex: sex);

  const stages = [
    ('infancy', [0, 2]),
    ('childhood', [3, 10]),
    ('teen', [11, 17]),
    ('adult', [18, 30]),
  ];
  const characters = [
    ('Male', 'boy'),
    ('Female', 'girl'),
    ('Non-binary', 'nonbinary'),
    ('Prefer not to say', 'undisclosed'),
  ];

  test('selects full-body sprites by age, character and mood', () {
    for (final (stage, ages) in stages) {
      for (final age in ages) {
        for (final (sex, character) in characters) {
          for (final (mood, pose) in [
            ('neutral', 'idle'),
            ('sad', stage == 'infancy' ? 'cry' : 'idle'),
            ('proud', 'happy'),
          ]) {
            expect(
              assetFor(age, mood, sex),
              endsWith('${character}_${stage}_$pose.webp'),
            );
          }
        }
        expect(
          assetFor(age, 'happy', 'Unspecified'),
          assetFor(age, 'happy', 'Prefer not to say'),
        );
      }
    }
  });

  test(
    'bundles every pose and retains the schoolboy and schoolgirl loops',
    () async {
      for (final (stage, ages) in stages) {
        for (final (sex, character) in characters) {
          for (final mood in [
            'neutral',
            'happy',
            if (stage == 'infancy') 'sad',
          ]) {
            final path = assetFor(ages.first, mood, sex);
            final bytes = await rootBundle.load(path);
            final codec = await ui.instantiateImageCodec(
              bytes.buffer.asUint8List(
                bytes.offsetInBytes,
                bytes.lengthInBytes,
              ),
            );
            try {
              if (stage == 'teen' &&
                  (character == 'boy' || character == 'girl')) {
                expect(codec.frameCount, 6, reason: path);
                expect(codec.repetitionCount, -1, reason: path);
              }
              final frame = await codec.getNextFrame();
              frame.image.dispose();
            } finally {
              codec.dispose();
            }
          }
        }
      }
    },
  );
}
