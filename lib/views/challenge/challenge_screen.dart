import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_services.dart';
import '../../core/validation/validators.dart';
import '../../data/models/models.dart';
import '../../viewmodels/challenge_view_model.dart';
import '../routes.dart';

/// Challenge a friend: pick the questions, enter the friend's nickname,
/// then play the same set first. The friend sees it under Challenges.
class ChallengeScreen extends StatefulWidget {
  const ChallengeScreen({super.key});

  @override
  State<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends State<ChallengeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _friend = TextEditingController();
  List<Category> _categories = const [Category.any];
  Category _category = Category.any;
  Difficulty _difficulty = Difficulty.any;
  int _count = 10;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final loaded = await context.read<AppServices>().trivia.categories();
      if (mounted) setState(() => _categories = [Category.any, ...loaded]);
    } catch (_) {
      // The default "Any category" still works.
    }
  }

  @override
  void dispose() {
    _friend.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final settings = await context.read<ChallengeViewModel>().send(
      friendNickname: _friend.text,
      base: GameSettings(
        category: _category,
        difficulty: _difficulty,
        questionCount: _count,
      ),
    );
    if (settings == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Challenge sent to ${_friend.text.trim()}!')),
    );
    Navigator.of(
      context,
    ).pushReplacementNamed(AppRoutes.game, arguments: settings);
  }

  @override
  Widget build(BuildContext context) {
    final challenge = context.watch<ChallengeViewModel>();
    final theme = Theme.of(context);
    final guest = challenge.player.isGuest;

    final intro = <Widget>[
      Text(
        'Send the same questions to a friend. You play first, '
        'then they try to beat your score.',
        style: theme.textTheme.bodyLarge,
      ),
      if (guest)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            'Sign in with an account to send challenges.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _friend,
        maxLength: 15,
        validator: Validators.nickname,
        decoration: const InputDecoration(
          labelText: 'Friend’s nickname',
          prefixIcon: Icon(Icons.person_search_outlined),
        ),
      ),
    ];

    final options = <Widget>[
      DropdownButtonFormField<Category>(
        key: ValueKey(_categories.length),
        initialValue: _category,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Category'),
        items: [
          for (final category in _categories)
            DropdownMenuItem(value: category, child: Text(category.name)),
        ],
        onChanged: (value) =>
            setState(() => _category = value ?? Category.any),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<Difficulty>(
        initialValue: _difficulty,
        decoration: const InputDecoration(labelText: 'Difficulty'),
        items: [
          for (final difficulty in Difficulty.values)
            DropdownMenuItem(value: difficulty, child: Text(difficulty.label)),
        ],
        onChanged: (value) =>
            setState(() => _difficulty = value ?? Difficulty.any),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(
        initialValue: _count,
        decoration: const InputDecoration(labelText: 'Questions'),
        items: [
          for (final count in [5, 10, 15, 20])
            DropdownMenuItem(value: count, child: Text('$count')),
        ],
        onChanged: (value) => setState(() => _count = value ?? 10),
      ),
      const SizedBox(height: 16),
      if (challenge.error != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            challenge.error!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ),
      FilledButton.icon(
        onPressed: challenge.busy || guest ? null : _send,
        icon: challenge.busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.send),
        label: const Text('Send and play'),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Challenge a friend')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Tablet or landscape: friend on the left, options on the right.
              if (constraints.maxWidth >= 720) {
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 32,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: intro,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: options,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }
              // Phone: one column.
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [...intro, const SizedBox(height: 12), ...options],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
