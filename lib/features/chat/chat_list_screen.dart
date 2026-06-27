import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../../models/user_data.dart';
import '../../services/user_service.dart';
import 'chat_controller.dart';
import 'chat_detail_screen.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1A6B3C);
    
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Mes Messages'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: primaryColor,
        elevation: 0,
      ),
      body: const ChatListContent(),
    );
  }
}

class ChatListContent extends StatelessWidget {
  const ChatListContent({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final chatController = Provider.of<ChatController>(context);
    final userService = UserService();
    const primaryColor = Color(0xFF1A6B3C);

    if (user == null) {
      return const Center(child: Text('Veuillez vous connecter.'));
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: chatController.getConversations(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final conversations = snapshot.data ?? [];

        if (conversations.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.chat_outlined, size: 64, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(
                  'Aucune conversation en cours.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: conversations.length,
          itemBuilder: (context, index) {
            final conv = conversations[index];
            final userIds = List<String>.from(conv['users']);
            final otherUserId = userIds.firstWhere((id) => id != user.uid);

            return FutureBuilder<UserData?>(
              future: userService.getUserData(otherUserId),
              builder: (context, userSnapshot) {
                final otherUser = userSnapshot.data;
                final otherUserName = otherUser?.name ?? 'Chargement...';
                final lastMessage = conv['lastMessage'] ?? '';
                final lastTimestamp = conv['lastTimestamp'] != null 
                    ? DateTime.parse(conv['lastTimestamp']) 
                    : null;

                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      radius: 28,
                      backgroundColor: primaryColor.withOpacity(0.1),
                      backgroundImage: (otherUser?.photoURL != null && otherUser!.photoURL!.isNotEmpty)
                          ? (otherUser.photoURL!.startsWith('http') 
                              ? NetworkImage(otherUser.photoURL!) 
                              : MemoryImage(base64Decode(otherUser.photoURL!)) as ImageProvider)
                          : null,
                      child: (otherUser?.photoURL == null || otherUser!.photoURL!.isEmpty)
                          ? Text(
                              otherUserName.substring(0, 1).toUpperCase(),
                              style: const TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 20),
                            )
                          : null,
                    ),
                    title: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            otherUserName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (lastTimestamp != null)
                          Text(
                            "${lastTimestamp.hour}:${lastTimestamp.minute.toString().padLeft(2, '0')}",
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                          ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatDetailScreen(
                            otherUserId: otherUserId,
                            otherUserName: otherUserName,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
