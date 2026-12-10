// Small pill: "Pending sync" (orange) or "Synced" (green).
import 'package:flutter/material.dart';

class SyncBadge extends StatelessWidget {
  final bool synced;

  const SyncBadge({super.key, required this.synced});

  @override
  Widget build(BuildContext context) {
    final color = synced ? const Color(0xFF2E7D32) : const Color(0xFFEF6C00);
    final background =
        synced ? const Color(0xFFE5F3E6) : const Color(0xFFFFF0E0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(synced ? Icons.check_circle_outline : Icons.schedule,
              size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            synced ? 'Synced' : 'Pending sync',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}
