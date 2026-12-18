import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/local/player_store.dart';

class PlayerRepository {
  /// [local] and [db] can be replaced in tests.
  PlayerRepository({PlayerStore? local, FirebaseFirestore? db})
    : _local = local ?? PlayerStore(),
      _db = db ?? FirebaseFirestore.instance;

  final PlayerStore _local;
  final FirebaseFirestore _db;

  Future<LocalPlayer> open(LocalPlayer account) async {
    final saved = await _local.load(account.uid);
    final player = account.withNickname(saved?.displayName);
    await _local.save(player);
    return player;
  }

  Stream<LocalPlayer> watchProfile(LocalPlayer player) {
    return _db
        .collection('players')
        .doc(player.uid)
        .snapshots()
        .where((doc) => doc.exists && !doc.metadata.hasPendingWrites)
        .asyncMap((doc) async {
          final updated = player.withNickname(
            doc.data()!['nickname'] as String,
          );
          await _local.save(updated);
          return updated;
        });
  }

  // Claim the new name and release the old one together, even on two devices.
  Future<bool> reserveNickname(String uid, String name) {
    final profile = _db.collection('players').doc(uid);
    final names = _db.collection('nicknames');
    final key = name.toLowerCase();
    final claim = names.doc('n_$key');

    return _db.runTransaction<bool>((transaction) async {
      final current = await transaction.get(profile);
      final previous = current.data()?['nickname'] as String?;
      final oldKey = previous?.toLowerCase();
      if (oldKey != key) {
        if ((await transaction.get(claim)).exists) return false;
        transaction.set(claim, {'uid': uid});
        if (oldKey != null) transaction.delete(names.doc('n_$oldKey'));
      }
      transaction.set(profile, {'nickname': name});
      return true;
    }, timeout: const Duration(seconds: 12));
  }
}
