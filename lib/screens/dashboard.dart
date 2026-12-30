// Supervisor dashboard screen. Numbers come from Riverpod (Hive-backed).
// The MediaQuery width (in dp) picks the layout:
//   <= 360 dp   small  : 1 card per row (stacked), compact sizes
//   361-720 dp  medium : 2 cards per row, the last card takes the full width
//   > 720 dp    large  : all 3 cards in one row, content capped at 1100 dp
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dashboard/stat_card.dart';
import '../providers/dashboard_stats_provider.dart';
import '../widgets/sync_status_widget.dart';
import '../l10n/app_strings.dart';
import 'case_list_screen.dart';
import 'sample_data_actions.dart';
import 'settings_screen.dart';

/// Sizes and spacing used for one screen-width range.
class _Metrics {
  final int cardsPerRow;
  final double pagePadding;
  final double gap;
  final double cardPadding;
  final double valueSize;
  final double titleSize;

  const _Metrics({
    required this.cardsPerRow,
    required this.pagePadding,
    required this.gap,
    required this.cardPadding,
    required this.valueSize,
    required this.titleSize,
  });
}

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  // Breakpoints in dp: small <= 360, medium 361-720, large > 720.
  static const double smallMaxWidth = 360;
  static const double mediumMaxWidth = 720;

  static const _Metrics _small = _Metrics(
    cardsPerRow: 1,
    pagePadding: 12,
    gap: 12,
    cardPadding: 14,
    valueSize: 28,
    titleSize: 20,
  );
  static const _Metrics _medium = _Metrics(
    cardsPerRow: 2,
    pagePadding: 20,
    gap: 16,
    cardPadding: 18,
    valueSize: 32,
    titleSize: 24,
  );
  static const _Metrics _large = _Metrics(
    cardsPerRow: 3,
    pagePadding: 32,
    gap: 20,
    cardPadding: 24,
    valueSize: 44,
    titleSize: 28,
  );

  _Metrics _metricsFor(double width) {
    if (width <= smallMaxWidth) return _small;
    if (width <= mediumMaxWidth) return _medium;
    return _large;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardStatsProvider);
    final s = AppStrings.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final m = _metricsFor(width);
    // Small screens use the icon-beside-text (Row) card; others use Column.
    final horizontalCard = width <= smallMaxWidth;

    Widget card(String label, int value, IconData icon, Color color, Color tint) {
      return StatCard(
        label: label,
        value: value,
        icon: icon,
        color: color,
        tint: tint,
        horizontal: horizontalCard,
        valueSize: m.valueSize,
        padding: m.cardPadding,
      );
    }

    final cards = <Widget>[
      card(s.totalHouseholds, stats.totalHouseholds, Icons.home_work_outlined,
          const Color(0xFF1565C0), const Color(0xFFE3EEFB)),
      card(s.visitsToday, stats.visitsToday, Icons.directions_walk,
          const Color(0xFF2E7D32), const Color(0xFFE5F3E6)),
      card(s.pendingSyncCard, stats.pendingSync, Icons.sync_problem_outlined,
          const Color(0xFFEF6C00), const Color(0xFFFFF0E0)),
    ];

    // One horizontal Flex per row of cards; each card is Expanded.
    Widget buildRow(List<Widget> rowCards) {
      if (rowCards.length == 1) return rowCards.first; // full width
      final children = <Widget>[];
      for (var i = 0; i < rowCards.length; i++) {
        if (i > 0) children.add(SizedBox(width: m.gap));
        children.add(Expanded(child: rowCards[i]));
      }
      // IntrinsicHeight keeps the cards in a row equally tall.
      return IntrinsicHeight(
        child: Flex(
          direction: Axis.horizontal,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
    }

    // Split the cards into rows of `cardsPerRow`, then stack the rows.
    final rows = <Widget>[];
    for (var i = 0; i < cards.length; i += m.cardsPerRow) {
      if (rows.isNotEmpty) rows.add(SizedBox(height: m.gap));
      rows.add(buildRow(cards.sublist(i, math.min(i + m.cardsPerRow, cards.length))));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(s.appTitle),
        actions: [
          IconButton(
            tooltip: s.caseListTooltip,
            icon: const Icon(Icons.list_alt),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CaseListScreen()),
            ),
          ),
          IconButton(
            tooltip: s.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Padding(
              padding: EdgeInsets.all(m.pagePadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.overview,
                    style: TextStyle(
                      fontSize: m.titleSize,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1C2733),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.sampleDataNote,
                    style: const TextStyle(fontSize: 14, color: Color(0xFF6B7785)),
                  ),
                  SizedBox(height: m.gap + 4),
                  Flex(
                    direction: Axis.vertical,
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: rows,
                  ),
                  SizedBox(height: m.gap + 4),
                  const SyncStatusWidget(),
                  SizedBox(height: m.gap + 4),
                  const SampleDataActions(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
