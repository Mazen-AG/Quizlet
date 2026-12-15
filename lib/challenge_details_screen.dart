import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'challenge_store.dart';
import 'pending_score_store.dart';
import 'question_screen.dart';

class ChallengeDetailsScreen extends StatefulWidget {
  const ChallengeDetailsScreen({
    super.key,
    required this.id,
    required this.uid,
  });

  final String id;
  final String uid;

  @override
  State<ChallengeDetailsScreen> createState() => _ChallengeDetailsScreenState();
}

class _ChallengeDetailsScreenState extends State<ChallengeDetailsScreen> {
  final _store = ChallengeStore(FirebaseFirestore.instance);
  late final _challenge = _store.watchChallenge(widget.id);
  late final _scores = _store.watchScores(widget.id);
  late var _pending = _hasPendingScore();
  bool _playing = false;

  Future<bool> _hasPendingScore() async {
    final scores = await PendingScoreStore().load(widget.uid);
    return scores.any((score) => score.challengeId == widget.id);
  }

  Future<void> _play(FriendChallenge challenge) async {
    setState(() => _playing = true);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => QuestionScreen(
          settings: challenge.settings,
          challengeId: challenge.id,
          loadQuestions: (_) => _store.loadQuestions(challenge.id),
          onSaved: () {
            if (!mounted) return;
            setState(() {
              _pending = _hasPendingScore();
            });
          },
        ),
      ),
    );
    if (mounted) {
      setState(() {
        _playing = false;
        _pending = _hasPendingScore();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Friend challenge')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: StreamBuilder<FriendChallenge?>(
              stream: _challenge,
              builder: (context, snapshot) {
                final challenge = snapshot.data;
                if (snapshot.hasError) {
                  return const Text('Could not open this challenge.');
                }
                if (challenge == null) {
                  return snapshot.connectionState == ConnectionState.waiting
                      ? const CircularProgressIndicator()
                      : const Text('Challenge unavailable.');
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        challenge.category,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      subtitle: Text(
                        '${challenge.questionCount} questions · ${challenge.difficulty}',
                      ),
                    ),
                    StreamBuilder<Map<String, int>>(
                      stream: _scores,
                      builder: (context, snapshot) {
                        final scores = snapshot.data;
                        if (snapshot.hasError) {
                          return const Text('Could not load challenge scores.');
                        }
                        if (scores == null) {
                          return const LinearProgressIndicator();
                        }
                        return FutureBuilder<bool>(
                          future: _pending,
                          builder: (context, pending) =>
                              _scoreCard(challenge, scores, pending),
                        );
                      },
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

  Widget _scoreCard(
    FriendChallenge challenge,
    Map<String, int> scores,
    AsyncSnapshot<bool> pending,
  ) {
    final otherUid = challenge.senderUid == widget.uid
        ? challenge.recipientUid
        : challenge.senderUid;
    final yours = scores[widget.uid];
    final theirs = scores[otherUid];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text('Your score: ${yours ?? 'Waiting'}'),
            Text('Friend’s score: ${theirs ?? 'Waiting'}'),
            if (yours != null && theirs != null)
              Text(
                yours == theirs
                    ? 'Tie'
                    : yours > theirs
                    ? 'You won!'
                    : 'Your friend won.',
              )
            else if (pending.data == true)
              const Text('Your score is waiting to sync.')
            else if (yours != null)
              const Text('Waiting for your friend to finish.')
            else
              FilledButton(
                onPressed: pending.data == false && !_playing
                    ? () => _play(challenge)
                    : null,
                child: const Text('Play challenge'),
              ),
            if (pending.hasError)
              const Text('Could not check your saved attempt.'),
          ],
        ),
      ),
    );
  }
}
