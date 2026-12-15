import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validation/validators.dart';
import '../../data/models/models.dart';
import '../../viewmodels/game_setup_view_model.dart';
import '../routes.dart';

/// Category (loaded from the API), difficulty, number of questions and the
/// names of 2–4 players for pass-and-play.
class GameSetupScreen extends StatefulWidget {
  const GameSetupScreen({super.key});

  @override
  State<GameSetupScreen> createState() => _GameSetupScreenState();
}

class _GameSetupScreenState extends State<GameSetupScreen> {
  final _formKey = GlobalKey<FormState>();

  // The controllers stay here so switching layouts keeps the player names.
  final _names = List.generate(4, (_) => TextEditingController());

  @override
  void dispose() {
    for (final controller in _names) {
      controller.dispose();
    }
    super.dispose();
  }

  void _startQuiz(GameSetupViewModel setup) {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final settings = setup.buildSettings([
      for (final controller in _names) controller.text,
    ]);
    Navigator.of(context).pushNamed(AppRoutes.game, arguments: settings);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final setup = context.watch<GameSetupViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Game Setup')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 600;
            final quizOptions = _buildQuizOptions(theme, setup);
            final playerOptions = _buildPlayerOptions(theme, setup);

            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 880),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Choose your round',
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        const Text('Pick your questions and who’s playing.'),
                        const SizedBox(height: 16),
                        if (wide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: quizOptions),
                              const SizedBox(width: 16),
                              Expanded(child: playerOptions),
                            ],
                          )
                        else ...[
                          quizOptions,
                          const SizedBox(height: 16),
                          playerOptions,
                        ],
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => _startQuiz(setup),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Start quiz'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildQuizOptions(ThemeData theme, GameSetupViewModel setup) {
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              'Questions',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            if (setup.loadingCategories) const LinearProgressIndicator(),
            if (setup.categoryError != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      setup.categoryError!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: setup.loadCategories,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            DropdownButtonFormField<Category>(
              // The key makes the field pick up the loaded list.
              key: ValueKey(setup.categories.length),
              initialValue: setup.categories.contains(setup.category)
                  ? setup.category
                  : Category.any,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final category in setup.categories)
                  DropdownMenuItem(value: category, child: Text(category.name)),
              ],
              onChanged: (value) {
                if (value != null) setup.category = value;
              },
            ),
            DropdownButtonFormField<Difficulty>(
              initialValue: setup.difficulty,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Difficulty'),
              items: [
                for (final difficulty in Difficulty.values)
                  DropdownMenuItem(
                    value: difficulty,
                    child: Text(difficulty.label),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setup.difficulty = value;
              },
            ),
            DropdownButtonFormField<int>(
              initialValue: setup.questionCount,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Question count'),
              validator: Validators.questionCount,
              items: [
                for (final count in GameSetupViewModel.questionCounts)
                  DropdownMenuItem(value: count, child: Text('$count')),
              ],
              onChanged: (value) {
                if (value != null) setup.questionCount = value;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerOptions(ThemeData theme, GameSetupViewModel setup) {
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              'Players',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Solo')),
                ButtonSegment(value: true, label: Text('Pass-and-play')),
              ],
              selected: {setup.passAndPlay},
              onSelectionChanged: (value) => setup.passAndPlay = value.first,
            ),
            if (setup.passAndPlay) ...[
              DropdownButtonFormField<int>(
                initialValue: setup.playerCount,
                decoration: const InputDecoration(
                  labelText: 'Number of players',
                ),
                items: [
                  for (final count in [2, 3, 4])
                    DropdownMenuItem(value: count, child: Text('$count')),
                ],
                onChanged: (value) {
                  if (value != null) setup.playerCount = value;
                },
              ),
              for (var index = 0; index < setup.playerCount; index++)
                TextFormField(
                  controller: _names[index],
                  maxLength: 15,
                  decoration: InputDecoration(labelText: 'Player ${index + 1}'),
                  textCapitalization: TextCapitalization.words,
                  validator: (value) => Validators.playerName(
                    value,
                    _names.take(setup.playerCount).map((c) => c.text),
                  ),
                ),
            ] else
              Text(
                'Play on your own. Your score goes to the leaderboards.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
