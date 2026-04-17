// lib/data/models/group_model.dart
class GroupModel {
  final int? id;
  final String name;
  final String speciality;
  final int year;
  final String curator;
  final DateTime createdAt;

  GroupModel({
    this.id,
    required this.name,
    required this.speciality,
    required this.year,
    required this.curator,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'speciality': speciality,
        'year': year,
        'curator': curator,
        'created_at': createdAt.toIso8601String(),
      };

  factory GroupModel.fromMap(Map<String, dynamic> map) => GroupModel(
        id: map['id'],
        name: map['name'],
        speciality: map['speciality'],
        year: map['year'],
        curator: map['curator'],
        createdAt: DateTime.parse(map['created_at']),
      );

  GroupModel copyWith({
    int? id,
    String? name,
    String? speciality,
    int? year,
    String? curator,
  }) =>
      GroupModel(
        id: id ?? this.id,
        name: name ?? this.name,
        speciality: speciality ?? this.speciality,
        year: year ?? this.year,
        curator: curator ?? this.curator,
        createdAt: createdAt,
      );
}
