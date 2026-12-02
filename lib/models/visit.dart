// A visit to a household. `synced` is false until it reaches the server,
// so unsynced visits are the dashboard's "pending sync" count.
class Visit {
  final String id;
  final String householdId;
  final DateTime visitedAt;
  final bool synced;

  const Visit({
    required this.id,
    required this.householdId,
    required this.visitedAt,
    required this.synced,
  });

  Visit copyWith({bool? synced}) => Visit(
        id: id,
        householdId: householdId,
        visitedAt: visitedAt,
        synced: synced ?? this.synced,
      );

  factory Visit.fromJson(Map<String, dynamic> json) => Visit(
        id: json['id'] as String,
        householdId: json['householdId'] as String,
        visitedAt: DateTime.parse(json['visitedAt'] as String),
        synced: json['synced'] as bool,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'householdId': householdId,
        'visitedAt': visitedAt.toIso8601String(),
        'synced': synced,
      };
}
