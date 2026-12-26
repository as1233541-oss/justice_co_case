// Generated sample data. Every household and visit in the app and in the tests
// comes from here: made-up names and addresses, and a fixed random seed, so the
// same call always returns the same data. No real people are involved.
import 'dart:math';

import '../models/household.dart';
import '../models/visit.dart';

class SampleData {
  static const _families = [
    'Khan', 'Ahmed', 'Malik', 'Hussain', 'Iqbal', 'Raza',
    'Shah', 'Butt', 'Chaudhry', 'Qureshi', 'Siddiqui', 'Baig',
  ];
  static const _streets = [
    'Garden Road', 'Canal View', 'Model Town', 'Cantt Road',
    'Gulgasht Colony', 'Shalimar Street',
  ];

  /// [count] households with ids h001, h002, ...
  static List<Household> households({
    int count = 20,
    int seed = 42,
    DateTime? updatedAt,
  }) {
    final random = Random(seed);
    final stamp = updatedAt ?? DateTime(2026, 12, 1, 8);
    return [
      for (var i = 1; i <= count; i++)
        Household(
          id: 'h${i.toString().padLeft(3, '0')}',
          name: '${_families[random.nextInt(_families.length)]} family',
          address:
              '${random.nextInt(90) + 10} ${_streets[random.nextInt(_streets.length)]}',
          updatedAt: stamp,
        ),
    ];
  }

  /// 0 to 4 visits per household: about one in four happens on the day of
  /// [now], the rest 1 to 30 days earlier; about 30% are not synced yet.
  static List<Visit> visits(
    List<Household> households, {
    required DateTime now,
    int seed = 7,
  }) {
    final random = Random(seed);
    final visits = <Visit>[];
    var number = 1;
    for (final household in households) {
      final count = random.nextInt(5);
      for (var i = 0; i < count; i++) {
        final today = random.nextInt(4) == 0;
        final daysAgo = today ? 0 : random.nextInt(30) + 1;
        final when = DateTime(
          now.year,
          now.month,
          now.day,
          8 + random.nextInt(10),
          random.nextInt(60),
        ).subtract(Duration(days: daysAgo));
        visits.add(Visit(
          id: 'v${number.toString().padLeft(4, '0')}',
          householdId: household.id,
          visitedAt: when,
          synced: random.nextInt(10) >= 3,
        ));
        number++;
      }
    }
    return visits;
  }
}
