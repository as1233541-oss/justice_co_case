// Supervisor dashboard. MediaQuery picks the layout:
//   phone   (< 600 px)    cards stacked vertically (Flex vertical)
//   tablet  (600-1023 px) three cards side by side (Flex horizontal)
//   desktop (>= 1024 px)  same row, larger spacing/text, content capped at 1100 px
import 'package:flutter/material.dart';

import 'dashboard_stats.dart';
import 'stat_card.dart';

class DashboardPage extends StatelessWidget {
  final DashboardStats stats;

  const DashboardPage({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = width < 600;
    final isDesktop = width >= 1024;

    final pagePadding = isCompact ? 16.0 : (isDesktop ? 32.0 : 24.0);
    final gap = isCompact ? 12.0 : 20.0;
    final cardPadding = isCompact ? 16.0 : 24.0;
    final valueSize = isCompact ? 32.0 : (isDesktop ? 44.0 : 36.0);
    final titleSize = isCompact ? 22.0 : 28.0;
    final axis = isCompact ? Axis.vertical : Axis.horizontal;

    Widget card(String label, int value, IconData icon, Color color, Color tint) {
      return StatCard(
        label: label,
        value: value,
        icon: icon,
        color: color,
        tint: tint,
        horizontal: isCompact,
        valueSize: valueSize,
        padding: cardPadding,
      );
    }

    final cards = <Widget>[
      card('Total Households', stats.totalHouseholds, Icons.home_work_outlined,
          const Color(0xFF1565C0), const Color(0xFFE3EEFB)),
      card('Visits Today', stats.visitsToday, Icons.directions_walk,
          const Color(0xFF2E7D32), const Color(0xFFE5F3E6)),
      card('Pending Sync', stats.pendingSync, Icons.sync_problem_outlined,
          const Color(0xFFEF6C00), const Color(0xFFFFF0E0)),
    ];

    // Flex children: spacing between cards, and Expanded when side by side.
    final flexChildren = <Widget>[];
    for (var i = 0; i < cards.length; i++) {
      if (i > 0) {
        flexChildren.add(axis == Axis.vertical
            ? SizedBox(height: gap)
            : SizedBox(width: gap));
      }
      flexChildren.add(
        axis == Axis.horizontal ? Expanded(child: cards[i]) : cards[i],
      );
    }

    final cardsFlex = Flex(
      direction: axis,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: flexChildren,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Supervisor Dashboard')),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Padding(
              padding: EdgeInsets.all(pagePadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Overview',
                    style: TextStyle(
                      fontSize: titleSize,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1C2733),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Showing sample data',
                    style: TextStyle(fontSize: 14, color: Color(0xFF6B7785)),
                  ),
                  SizedBox(height: gap + 4),
                  // IntrinsicHeight keeps the side-by-side cards equally tall.
                  isCompact ? cardsFlex : IntrinsicHeight(child: cardsFlex),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
