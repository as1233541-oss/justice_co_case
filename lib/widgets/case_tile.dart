// One row of the case list. Pure display: the screen passes in the data and
// what to do on tap.
import 'package:flutter/material.dart';

import '../models/case_item.dart';
import '../l10n/app_strings.dart';

class CaseTile extends StatelessWidget {
  final CaseItem item;
  final bool selected;
  final VoidCallback onTap;

  const CaseTile({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      color: selected ? const Color(0xFFE3EEFB) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? const Color(0xFF1565C0) : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.household.name,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(
                item.household.address,
                style: const TextStyle(fontSize: 13, color: Color(0xFF6B7785)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  _Pill(
                    s.visitsCount(item.visitCount),
                    const Color(0xFF495057),
                    const Color(0xFFE9ECEF),
                  ),
                  if (item.lastVisit != null)
                    _Pill(
                      s.lastVisit(s.formatDateTime(item.lastVisit!)),
                      const Color(0xFF495057),
                      const Color(0xFFE9ECEF),
                    ),
                  if (item.visitedToday)
                    _Pill(
                      s.filterVisitedToday,
                      const Color(0xFF2E7D32),
                      const Color(0xFFE5F3E6),
                    ),
                  if (item.pendingSyncCount > 0)
                    _Pill(
                      s.pendingSyncCount(item.pendingSyncCount),
                      const Color(0xFFEF6C00),
                      const Color(0xFFFFF0E0),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color color;
  final Color background;

  const _Pill(this.text, this.color, this.background);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
