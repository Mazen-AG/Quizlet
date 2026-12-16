import 'package:flutter/material.dart';
import 'profilePage.dart';
import 'game_settings.dart';
import 'question_screen.dart';
import 'trivia_api.dart';
import 'trivia_repository.dart';
import 'voice_command_button.dart';

export 'game_settings.dart';

class GameSetupScreen extends StatefulWidget {
  const GameSetupScreen({
    super.key,
    this.onStart,
    this.initialPassAndPlay = false,
    this.challengeSetup = false,
    this.trivia,
  });

  final ValueChanged<GameSettings>? onStart;

  /// Loads the categories. It can be replaced in tests.
  final TriviaRepository? trivia;
  final bool initialPassAndPlay;
  final bool challengeSetup;

  @override
  State<GameSetupScreen> createState() => _GameSetupScreenState();
}

class _GameSetupScreenState extends State<GameSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _trivia = widget.trivia ?? TriviaRepository();

  // The controllers stay here so switching layouts keeps the player names.
  final _names = List.generate(4, (_) => TextEditingController());

  static const _anyCategory = 0;
  int _categoryId = _anyCategory;
  Map<int, String> _categories = TriviaApi.basicCategories;
  bool _loadingCategories = true;
  bool _categoryLoadFailed = false;
  bool _savedCategories = false;
  String _difficulty = 'Any difficulty';
  int _questionCount = 10;
  int _playerCount = 2;
  late bool _passAndPlay = widget.initialPassAndPlay;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final result = await _trivia.loadCategories();
      if (!mounted) return;
      setState(() {
        _categories = result.categories;
        _savedCategories = result.offline;
        if (!_categories.containsKey(_categoryId)) _categoryId = _anyCategory;
        _loadingCategories = false;
        _categoryLoadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingCategories = false;
        _categoryLoadFailed = true;
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _names) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _validateName(String? text) {
    final name = text?.trim().toLowerCase() ?? '';
    if (name.isEmpty) return 'Enter a player name';

    final matchingNames = _names
        .take(_playerCount)
        .where((controller) => controller.text.trim().toLowerCase() == name);
    return matchingNames.length > 1 ? 'Use a different name' : null;
  }

  void _startQuiz() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final settings = GameSettings(
      category: _categories[_categoryId] ?? 'Any category',
      categoryId: _categoryId == _anyCategory ? null : _categoryId,
      difficulty: _difficulty,
      questionCount: _questionCount,
      playerNames: _passAndPlay
          ? List.unmodifiable(
              _names.take(_playerCount).map((name) => name.text.trim()),
            )
          : const [],
    );

    final onStart = widget.onStart;
    if (onStart != null) {
      onStart(settings);
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => QuestionScreen(settings: settings)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.challengeSetup ? 'Challenge setup' : 'Game Setup'),
        actions: [
          VoiceCommandButton(
            commands: {
              'start': [
                'start',
                'go',
                'play',
                widget.challengeSetup ? 'send' : 'start quiz',
              ],
              if (!widget.challengeSetup) ...{
                'passAndPlay': ['pass and play', 'pass-and-play'],
                'solo': ['solo', 'alone', 'single player'],
              },
            },
            onCommand: (action) {
              switch (action) {
                case 'start':
                  _startQuiz();
                case 'passAndPlay':
                  setState(() => _passAndPlay = true);
                case 'solo':
                  setState(() => _passAndPlay = false);
              }
            },
          ),
          IconButton(
            tooltip: 'Profile',
            icon: const Icon(Icons.account_circle),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const profilePage()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 600;
            final quizOptions = _buildQuizOptions(theme);
            final playerOptions = _buildPlayerOptions(theme);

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
                        Text(
                          widget.challengeSetup
                              ? 'Both players will get these questions.'
                              : 'Pick your questions and who’s playing.',
                        ),
                        const SizedBox(height: 16),
                        if (widget.challengeSetup)
                          quizOptions
                        else if (wide)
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
                          onPressed: _startQuiz,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(
                            widget.challengeSetup
                                ? 'Send challenge'
                                : 'Start quiz',
                          ),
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

  Widget _buildQuizOptions(ThemeData theme) {
    return Card(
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
            _dropdown(
              'Category',
              _categoryId,
              [_anyCategory, ..._categories.keys],
              (value) => _categoryId = value,
              optionLabel: (id) => _categories[id] ?? 'Any category',
            ),
            if (_loadingCategories)
              const Text('Loading categories…')
            else if (_categoryLoadFailed || _savedCategories)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(
                    _savedCategories
                        ? 'Showing saved categories.'
                        : 'Showing basic categories.',
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _loadingCategories = true);
                      _loadCategories();
                    },
                    child: const Text('Retry categories'),
                  ),
                ],
              ),
            _dropdown('Difficulty', _difficulty, [
              'Any difficulty',
              'Easy',
              'Medium',
              'Hard',
            ], (value) => _difficulty = value),
            _dropdown('Question count', _questionCount, [
              for (var count = 5; count <= 50; count += 5) count,
            ], (value) => _questionCount = value),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerOptions(ThemeData theme) {
    return Card(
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
              selected: {_passAndPlay},
              onSelectionChanged: (value) =>
                  setState(() => _passAndPlay = value.first),
            ),
            if (_passAndPlay) ...[
              _dropdown('Number of players', _playerCount, [
                2,
                3,
                4,
              ], (value) => _playerCount = value),
              for (var index = 0; index < _playerCount; index++)
                TextFormField(
                  controller: _names[index],
                  decoration: InputDecoration(labelText: 'Player ${index + 1}'),
                  textCapitalization: TextCapitalization.words,
                  validator: _validateName,
                ),
            ] else
              Text(
                'Play on your own.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dropdown<T>(
    String label,
    T selected,
    List<T> choices,
    ValueChanged<T> onChanged, {
    String Function(T)? optionLabel,
  }) {
    return DropdownButtonFormField<T>(
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final choice in choices)
          DropdownMenuItem<T>(
            value: choice,
            child: Text(optionLabel?.call(choice) ?? '$choice'),
          ),
      ],
      onChanged: (value) {
        if (value != null) setState(() => onChanged(value));
      },
    );
  }
}
