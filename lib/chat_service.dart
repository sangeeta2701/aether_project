import 'package:cloud_firestore/cloud_firestore.dart';

/// Manages the engagement chat with cost-conscious Firestore queries.
///
/// WHY LIMIT(50): Listening to an unbounded collection for 10,000 concurrent
/// users would trigger a document-read charge for every message on every client
/// reconnect and snapshot. By paginating to the latest [_messageLimit] messages
/// we cap the per-snapshot read cost to a known constant regardless of total
/// message history, keeping the Firebase bill predictable at scale.
class ChatService {
  ChatService({required FirebaseFirestore firestore})
      : _firestore = firestore;

  final FirebaseFirestore _firestore;

  static const String _collection = 'chat_messages';
  static const int _messageLimit = 50;

  /// Returns a stream of the [_messageLimit] most recent chat messages,
  /// ordered oldest-first for display in a chat list.
  ///
  /// WHY BOUNDED QUERY: Fetching only the tail of the collection (via
  /// orderBy + limitToLast) means Firestore sends at most [_messageLimit]
  /// document reads per snapshot per client, regardless of total history size.
  Stream<QuerySnapshot<Map<String, dynamic>>> latestMessagesStream() {
    return _firestore
        .collection(_collection)
        .orderBy('createdAt')
        .limitToLast(_messageLimit)
        .snapshots();
  }

  /// Writes a new chat message to Firestore.
  Future<void> sendMessage({
    required String userId,
    required String displayName,
    required String text,
  }) async {
    await _firestore.collection(_collection).add(<String, Object>{
      'userId': userId,
      'displayName': displayName,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}