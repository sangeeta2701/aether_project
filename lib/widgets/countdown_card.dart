import 'package:flutter/material.dart';

class CountdownCard extends StatelessWidget {
  const CountdownCard({super.key, required this.formattedTime});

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