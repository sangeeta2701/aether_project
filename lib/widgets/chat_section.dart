import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ChatSection extends StatelessWidget {
  const ChatSection({super.key, 
    required this.chatStream,
    required this.scrollController,
    required this.chatController,
    required this.onSend,
  });

  final Stream<QuerySnapshot<Map<String, dynamic>>>? chatStream;
  final ScrollController scrollController;
  final TextEditingController chatController;
  final VoidCallback onSend;

  @override
  Widget build(final BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111118),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2D2D3A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Text(
              'ENGAGEMENT CHAT',
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 3,
                color: Color(0xFF7C3AED),
              ),
            ),
          ),
          const Divider(color: Color(0xFF2D2D3A), height: 1),
          Expanded(
            child: chatStream == null
                ? const Center(child: CircularProgressIndicator())
                : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: chatStream,
                    builder: (
                      final BuildContext ctx,
                      final AsyncSnapshot<
                              QuerySnapshot<Map<String, dynamic>>>
                          snapshot,
                    ) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }
                      final List<
                              QueryDocumentSnapshot<Map<String, dynamic>>>
                          docs = snapshot.data?.docs ??
                              <QueryDocumentSnapshot<
                                  Map<String, dynamic>>>[];
                      if (docs.isEmpty) {
                        return const Center(
                          child: Text(
                            'No messages yet. Say hi!',
                            style: TextStyle(color: Colors.white38),
                          ),
                        );
                      }
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (scrollController.hasClients) {
                          scrollController.animateTo(
                            scrollController.position.maxScrollExtent,
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOut,
                          );
                        }
                      });
                      return ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.all(8),
                        itemCount: docs.length,
                        itemBuilder: (
                          final BuildContext ctx2,
                          final int index,
                        ) {
                          final Map<String, dynamic> data =
                              docs[index].data();
                          final String name =
                              (data['displayName'] as String?) ?? 'Hero';
                          final String text =
                              (data['text'] as String?) ?? '';
                          return Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: 3),
                            child: RichText(
                              text: TextSpan(
                                children: <TextSpan>[
                                  TextSpan(
                                    text: '$name: ',
                                    style: const TextStyle(
                                      color: Color(0xFF06B6D4),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  TextSpan(
                                    text: text,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
          const Divider(color: Color(0xFF2D2D3A), height: 1),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: chatController,
                    style:
                        const TextStyle(color: Colors.white, fontSize: 13),
                    onTap: () {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (scrollController.hasClients) {
                          scrollController.animateTo(
                            scrollController.position.maxScrollExtent,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          );
                        }
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Say something brave...',
                      hintStyle:
                          const TextStyle(color: Colors.white38),
                      filled: true,
                      fillColor: const Color(0xFF0A0A0F),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => onSend(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: onSend,
                  icon: const Icon(Icons.send_rounded),
                  color: const Color(0xFF7C3AED),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF1E1E2E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}