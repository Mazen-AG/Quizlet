import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'challenge_details_screen.dart';
import 'challenge_store.dart';
import 'game_setup_screen.dart';
import 'trivia_api.dart';
import 'trivia_repository.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key, required this.uid});

  final String uid;

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  final _store = ChallengeStore(FirebaseFirestore.instance);
  late var _inbox = _store.watchInbox(widget.uid);
  bool _sent = false;
  bool _busy = false;

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _copyCode() async {
    setState(() => _busy = true);
    try {
      await _store.enableFriendCode(widget.uid);
      if (!mounted) return;
      await Clipboard.setData(ClipboardData(text: widget.uid));
      if (mounted) _message('Friend code copied.');
    } catch (_) {
      if (mounted) {
        _message('Could not copy your friend code. Try again online.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _newChallenge() async {
    final form = GlobalKey<FormState>();
    var code = '';
    final friend = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Challenge a friend'),
        content: Form(
          key: form,
          child: TextFormField(
            decoration: const InputDecoration(labelText: 'Friend code'),
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (value) => code = value.trim(),
            validator: (_) {
              if (code == widget.uid) return 'Enter your friend’s code.';
              if (!ChallengeStore.isFriendCode(code)) {
                return 'Enter a valid friend code.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(dialogContext, code);
              }
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (!mounted || friend == null) return;
    final settings = await Navigator.of(context).push<GameSettings>(
      MaterialPageRoute(
        builder: (routeContext) => GameSetupScreen(
          challengeSetup: true,
          onStart: (settings) => Navigator.pop(routeContext, settings),
        ),
      ),
    );
    if (!mounted || settings == null) return;
    setState(() => _busy = true);
    try {
      final round = await TriviaRepository().loadRound(settings);
      await _store.send(
        senderUid: widget.uid,
        recipientUid: friend,
        settings: settings,
        questions: round.questions,
      );
      if (!mounted) return;
      setState(() => _sent = true);
      _message('Challenge sent.');
    } on TriviaException catch (error) {
      if (mounted) _message(error.message);
    } on FormatException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Could not send the challenge. Try again online.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Friend challenges')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: StreamBuilder<List<FriendChallenge>>(
              stream: _inbox,
              builder: (context, snapshot) {
                final challenges = (snapshot.data ?? [])
                    .where(
                      (challenge) => _sent
                          ? challenge.senderUid == widget.uid
                          : challenge.recipientUid == widget.uid,
                    )
                    .toList();
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _busy ? null : _newChallenge,
                          icon: const Icon(Icons.add),
                          label: const Text('New challenge'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _copyCode,
                          icon: const Icon(Icons.copy),
                          label: const Text('Copy my friend code'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'To challenge someone, ask them for their friend code.',
                    ),
                    const SizedBox(height: 16),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Received')),
                        ButtonSegment(value: true, label: Text('Sent')),
                      ],
                      selected: {_sent},
                      onSelectionChanged: (value) =>
                          setState(() => _sent = value.first),
                    ),
                    const SizedBox(height: 16),
                    if (_busy) const LinearProgressIndicator(),
                    if (snapshot.hasError) ...[
                      const Text('Could not load challenges.'),
                      TextButton(
                        onPressed: () => setState(
                          () => _inbox = _store.watchInbox(widget.uid),
                        ),
                        child: const Text('Retry'),
                      ),
                    ] else if (!snapshot.hasData)
                      const Center(child: CircularProgressIndicator())
                    else if (challenges.isEmpty)
                      Text(
                        _sent
                            ? 'No challenges sent yet.'
                            : 'No challenges received yet.',
                      )
                    else
                      for (final challenge in challenges)
                        Card(
                          child: ListTile(
                            title: Text(challenge.category),
                            subtitle: Text(
                              '${challenge.questionCount} questions · ${challenge.difficulty}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ChallengeDetailsScreen(
                                  id: challenge.id,
                                  uid: widget.uid,
                                ),
                              ),
                            ),
                          ),
                        ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
