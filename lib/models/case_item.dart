// One row of the case list: a household plus a summary of its visits.
import 'household.dart';
import 'visit.dart';

class CaseItem {
  final Household household;
  final int visitCount;
  final DateTime? lastVisit;
  final int pendingSyncCount;
  final bool visitedToday;

  const CaseItem({
    required this.household,
    required this.visitCount,
    required this.lastVisit,
    required this.pendingSyncCount,
    required this.visitedToday,
  });

  factory CaseItem.from(Household household, List<Visit> visits, DateTime now) {
    DateTime? last;
    var pending = 0;
    var today = false;
    for (final visit in visits) {
      if (last == null || visit.visitedAt.isAfter(last)) last = visit.visitedAt;
      if (!visit.synced) pending++;
      final d = visit.visitedAt;
      if (d.year == now.year && d.month == now.month && d.day == now.day) {
        today = true;
      }
    }
    return CaseItem(
      household: household,
      visitCount: visits.length,
      lastVisit: last,
      pendingSyncCount: pending,
      visitedToday: today,
    );
  }
}
