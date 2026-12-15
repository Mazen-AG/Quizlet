import 'package:flutter/material.dart';

import 'match_history_store.dart';
import 'match_result.dart';
import 'results_screen.dart';

class MatchHistoryScreen extends StatefulWidget {
  const MatchHistoryScreen({super.key, required this.ownerUid});

  final String ownerUid;

  @override
  State<MatchHistoryScreen> createState() => _MatchHistoryScreenState();
}

class _MatchHistoryScreenState extends State<MatchHistoryScreen> {
  final _store = MatchHistoryStore.instance;
  late Future<List<MatchSummary>> _matches;
  String? _openingId;

  @override
  void initState() {
    super.initState();
    _matches = _store.loadHistory(widget.ownerUid);
  }

  Future<void> _openMatch(MatchSummary summary) async {
    if (_openingId != null) return;
    setState(() => _openingId = summary.id);
    try {
      final result = await _store.loadMatch(widget.ownerUid, summary.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ResultsScreen(result: result)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this match.')),
      );
    } finally {
      if (mounted) setState(() => _openingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final format = MaterialLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Match history')),
      body: SafeArea(
        child: FutureBuilder<List<MatchSummary>>(
          future: _matches,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Could not load match history.'),
                    TextButton(
                      onPressed: () => setState(() {
                        _matches = _store.loadHistory(widget.ownerUid);
                      }),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }
            final matches = snapshot.requireData;
            if (matches.isEmpty) {
              return const Center(child: Text('No saved matches yet.'));
            }

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: matches.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final match = matches[index];
                    final date = format.formatShortDate(match.playedAt);
                    final time = format.formatTimeOfDay(
                      TimeOfDay.fromDateTime(match.playedAt),
                    );
                    final players = match.playerCount == 1
                        ? 'Solo'
                        : '${match.playerCount} players';
                    return Card(
                      margin: EdgeInsets.zero,
                      color: colors.surfaceContainerLow,
                      child: ListTile(
                        leading: const Icon(Icons.history),
                        title: Text(
                          match.isSample ? 'Sample round' : match.category,
                        ),
                        subtitle: Text('$date · $time · $players'),
                        trailing: _openingId == match.id
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text('${match.score} pts'),
                        onTap: _openingId == null
                            ? () => _openMatch(match)
                            : null,
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
