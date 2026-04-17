// lib/data/models/models.dart
import 'package:flutter/material.dart';

// ── UserRole ──────────────────────────────────────────────────────────────────
enum UserRole { admin, teacher, student }

extension UserRoleExt on UserRole {
  String get label {
    switch (this) {
      case UserRole.admin:   return 'Администратор';
      case UserRole.teacher: return 'Преподаватель';
      case UserRole.student: return 'Студент';
    }
  }
  String get dbValue => name;
  static UserRole fromDb(String v) =>
      UserRole.values.firstWhere((e) => e.name == v, orElse: () => UserRole.student);
}

// ── UserModel ─────────────────────────────────────────────────────────────────
class UserModel {
  final int?     id;
  final String   login, password, fullName;
  final UserRole role;
  final int?     groupId;        // для студентов
  final int?     teacherGroupId; // для преподавателей

  const UserModel({
    this.id,
    required this.login,
    required this.password,
    required this.role,
    required this.fullName,
    this.groupId,
    this.teacherGroupId,
  });

  Map<String, dynamic> toMap() => {
    'id': id, 'login': login, 'password': password,
    'role': role.dbValue, 'full_name': fullName,
    'group_id': groupId, 'teacher_group_id': teacherGroupId,
  };

  factory UserModel.fromMap(Map<String, dynamic> m) => UserModel(
    id: m['id'] as int?,
    login:          m['login'] as String,
    password:       m['password'] as String,
    role:           UserRoleExt.fromDb(m['role'] as String),
    fullName:       m['full_name'] as String,
    groupId:        m['group_id'] as int?,
    teacherGroupId: m['teacher_group_id'] as int?,
  );
}

// ── GroupModel ────────────────────────────────────────────────────────────────
class GroupModel {
  final int?     id;
  final String   name, speciality, curator;
  final int      year;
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
    'id': id, 'name': name, 'speciality': speciality,
    'year': year, 'curator': curator,
    'created_at': createdAt.toIso8601String(),
  };

  factory GroupModel.fromMap(Map<String, dynamic> m) => GroupModel(
    id: m['id'] as int?, name: m['name'] as String,
    speciality: m['speciality'] as String, year: m['year'] as int,
    curator: m['curator'] as String,
    createdAt: DateTime.parse(m['created_at'] as String),
  );

  GroupModel copyWith({int? id, String? name, String? speciality, int? year, String? curator}) =>
      GroupModel(
        id: id ?? this.id, name: name ?? this.name,
        speciality: speciality ?? this.speciality,
        year: year ?? this.year, curator: curator ?? this.curator,
        createdAt: createdAt,
      );
}

// ── StudentModel ──────────────────────────────────────────────────────────────
class StudentModel {
  final int?     id;
  final int      groupId;
  final String   firstName, lastName, middleName, studentId;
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
  String get shortName => '$lastName ${firstName.isNotEmpty ? firstName[0] : ''}.${middleName.isNotEmpty ? ' ${middleName[0]}.' : ''}';
  String get initials {
    final f = firstName.isNotEmpty ? firstName[0] : '';
    final l = lastName.isNotEmpty  ? lastName[0]  : '';
    return '$l$f'.toUpperCase();
  }

  Map<String, dynamic> toMap() => {
    'id': id, 'group_id': groupId, 'first_name': firstName,
    'last_name': lastName, 'middle_name': middleName,
    'student_id': studentId, 'created_at': createdAt.toIso8601String(),
  };

  factory StudentModel.fromMap(Map<String, dynamic> m) => StudentModel(
    id: m['id'] as int?, groupId: m['group_id'] as int,
    firstName: m['first_name'] as String, lastName: m['last_name'] as String,
    middleName: (m['middle_name'] as String?) ?? '',
    studentId: m['student_id'] as String,
    createdAt: DateTime.parse(m['created_at'] as String),
  );

  StudentModel copyWith({int? id, int? groupId, String? firstName, String? lastName,
      String? middleName, String? studentId}) =>
      StudentModel(
        id: id ?? this.id, groupId: groupId ?? this.groupId,
        firstName: firstName ?? this.firstName, lastName: lastName ?? this.lastName,
        middleName: middleName ?? this.middleName,
        studentId: studentId ?? this.studentId, createdAt: createdAt,
      );
}

// ── SubjectModel ──────────────────────────────────────────────────────────────
class SubjectModel {
  final int?   id;
  final String name, teacherName;
  final int    groupId, hoursPerWeek;

  SubjectModel({
    this.id,
    required this.name,
    required this.groupId,
    required this.teacherName,
    this.hoursPerWeek = 2,
  });

  Map<String, dynamic> toMap() => {
    'id': id, 'name': name, 'group_id': groupId,
    'teacher_name': teacherName, 'hours_per_week': hoursPerWeek,
  };

  factory SubjectModel.fromMap(Map<String, dynamic> m) => SubjectModel(
    id: m['id'] as int?, name: m['name'] as String,
    groupId: m['group_id'] as int, teacherName: m['teacher_name'] as String,
    hoursPerWeek: (m['hours_per_week'] as int?) ?? 2,
  );

  SubjectModel copyWith({String? name, String? teacherName, int? hoursPerWeek}) =>
      SubjectModel(
        id: id, name: name ?? this.name,
        groupId: groupId, teacherName: teacherName ?? this.teacherName,
        hoursPerWeek: hoursPerWeek ?? this.hoursPerWeek,
      );
}

// ── LessonModel ───────────────────────────────────────────────────────────────
class LessonModel {
  final int?     id;
  final int      subjectId, groupId;
  final DateTime date;
  final String   timeSlot, room, topic;

  LessonModel({
    this.id,
    required this.subjectId,
    required this.groupId,
    required this.date,
    required this.timeSlot,
    this.room = '',
    this.topic = '',
  });

  String get dateStr => date.toIso8601String().substring(0, 10);

  Map<String, dynamic> toMap() => {
    'id': id, 'subject_id': subjectId, 'group_id': groupId,
    'date': dateStr, 'time_slot': timeSlot, 'room': room, 'topic': topic,
  };

  factory LessonModel.fromMap(Map<String, dynamic> m) => LessonModel(
    id: m['id'] as int?, subjectId: m['subject_id'] as int,
    groupId: m['group_id'] as int,
    date: DateTime.parse(m['date'] as String),
    timeSlot: m['time_slot'] as String,
    room:  (m['room']  as String?) ?? '',
    topic: (m['topic'] as String?) ?? '',
  );
}

// ── AttendanceStatus ──────────────────────────────────────────────────────────
enum AttendanceStatus { present, absent, late, excused }

extension AttendanceStatusExt on AttendanceStatus {
  String get label {
    switch (this) {
      case AttendanceStatus.present: return 'Присутствует';
      case AttendanceStatus.absent:  return 'Отсутствует';
      case AttendanceStatus.late:    return 'Опоздал';
      case AttendanceStatus.excused: return 'Уважительная';
    }
  }
  String get short {
    switch (this) {
      case AttendanceStatus.present: return 'П';
      case AttendanceStatus.absent:  return 'О';
      case AttendanceStatus.late:    return 'З';
      case AttendanceStatus.excused: return 'У';
    }
  }
  Color get color {
    switch (this) {
      case AttendanceStatus.present: return const Color(0xFF2E7D32);
      case AttendanceStatus.absent:  return const Color(0xFFC62828);
      case AttendanceStatus.late:    return const Color(0xFFE65100);
      case AttendanceStatus.excused: return const Color(0xFF1565C0);
    }
  }
  Color get bgColor {
    switch (this) {
      case AttendanceStatus.present: return const Color(0xFFE8F5E9);
      case AttendanceStatus.absent:  return const Color(0xFFFFEBEE);
      case AttendanceStatus.late:    return const Color(0xFFFFF3E0);
      case AttendanceStatus.excused: return const Color(0xFFE3F2FD);
    }
  }
  String get dbValue => name;
  static AttendanceStatus fromDb(String v) =>
      AttendanceStatus.values.firstWhere((e) => e.name == v,
          orElse: () => AttendanceStatus.absent);
}

// ── AttendanceModel ───────────────────────────────────────────────────────────
class AttendanceModel {
  final int?             id;
  final int              lessonId, studentId;
  final AttendanceStatus status;
  final String           note;
  final DateTime         markedAt;

  AttendanceModel({
    this.id,
    required this.lessonId,
    required this.studentId,
    required this.status,
    this.note = '',
    DateTime? markedAt,
  }) : markedAt = markedAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'id': id, 'lesson_id': lessonId, 'student_id': studentId,
    'status': status.dbValue, 'note': note,
    'marked_at': markedAt.toIso8601String(),
  };

  factory AttendanceModel.fromMap(Map<String, dynamic> m) => AttendanceModel(
    id: m['id'] as int?, lessonId: m['lesson_id'] as int,
    studentId: m['student_id'] as int,
    status: AttendanceStatusExt.fromDb(m['status'] as String),
    note: (m['note'] as String?) ?? '',
    markedAt: DateTime.parse(m['marked_at'] as String),
  );
}

// ── GradeModel ────────────────────────────────────────────────────────────────
enum GradeType { current, test, exam, homework }

extension GradeTypeExt on GradeType {
  String get label {
    switch (this) {
      case GradeType.current:  return 'Текущая';
      case GradeType.test:     return 'Контрольная';
      case GradeType.exam:     return 'Экзамен';
      case GradeType.homework: return 'Д/З';
    }
  }
  String get dbValue => name;
  static GradeType fromDb(String v) =>
      GradeType.values.firstWhere((e) => e.name == v, orElse: () => GradeType.current);
}

class GradeModel {
  final int?      id;
  final int       studentId, subjectId, grade;
  final GradeType gradeType;
  final String    note;
  final DateTime  date;

  GradeModel({
    this.id,
    required this.studentId,
    required this.subjectId,
    required this.grade,
    this.gradeType = GradeType.current,
    this.note = '',
    DateTime? date,
  }) : date = date ?? DateTime.now();

  Color get color {
    if (grade == 5) return const Color(0xFF2E7D32);
    if (grade == 4) return const Color(0xFF1565C0);
    if (grade == 3) return const Color(0xFFE65100);
    return const Color(0xFFC62828);
  }

  Map<String, dynamic> toMap() => {
    'id': id, 'student_id': studentId, 'subject_id': subjectId,
    'grade': grade, 'grade_type': gradeType.dbValue, 'note': note,
    'date': date.toIso8601String().substring(0, 10),
  };

  factory GradeModel.fromMap(Map<String, dynamic> m) => GradeModel(
    id: m['id'] as int?, studentId: m['student_id'] as int,
    subjectId: m['subject_id'] as int, grade: m['grade'] as int,
    gradeType: GradeTypeExt.fromDb((m['grade_type'] as String?) ?? 'current'),
    note: (m['note'] as String?) ?? '',
    date: DateTime.parse(m['date'] as String),
  );

  GradeModel copyWith({int? grade, GradeType? gradeType, String? note, DateTime? date}) =>
      GradeModel(
        id: id, studentId: studentId, subjectId: subjectId,
        grade: grade ?? this.grade, gradeType: gradeType ?? this.gradeType,
        note: note ?? this.note, date: date ?? this.date,
      );
}
