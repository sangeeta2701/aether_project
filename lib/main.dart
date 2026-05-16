import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'raid_service.dart';
import 'chat_service.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const AetherApp());
}

class AetherApp extends StatelessWidget {
  const AetherApp({super.key});

  @override
  Widget build(final BuildContext context) {
    return MaterialApp(
      title: 'Project Aether',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A0F),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF7C3AED),
          secondary: Color(0xFF06B6D4),
          surface: Color(0xFF111118),
        ),
      ),
      home: const WorldEventScreen(),
    );
  }
}

class WorldEventScreen extends StatefulWidget {
  const WorldEventScreen({super.key});

  @override
  State<WorldEventScreen> createState() => _WorldEventScreenState();
}

class _WorldEventScreenState extends State<WorldEventScreen> {
  final RaidService _raidService = RaidService(
    firestore: FirebaseFirestore.instance,
  );
  final ChatService _chatService = ChatService(
    firestore: FirebaseFirestore.instance,
  );

  static const Duration _bossDuration = Duration(hours: 1);
  late Duration _remaining;
  Timer? _ticker;

  int _slotsFilled = 0;
  static const int _maxSlots = 15;
  bool _isJoining = false;
  String? _joinMessage;

  final TextEditingController _chatController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Stream<QuerySnapshot<Map<String, dynamic>>>? _chatStream;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _raidSubscription;

  @override
  void initState() {
    super.initState();
    _remaining = _bossDuration;
    _startCountdown();
    _listenToRaidSlots();
    _chatStream = _chatService.latestMessagesStream();
  }

  void _startCountdown() {
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      setState(() {
        if (_remaining.inMilliseconds > 0) {
          _remaining -= const Duration(milliseconds: 100);
        } else {
          _remaining = Duration.zero;
          _ticker?.cancel();
        }
      });
    });
  }

  void _listenToRaidSlots() {
    _raidSubscription = FirebaseFirestore.instance
        .collection('events')
        .doc('dragon_raid')
        .snapshots()
        .listen((final DocumentSnapshot<Map<String, dynamic>> snap) {
      if (!mounted) return;
      final Map<String, dynamic>? data = snap.data();
      if (data != null) {
        setState(() {
          _slotsFilled = (data['slots_filled'] as int?) ?? 0;
        });
      }
    });
  }

  Future<void> _handleJoinRaid() async {
    if (_isJoining) return;
    setState(() {
      _isJoining = true;
      _joinMessage = null;
    });

    final String userId = 'user_${DateTime.now().microsecondsSinceEpoch}';
    final bool success = await _raidService.joinRaid(userId: userId);

    if (!mounted) return;
    setState(() {
      _isJoining = false;
      _joinMessage = success
          ? '⚔️ You joined the raid!'
          : '❌ Raid is full. Try the next event.';
    });
  }

  Future<void> _sendMessage() async {
    final String text = _chatController.text.trim();
    if (text.isEmpty) return;
    _chatController.clear();
    await _chatService.sendMessage(
      userId: 'player_anon',
      displayName: 'Anonymous Hero',
      text: text,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatDuration(final Duration d) {
    final int h = d.inHours;
    final int m = d.inMinutes.remainder(60);
    final int s = d.inSeconds.remainder(60);
    final int ms = d.inMilliseconds.remainder(1000) ~/ 100;
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')}.'
        '$ms';
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _raidSubscription?.cancel();
    _chatController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(final BuildContext context) {
    return Scaffold(
      // Let Flutter handle keyboard resizing natively
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Top cards — fixed, never scroll
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Text(
                    'WORLD EVENT',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 4,
                      color: Color(0xFF7C3AED),
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Dragon Raid',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  _CountdownCard(formattedTime: _formatDuration(_remaining)),
                  const SizedBox(height: 12),
                  _RaidCard(
                    slotsFilled: _slotsFilled,
                    maxSlots: _maxSlots,
                    isJoining: _isJoining,
                    joinMessage: _joinMessage,
                    onJoin: _handleJoinRaid,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            // Chat — takes ALL remaining space after keyboard shrinks the column
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: _ChatSection(
                  chatStream: _chatStream,
                  scrollController: _scrollController,
                  chatController: _chatController,
                  onSend: _sendMessage,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountdownCard extends StatelessWidget {
  const _CountdownCard({required this.formattedTime});

  final String formattedTime;

  @override
  Widget build(final BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF111118),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF7C3AED), width: 1),
      ),
      child: Column(
        children: <Widget>[
          const Text(
            'BOSS SPAWNS IN',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 3,
              color: Color(0xFF7C3AED),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formattedTime,
            style: const TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _RaidCard extends StatelessWidget {
  const _RaidCard({
    required this.slotsFilled,
    required this.maxSlots,
    required this.isJoining,
    required this.joinMessage,
    required this.onJoin,
  });

  final int slotsFilled;
  final int maxSlots;
  final bool isJoining;
  final String? joinMessage;
  final VoidCallback onJoin;

  @override
  Widget build(final BuildContext context) {
    final bool isFull = slotsFilled >= maxSlots;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF111118),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF06B6D4), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              const Text(
                'GEO-RAID SLOTS',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 3,
                  color: Color(0xFF06B6D4),
                ),
              ),
              Text(
                '$slotsFilled / $maxSlots',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: maxSlots > 0 ? slotsFilled / maxSlots : 0,
            backgroundColor: const Color(0xFF2D2D3A),
            color: isFull ? Colors.redAccent : const Color(0xFF06B6D4),
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: isFull || isJoining ? null : onJoin,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              disabledBackgroundColor: const Color(0xFF2D2D3A),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: isJoining
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    isFull ? 'RAID FULL' : 'JOIN RAID',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: Colors.white,
                    ),
                  ),
          ),
          if (joinMessage != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              joinMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: joinMessage!.startsWith('⚔️')
                    ? Colors.greenAccent
                    : Colors.redAccent,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChatSection extends StatelessWidget {
  const _ChatSection({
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