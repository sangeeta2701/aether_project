import 'package:cloud_firestore/cloud_firestore.dart';

class ChatService {
  ChatService({required FirebaseFirestore firestore})
      : _firestore = firestore;

  final FirebaseFirestore _firestore;

  static const String _collection = 'chat_messages';
  static const int _messageLimit = 50;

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