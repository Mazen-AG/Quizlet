import '../../core/network/app_exception.dart';
import '../models/models.dart';
import '../sources/local/match_dao.dart';
import '../sources/remote/auth_source.dart';
import '../sources/remote/cloud_source.dart';

/// Sign-in, registration and the local player profile.
class AuthRepository {
  AuthRepository({
    required AuthSource auth,
    required CloudSource cloud,
    required MatchDao matchDao,
  }) : _auth = auth,
       _cloud = cloud,
       _matchDao = matchDao;

  final AuthSource _auth;
  final CloudSource _cloud;
  final MatchDao _matchDao;

  static const localGuestId = 'local-guest';

  bool get onlineAccountsAvailable => _auth.isAvailable;

  /// Restores the player that was signed in when the app was last closed.
  Future<PlayerProfile?> restoreSession() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return _profileFor(user);
  }

  Future<PlayerProfile> signIn(String email, String password) async {
    final user = await _auth.signIn(email.trim(), password);
    return _profileFor(user);
  }

  /// Creates the account, then claims the nickname. If the nickname is
  /// taken the error is shown and the player can pick another one.
  Future<PlayerProfile> register({
    required String email,
    required String password,
    required String nickname,
  }) async {
    final user = await _auth.register(email.trim(), password);
    await _cloud.reserveNickname(user.uid, nickname.trim());
    await _cloud.savePlayer(user.uid, nickname.trim(), user.email);
    final profile = PlayerProfile(
      id: user.uid,
      nickname: nickname.trim(),
      email: user.email,
    );
    await _matchDao.upsertPlayer(profile);
    return profile;
  }

  /// Guest mode. Uses Firebase anonymous sign-in when it is available and
  /// falls back to a local-only guest otherwise. Guests play offline only.
  Future<PlayerProfile> continueAsGuest() async {
    String id = localGuestId;
    if (_auth.isAvailable) {
      try {
        id = (await _auth.signInAnonymously()).uid;
      } on AppException {
        id = localGuestId;
      }
    }
    final profile = PlayerProfile(id: id, nickname: 'Guest', isGuest: true);
    await _matchDao.upsertPlayer(profile);
    return profile;
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordReset(email.trim());

  Future<void> signOut() => _auth.signOut();

  Future<PlayerProfile> changeNickname(
    PlayerProfile player,
    String nickname,
  ) async {
    if (!player.isGuest) {
      await _cloud.reserveNickname(player.id, nickname.trim());
      await _cloud.savePlayer(player.id, nickname.trim(), player.email);
    }
    final updated = PlayerProfile(
      id: player.id,
      nickname: nickname.trim(),
      email: player.email,
      isGuest: player.isGuest,
    );
    await _matchDao.upsertPlayer(updated);
    return updated;
  }

  /// Local profile first (works offline), then the cloud nickname.
  Future<PlayerProfile> _profileFor(AuthUser user) async {
    if (user.isAnonymous) {
      final profile = PlayerProfile(
        id: user.uid,
        nickname: 'Guest',
        isGuest: true,
      );
      await _matchDao.upsertPlayer(profile);
      return profile;
    }
    final local = await _matchDao.player(user.uid);
    String? nickname = local?.nickname;
    try {
      nickname = await _cloud.nicknameOf(user.uid) ?? nickname;
    } on AppException {
      // Offline: keep the local nickname.
    }
    final profile = PlayerProfile(
      id: user.uid,
      nickname: nickname ?? user.email?.split('@').first ?? 'Player',
      email: user.email,
    );
    await _matchDao.upsertPlayer(profile);
    return profile;
  }
}
