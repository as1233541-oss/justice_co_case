// A household visited by field workers. Stored in Hive as JSON.
// `updatedAt` is the time of the last edit; the conflict rule compares it when
// the same household was edited on two devices. Older saved data has no
// updatedAt, which counts as "very old".
class Household {
  final String id;
  final String name;
  final String address;
  final DateTime? updatedAt;

  const Household({
    required this.id,
    required this.name,
    required this.address,
    this.updatedAt,
  });

  /// The time used for comparing versions (the oldest possible if unknown).
  DateTime get editedAt =>
      updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  /// Same name and address (the timestamp does not matter).
  bool sameContentAs(Household other) =>
      name == other.name && address == other.address;

  Household copyWith({String? name, String? address, DateTime? updatedAt}) =>
      Household(
        id: id,
        name: name ?? this.name,
        address: address ?? this.address,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory Household.fromJson(Map<String, dynamic> json) => Household(
        id: json['id'] as String,
        name: json['name'] as String,
        address: json['address'] as String,
        updatedAt: json['updatedAt'] == null
            ? null
            : DateTime.parse(json['updatedAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'address': address,
        'updatedAt': updatedAt?.toIso8601String(),
      };
}
