import 'dart:async';

import 'package:aether_project/services/chat_service.dart';
import 'package:aether_project/services/raid_service.dart';
import 'package:aether_project/widgets/chat_section.dart';
import 'package:aether_project/widgets/countdown_card.dart';
import 'package:aether_project/widgets/raid_card.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter/material.dart';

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
          ? '🥳 You joined the raid!'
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
      resizeToAvoidBottomInset: false,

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

                  //Countdown card: timer section
                  CountdownCard(formattedTime: _formatDuration(_remaining)),
                  const SizedBox(height: 12),

                  //Raid Card: Join raid section
                  RaidCard(
                    slotsFilled: _slotsFilled,
                    maxSlots: _maxSlots,
                    isJoining: _isJoining,
                    joinMessage: MediaQuery.of(context).viewInsets.bottom > 0
                        ? null // hide message when keyboard is open
                        : _joinMessage,
                    onJoin: _handleJoinRaid,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            // Chat Section
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  MediaQuery.of(context).viewInsets.bottom + 8,
                ),
                child: ChatSection(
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
