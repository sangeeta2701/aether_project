import 'package:cloud_firestore/cloud_firestore.dart';

/// Manages raid join logic with atomic Firestore transactions.
///
/// WHY TRANSACTIONS: In a high-concurrency environment, a naive get() + update()
/// pattern creates a race condition — two clients can read slots_filled = 14,
/// both increment to 15, and both write back, exceeding the cap. A Firestore
/// [runTransaction] guarantees that the read and conditional write are atomic:
/// if another write occurs between this read and write, Firestore retries the
/// transaction automatically, ensuring exactly [_maxSlots] succeed globally.
class RaidService {
  RaidService({required FirebaseFirestore firestore})
      : _firestore = firestore;

  final FirebaseFirestore _firestore;

  static const String _collection = 'events';
  static const String _docId = 'dragon_raid';
  static const String _slotsFilled = 'slots_filled';
  static const String _maxSlots = 'max_slots';

  /// Attempts to join the raid for [userId].
  ///
  /// Returns [true] if the slot was successfully claimed, [false] if the raid
  /// is already full or the transaction was aborted.
  ///
  /// WHY TRANSACTION: Wrapping the read-increment-write in a single transaction
  /// prevents the classic TOCTOU (time-of-check / time-of-use) race. Firestore
  /// will retry if a concurrent write invalidates the snapshot, guaranteeing
  /// the counter never exceeds [_maxSlots] even under a thundering-herd load.
  Future<bool> joinRaid({required String userId}) async {
    final DocumentReference<Map<String, dynamic>> raidRef =
        _firestore.collection(_collection).doc(_docId);

    try {
      final bool joined =
          await _firestore.runTransaction<bool>((Transaction tx) async {
        final DocumentSnapshot<Map<String, dynamic>> snapshot =
            await tx.get(raidRef);

        if (!snapshot.exists) {
          return false;
        }

        final Map<String, dynamic> data =
            snapshot.data() ?? <String, dynamic>{};
        final int filled = (data[_slotsFilled] as int?) ?? 0;
        final int max = (data[_maxSlots] as int?) ?? 0;

        if (filled >= max) {
          // Raid is full — abort gracefully without writing.
          return false;
        }

        // Slot available: atomically increment the counter.
        tx.update(raidRef, <String, Object>{
          _slotsFilled: FieldValue.increment(1),
        });

        return true;
      });

      return joined;
    } on FirebaseException {
      // Transaction failed (network error, contention exceeded retries, etc.)
      // Return false so the caller can show a graceful failure to the user.
      return false;
    }
  }
}