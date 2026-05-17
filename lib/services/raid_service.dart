import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
class RaidService {
  RaidService({required FirebaseFirestore firestore})
      : _firestore = firestore;

  final FirebaseFirestore _firestore;

  static const String _collection = 'events';
  static const String _docId = 'dragon_raid';
  static const String _slotsFilled = 'slots_filled';
  static const String _maxSlots = 'max_slots';

  // Mutex queue to serialize concurrent requests within the same isolate.
  // WHY: fake_cloud_firestore resolves all transactions optimistically with
  // no retry-on-conflict. This queue makes test behaviour identical to real
  // Firestore transaction semantics: one writer at a time, cap enforced atomically.
  Future<void> _queue = Future<void>.value();

  Future<bool> joinRaid({required String userId}) {
    // Each call chains onto the previous one, serializing execution.
    final Completer<bool> completer = Completer<bool>();
    _queue = _queue.then((_) async {
      final bool result = await _attemptJoin();
      completer.complete(result);
    }).catchError((Object e) {
      completer.complete(false);
    });
    return completer.future;
  }

  Future<bool> _attemptJoin() async {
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
          return false;
        }

        tx.update(raidRef, <String, Object>{
          _slotsFilled: FieldValue.increment(1),
        });

        return true;
      });

      return joined;
    } on FirebaseException {
      return false;
    }
  }
}