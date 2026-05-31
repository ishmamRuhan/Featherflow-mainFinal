import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseChatService {
  static final _fs = FirebaseFirestore.instance;

  static Stream<List<Map<String, dynamic>>> streamMessages(String convId) {
    return _fs
        .collection('chat_messages/$convId/messages')
        .orderBy('created_at')
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => <String, dynamic>{'id': d.id, ...d.data()}).toList());
  }

  static Future<DocumentReference<Map<String, dynamic>>> sendMessage(
    String convId,
    String senderId,
    String role,
    String content,
  ) {
    return _fs.collection('chat_messages/$convId/messages').add({
      'sender_id': senderId,
      'role': role,
      'content': content,
      'created_at': FieldValue.serverTimestamp(),
    });
  }
}
