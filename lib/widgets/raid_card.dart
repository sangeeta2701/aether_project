import 'package:flutter/material.dart';

class RaidCard extends StatelessWidget {
  const RaidCard({super.key, 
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
                color: joinMessage!.startsWith('🥳')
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