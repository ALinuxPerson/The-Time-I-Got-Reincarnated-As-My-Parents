import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/database_helper.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/scenario_seed.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/models/models.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/services/ai_service.dart';

void main() {
  test('marks only a usable Gemini reply as AI-generated', () async {
    final previousKey = AiService.runtimeApiKey;
    AiService.runtimeApiKey = 'test-key';
    addTearDown(() => AiService.runtimeApiKey = previousKey);

    final player = Player(
      name: 'Rene',
      age: 21,
      dreamSelfSummary: 'Write a novel.',
      createdAt: DateTime(2026),
    );
    final scenario = seedScenarios.first;
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'text': jsonEncode({
                      'child_reaction': 'Rene squeezes your finger.',
                      'interpretation': 'The small gesture brings comfort.',
                      'mood': 'happy',
                    }),
                  },
                ],
              },
            },
          ],
        }),
        200,
      );
    });

    final live = await AiService(client: client).analyzeDecision(
      player: player,
      scenario: scenario,
      choiceText: 'Sit beside the crib.',
      ageAtDecision: 1,
      priorDecisions: const [],
    );
    expect(live.generatedByAi, isTrue);
    expect(live.childReaction, 'Rene squeezes your finger.');

    final offline = await AiService(
      client: MockClient((_) async => http.Response('', 503)),
    ).analyzeDecision(
      player: player,
      scenario: scenario,
      choiceText: 'Sit beside the crib.',
      ageAtDecision: 1,
      priorDecisions: const [],
    );
    expect(offline.generatedByAi, isFalse);
    expect(offline.childReaction, isNotEmpty);
  });

  test('restores a saved Gemini key and persists its removal', () async {
    sqfliteFfiInit();
    final directory = await Directory.systemTemp.createTemp('gemini-key-test');
    final previousDatabase = DatabaseHelper.instance;
    final previousKey = AiService.runtimeApiKey;
    final database = DatabaseHelper.forTest(
      factory: databaseFactoryFfi,
      path: '${directory.path}/life.db',
    );
    DatabaseHelper.instance = database;
    addTearDown(() async {
      DatabaseHelper.instance = previousDatabase;
      AiService.runtimeApiKey = previousKey;
      await database.close();
      await directory.delete(recursive: true);
    });

    await AiService.saveApiKey('  sample-key  ');
    await database.close();
    AiService.runtimeApiKey = null;
    await AiService.restoreApiKey();
    expect(AiService.activeApiKey, 'sample-key');

    await AiService.saveApiKey('  ');
    await database.close();
    await AiService.restoreApiKey();
    expect(AiService.runtimeApiKey, isNull);
  });

  test('retains known sources and leaves older save data unknown', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('response-source-test');
    final database = DatabaseHelper.forTest(
      factory: databaseFactoryFfi,
      path: '${dir.path}/life.db',
    );
    addTearDown(() async {
      await database.close();
      await dir.delete(recursive: true);
    });

    final player = await database.createPlayer(
      name: 'Rene',
      age: 21,
      dreamSelfSummary: 'Write a novel.',
    );
    final session = await database.createSession(
      playerId: player.playerId!,
      targetAge: player.age,
    );
    final scenarios = await database.getScenariosForTargetAge(player.age);
    Future<void> saveReply(int index, {required bool generatedByAi}) async {
      final decision = await database.insertDecision(
        sessionId: session.sessionId!,
        scenarioId: scenarios[index].scenarioId!,
        choiceText: 'Sit beside them.',
        ageAtDecision: index + 1,
      );
      await database.insertAiAnalysis(
        decisionId: decision.decisionId!,
        interpretation: 'They felt heard.',
        childReaction: 'They smile.',
        mood: 'happy',
        generatedByAi: generatedByAi,
      );
    }

    await saveReply(0, generatedByAi: false);
    final beforeUpgrade = await database.database;
    await beforeUpgrade.execute('DROP TABLE GAME_SETTING');
    await beforeUpgrade.execute(
      'ALTER TABLE AI_ANALYSIS DROP COLUMN generated_by_ai',
    );
    await beforeUpgrade.setVersion(3);
    await database.close();

    await saveReply(1, generatedByAi: true);
    await saveReply(2, generatedByAi: false);
    final saved = await database.getDecisionsForSession(session.sessionId!);
    expect(
      saved.map((item) => item.analysis?.generatedByAi),
      orderedEquals([null, true, false]),
    );
    expect(await database.getSetting('gemini_api_key'), isNull);
  });
}
