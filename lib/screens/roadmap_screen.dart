import 'package:flutter/material.dart';

import '../data/database_helper.dart';
import '../data/scenario_seed.dart';
import '../models/models.dart';
import '../models/pronouns.dart';
import '../services/sound_service.dart';
import '../theme/omori_theme.dart';
import '../widgets/sketchy_widgets.dart';
import 'home_screen.dart';
import 'live_roadmap_screen.dart';
import 'onboarding_screen.dart';

/// Loads a finished life and lays it out on the Life Board.
class RoadmapScreen extends StatefulWidget {
  final int sessionId;

  const RoadmapScreen({super.key, required this.sessionId});

  @override
  State<RoadmapScreen> createState() => _RoadmapScreenState();
}

class _RoadmapScreenState extends State<RoadmapScreen> {
  FullRoadmapView? _view;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await DatabaseHelper.instance.getFullRoadmap(widget.sessionId);
    if (!mounted) return;
    setState(() => _view = data);
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    if (view == null) {
      return const Scaffold(
        backgroundColor: OmoriColors.whiteSpace,
        body: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: OmoriColors.ink,
          ),
        ),
      );
    }

    final pronouns = Pronouns.fromSex(view.player.sex);
    final decisions = [
      for (final event in view.events)
        DecisionWithDetails(
          decision: event.decisionDetails.decision,
          scenario: scenarioWithPronouns(
            event.decisionDetails.scenario,
            pronouns,
          ),
          analysis: event.decisionDetails.analysis,
        ),
    ];

    return LiveRoadmapScreen(
      player: view.player,
      session: view.session,
      scenarios: [for (final item in decisions) item.scenario],
      milestoneAges: [
        for (final item in decisions) item.decision.ageAtDecision,
      ],
      decisions: decisions,
      ending: view.roadmap,
      eventSummaries: {
        for (final item in view.events)
          item.event.decisionId: item.event.eventSummary,
      },
      footer: _buildNextSteps(context),
    );
  }

  Widget _buildNextSteps(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: SketchButton(
              label: 'Live Another Life',
              sound: UiSound.confirm,
              inverted: true,
              showPointer: false,
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const OnboardingScreen(),
                  ),
                  (route) => route.isFirst,
                );
              },
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SketchButton(
              label: 'Return to White Space',
              sound: UiSound.back,
              showPointer: false,
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
                  (_) => false,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
