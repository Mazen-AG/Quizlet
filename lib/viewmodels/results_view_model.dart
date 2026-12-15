import 'package:flutter/foundation.dart' hide Category;

import '../data/models/models.dart';
import '../data/repositories/match_repository.dart';

/// Loads one saved match for the Results & Review screen.
class ResultsViewModel extends ChangeNotifier {
  ResultsViewModel(this._matches, this.matchId);

  final MatchRepository _matches;
  final String matchId;

  MatchRecord? _match;
  bool _loading = true;

  MatchRecord? get match => _match;
  bool get loading => _loading;

  Future<void> load() async {
    _match = await _matches.byId(matchId);
    _loading = false;
    notifyListeners();
  }
}
