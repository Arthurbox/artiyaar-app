import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/message_model.dart';

class ChatController extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Génère un ID de chat unique entre deux utilisateurs (trié par ordre alphabétique)
  String getChatId(String user1, String user2) {
    List<String> ids = [user1, user2];
    ids.sort();
    return ids.join('_');
  }

  /// Envoie un message
  Future<void> sendMessage(String senderId, String receiverId, String message) async {
    final chatId = getChatId(senderId, receiverId);
    final timestamp = DateTime.now();

    final messageModel = MessageModel(
      senderId: senderId,
      receiverId: receiverId,
      message: message,
      timestamp: timestamp,
    );

    // Ajouter le message dans la sous-collection 'messages' du chat
    await _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .add(messageModel.toMap());

    // Mettre à jour les métadonnées du chat pour la liste des conversations
    await _firestore.collection('chats').doc(chatId).set({
      'lastMessage': message,
      'lastTimestamp': timestamp.toIso8601String(),
      'lastSenderId': senderId,
      'users': [senderId, receiverId],
    }, SetOptions(merge: true));
  }

  /// Récupère les messages d'une conversation en temps réel
  Stream<List<MessageModel>> getMessages(String senderId, String receiverId) {
    final chatId = getChatId(senderId, receiverId);
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return MessageModel.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  /// Récupère la liste des conversations de l'utilisateur actuel
  Stream<List<Map<String, dynamic>>> getConversations(String currentUserId) {
    return _firestore
        .collection('chats')
        .where('users', arrayContains: currentUserId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }
}
