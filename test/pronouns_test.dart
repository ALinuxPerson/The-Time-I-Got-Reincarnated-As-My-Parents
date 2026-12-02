import 'package:flutter_test/flutter_test.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/scenario_seed.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/models/models.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/models/pronouns.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/services/ai_service.dart';

void main() {
  final neutralWords = RegExp(
    r'\b(they|them|their|theirs|themselves)\b',
    caseSensitive: false,
  );

  Iterable<String> textOf(Scenario scenario) => [
    scenario.description,
    ...scenario.presetChoices,
  ];

  Scenario titled(String title, Pronouns pronouns) => scenarioWithPronouns(
    seedScenarios.firstWhere((scenario) => scenario.title == title),
    pronouns,
  );

  Player playerOf(String sex) => Player(
    name: 'Alex',
    sex: sex,
    age: 20,
    dreamSelfSummary: 'Write a novel.',
    createdAt: DateTime(2026),
  );

  test('follows the sex chosen at onboarding', () {
    expect(Pronouns.fromSex('Male'), Pronouns.he);
    expect(Pronouns.fromSex('Female'), Pronouns.she);
    for (final sex in ['Non-binary', 'Prefer not to say', 'Unspecified']) {
      expect(Pronouns.fromSex(sex), Pronouns.they, reason: sex);
    }
  });

  test('words every scenario without leftover markup or neutral words', () {
    for (final pronouns in Pronouns.values) {
      for (final seed in seedScenarios) {
        for (final text in textOf(scenarioWithPronouns(seed, pronouns))) {
          expect(text, isNot(matches(RegExp(r'[{}|]'))));
          if (pronouns != Pronouns.they) {
            expect(text, isNot(matches(neutralWords)));
          }
        }
      }
    }
  });

  test('keeps verbs and contractions in agreement', () {
    const title = 'The Empty Chair at Dinner';
    expect(
      titled(title, Pronouns.she).description,
      startsWith('She’s moved out or grown busy with her own life.'),
    );
    expect(
      titled(title, Pronouns.he).description,
      contains('Tonight he cancels dinner again'),
    );
    expect(
      titled(title, Pronouns.they).description,
      contains('Tonight they cancel dinner again'),
    );
  });

  test('rewords a stored neutral row and keeps its id', () {
    final seed = titled('The Quiet Heartbreak', Pronouns.they);
    final stored = Scenario.fromMap({...seed.toMap(), 'scenario_id': 7});
    final worded = scenarioWithPronouns(stored, Pronouns.he);

    expect(worded.scenarioId, 7);
    expect(worded.description, startsWith('He comes home and collapses'));
    expect(
      worded.presetChoices,
      contains(
        'Hold him while he cries without offering a single piece of advice.',
      ),
    );
  });

  test('words offline results and scores gendered choices alike', () async {
    AiService.runtimeApiKey = null;
    for (final (sex, possessive) in [
      ('Male', 'his'),
      ('Female', 'her'),
      ('Non-binary', 'their'),
    ]) {
      final scenario = titled('The Fork in the Road', Pronouns.fromSex(sex));
      final result = await AiService().analyzeDecision(
        player: playerOf(sex),
        scenario: scenario,
        choiceText: scenario.presetChoices.first,
        ageAtDecision: 18,
        priorDecisions: const [],
      );
      expect(result.mood, 'happy', reason: sex);
      expect(result.childReaction, contains('in $possessive shoulders'));
    }
  }, skip: AiService.hasApiKey);

  test('leaves no neutral words in gendered offline writing', () async {
    AiService.runtimeApiKey = null;
    final ai = AiService();
    final player = playerOf('Female');

    final written = <String>[];
    for (final seed in seedScenarios) {
      final scenario = scenarioWithPronouns(seed, Pronouns.she);
      for (final choice in scenario.presetChoices) {
        final result = await ai.analyzeDecision(
          player: player,
          scenario: scenario,
          choiceText: choice,
          ageAtDecision: scenario.minAge,
          priorDecisions: const [],
        );
        written.addAll([result.childReaction, result.interpretation]);
      }
    }

    // No decisions gives the unfulfilled ending; a warm one gives the other.
    for (final mood in [null, 'happy']) {
      final story = await ai.generateStoryRoadmap(
        player: player,
        targetAge: 20,
        decisions: [
          if (mood != null)
            DecisionWithDetails(
              scenario: seedScenarios.first,
              decision: Decision(
                decisionId: 1,
                sessionId: 1,
                scenarioId: 1,
                choiceText: 'Listen.',
                ageAtDecision: 1,
                createdAt: DateTime(2026),
              ),
              analysis: AiAnalysis(
                decisionId: 1,
                interpretation: 'A warm moment.',
                childReaction: 'She smiles.',
                mood: mood,
              ),
            ),
        ],
      );
      written.add(story.generatedStory);
    }

    for (final text in written) {
      expect(text, isNot(matches(neutralWords)));
    }
  }, skip: AiService.hasApiKey);
}
