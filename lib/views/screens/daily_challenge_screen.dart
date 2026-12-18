import 'package:flutter/material.dart';

import '../../view_models/daily_challenge_view_model.dart';
import '../../data/local/daily_progress.dart';
import 'question_screen.dart';

class DailyChallengeScreen extends StatefulWidget {
  const DailyChallengeScreen({super.key, required this.uid, this.viewModel});

  final String uid;

  /// Replaces the view-model in tests.
  final DailyChallengeViewModel? viewModel;

  @override
  State<DailyChallengeScreen> createState() => _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen> {
  late final _model =
      widget.viewModel ?? DailyChallengeViewModel(uid: widget.uid);

  @override
  void dispose() {
    // A view-model passed in by a test is disposed by the test.
    if (widget.viewModel == null) _model.dispose();
    super.dispose();
  }

  void _play() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestionScreen(
          settings: _model.settings,
          dailyOwnerUid: widget.uid,
          dailyDate: _model.now,
          onSaved: _model.refresh,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daily challenge')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListenableBuilder(
              listenable: _model,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    _model.category.value,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text('${DailyChallengeViewModel.questionCount} questions'),
                  const SizedBox(height: 16),
                  FutureBuilder<DailyProgress>(
                    future: _model.progress,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return TextButton(
                          onPressed: _model.refresh,
                          child: const Text('Retry loading today’s challenge'),
                        );
                      }
                      final progress = snapshot.data;
                      if (progress == null) {
                        return const LinearProgressIndicator();
                      }
                      if (_model.playedToday(progress)) {
                        return const Text('You finished today’s challenge.');
                      }
                      return FilledButton(
                        onPressed: _play,
                        child: const Text('Play today’s challenge'),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
