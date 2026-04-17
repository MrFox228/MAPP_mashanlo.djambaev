// lib/data/models/student_model.dart
class StudentModel {
  final int? id;
  final int groupId;
  final String firstName;
  final String lastName;
  final String middleName;
  final String studentId;
  final DateTime createdAt;

  StudentModel({
    this.id,
    required this.groupId,
    required this.firstName,
    required this.lastName,
    this.middleName = '',
    required this.studentId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get fullName => '$lastName $firstName${middleName.isNotEmpty ? ' $middleName' : ''}';
  String get initials {
    final f = firstName.isNotEmpty ? firstName[0] : '';
    final l = lastName.isNotEmpty ? lastName[0] : '';
    return '$l$f'.toUpperCase();
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'group_id': groupId,
        'first_name': firstName,
        'last_name': lastName,
        'middle_name': middleName,
        'student_id': studentId,
        'created_at': createdAt.toIso8601String(),
      };

  factory StudentModel.fromMap(Map<String, dynamic> map) => StudentModel(
        id: map['id'],
        groupId: map['group_id'],
        firstName: map['first_name'],
        lastName: map['last_name'],
        middleName: map['middle_name'] ?? '',
        studentId: map['student_id'],
        createdAt: DateTime.parse(map['created_at']),
      );

  StudentModel copyWith({
    int? id,
    int? groupId,
    String? firstName,
    String? lastName,
    String? middleName,
    String? studentId,
  }) =>
      StudentModel(
        id: id ?? this.id,
        groupId: groupId ?? this.groupId,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        middleName: middleName ?? this.middleName,
        studentId: studentId ?? this.studentId,
        createdAt: createdAt,
      );
}
