// lib/data/dao/dao.dart
import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

// ── helpers ───────────────────────────────────────────────────────────────────
Future<Database> get _db async => DatabaseHelper.instance.database;

// ── UserDao ───────────────────────────────────────────────────────────────────
class UserDao {
  Future<UserModel?> login(String login, String password) async {
    final db = await _db;
    final r = await db.query('users',
        where: 'login = ? AND password = ?', whereArgs: [login, password]);
    return r.isEmpty ? null : UserModel.fromMap(r.first);
  }

  Future<int> insert(UserModel u) async =>
      (await _db).insert('users', u.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);

  Future<List<UserModel>> getAll() async {
    final r = await (await _db).query('users', orderBy: 'role ASC, full_name ASC');
    return r.map(UserModel.fromMap).toList();
  }

  Future<int> update(UserModel u) async =>
      (await _db).update('users', u.toMap(), where: 'id=?', whereArgs: [u.id]);

  Future<int> delete(int id) async =>
      (await _db).delete('users', where: 'id=?', whereArgs: [id]);
}

// ── GroupDao ──────────────────────────────────────────────────────────────────
class GroupDao {
  Future<int> insert(GroupModel g) async =>
      (await _db).insert('groups', g.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);

  Future<List<GroupModel>> getAll() async {
    final r = await (await _db).query('groups', orderBy: 'name ASC');
    return r.map(GroupModel.fromMap).toList();
  }

  Future<GroupModel?> getById(int id) async {
    final r = await (await _db).query('groups', where: 'id=?', whereArgs: [id]);
    return r.isEmpty ? null : GroupModel.fromMap(r.first);
  }

  Future<int> update(GroupModel g) async =>
      (await _db).update('groups', g.toMap(), where: 'id=?', whereArgs: [g.id]);

  Future<int> delete(int id) async =>
      (await _db).delete('groups', where: 'id=?', whereArgs: [id]);

  Future<int> countStudents(int groupId) async {
    final r = await (await _db).rawQuery(
        'SELECT COUNT(*) AS c FROM students WHERE group_id=?', [groupId]);
    return (r.first['c'] as int?) ?? 0;
  }
}

// ── StudentDao ────────────────────────────────────────────────────────────────
class StudentDao {
  Future<int> insert(StudentModel s) async =>
      (await _db).insert('students', s.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);

  Future<List<StudentModel>> getByGroup(int groupId) async {
    final r = await (await _db).query('students',
        where: 'group_id=?', whereArgs: [groupId],
        orderBy: 'last_name ASC, first_name ASC');
    return r.map(StudentModel.fromMap).toList();
  }

  Future<StudentModel?> getById(int id) async {
    final r = await (await _db).query('students', where: 'id=?', whereArgs: [id]);
    return r.isEmpty ? null : StudentModel.fromMap(r.first);
  }

  Future<StudentModel?> getByStudentId(String sid) async {
    final db = await _db;
    // LOWER() для регистронезависимого поиска
    final r = await db.rawQuery(
      'SELECT * FROM students WHERE LOWER(student_id) = LOWER(?)', [sid]);
    return r.isEmpty ? null : StudentModel.fromMap(r.first);
  }

  Future<int> update(StudentModel s) async =>
      (await _db).update('students', s.toMap(), where: 'id=?', whereArgs: [s.id]);

  Future<int> delete(int id) async =>
      (await _db).delete('students', where: 'id=?', whereArgs: [id]);
}

// ── SubjectDao ────────────────────────────────────────────────────────────────
class SubjectDao {
  Future<int> insert(SubjectModel s) async =>
      (await _db).insert('subjects', s.toMap());

  Future<List<SubjectModel>> getByGroup(int groupId) async {
    final r = await (await _db).query('subjects',
        where: 'group_id=?', whereArgs: [groupId], orderBy: 'name ASC');
    return r.map(SubjectModel.fromMap).toList();
  }

  Future<SubjectModel?> getById(int id) async {
    final r = await (await _db).query('subjects', where: 'id=?', whereArgs: [id]);
    return r.isEmpty ? null : SubjectModel.fromMap(r.first);
  }

  Future<int> update(SubjectModel s) async =>
      (await _db).update('subjects', s.toMap(), where: 'id=?', whereArgs: [s.id]);

  Future<int> delete(int id) async =>
      (await _db).delete('subjects', where: 'id=?', whereArgs: [id]);
}

// ── LessonDao ─────────────────────────────────────────────────────────────────
class LessonDao {
  /// Upsert — 1 урок на группу/предмет/дату/слот. Если уже есть — обновляет.
  Future<int> upsert(LessonModel l) async {
    final db  = await _db;
    final existing = await db.query('lessons',
        where: 'group_id=? AND subject_id=? AND date=? AND time_slot=?',
        whereArgs: [l.groupId, l.subjectId, l.dateStr, l.timeSlot]);
    if (existing.isEmpty) {
      return db.insert('lessons', l.toMap());
    } else {
      final id = existing.first['id'] as int;
      await db.update('lessons', l.copyWith(id: id).toMap(), where: 'id=?', whereArgs: [id]);
      return id;
    }
  }

  Future<List<LessonModel>> getByGroup(int groupId,
      {String? from, String? to, int? subjectId}) async {
    final db = await _db;
    String w = 'group_id=?';
    final a = <dynamic>[groupId];
    if (from       != null) { w += ' AND date>=?';       a.add(from); }
    if (to         != null) { w += ' AND date<=?';       a.add(to); }
    if (subjectId  != null) { w += ' AND subject_id=?';  a.add(subjectId); }
    final r = await db.query('lessons', where: w, whereArgs: a, orderBy: 'date DESC, time_slot ASC');
    return r.map(LessonModel.fromMap).toList();
  }

  Future<LessonModel?> getForDate(int groupId, int subjectId, String date, String slot) async {
    final r = await (await _db).query('lessons',
        where: 'group_id=? AND subject_id=? AND date=? AND time_slot=?',
        whereArgs: [groupId, subjectId, date, slot]);
    return r.isEmpty ? null : LessonModel.fromMap(r.first);
  }

  Future<int> update(LessonModel l) async =>
      (await _db).update('lessons', l.toMap(), where: 'id=?', whereArgs: [l.id]);

  Future<int> delete(int id) async =>
      (await _db).delete('lessons', where: 'id=?', whereArgs: [id]);
}

extension _LessonCopyWith on LessonModel {
  LessonModel copyWith({int? id}) => LessonModel(
    id: id ?? this.id, subjectId: subjectId, groupId: groupId,
    date: date, timeSlot: timeSlot, room: room, topic: topic);
}

// ── AttendanceDao ─────────────────────────────────────────────────────────────
class AttendanceDao {
  /// REPLACE — идемпотентно: повторное сохранение обновляет, не дублирует
  Future<int> upsert(AttendanceModel a) async =>
      (await _db).insert('attendance', a.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> batchUpsert(List<AttendanceModel> list) async {
    final db    = await _db;
    final batch = db.batch();
    for (final a in list) {
      batch.insert('attendance', a.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<List<AttendanceModel>> getByLesson(int lessonId) async {
    final r = await (await _db).query('attendance', where: 'lesson_id=?', whereArgs: [lessonId]);
    return r.map(AttendanceModel.fromMap).toList();
  }

  Future<Map<int, AttendanceModel>> getByLessonMap(int lessonId) async {
    final list = await getByLesson(lessonId);
    return {for (final a in list) a.studentId: a};
  }

  Future<List<Map<String,dynamic>>> getStudentHistory(int studentId) async =>
      (await _db).rawQuery('''
        SELECT l.date, l.time_slot, s.name AS subject, a.status, a.note
        FROM attendance a
        JOIN lessons l  ON a.lesson_id  = l.id
        JOIN subjects s ON l.subject_id = s.id
        WHERE a.student_id=?
        ORDER BY l.date DESC, l.time_slot ASC
      ''', [studentId]);

  Future<List<Map<String,dynamic>>> groupStats(int groupId,
      {String? from, String? to}) async {
    String where = 'l.group_id=?';
    final a = <dynamic>[groupId];
    if (from != null) { where += ' AND l.date>=?'; a.add(from); }
    if (to   != null) { where += ' AND l.date<=?'; a.add(to); }
    return (await _db).rawQuery('''
      SELECT s.id, s.last_name, s.first_name, s.student_id AS sid,
        COUNT(DISTINCT l.id)                                          AS total,
        SUM(CASE WHEN a.status='present' THEN 1 ELSE 0 END)          AS present,
        SUM(CASE WHEN a.status='absent'  THEN 1 ELSE 0 END)          AS absent,
        SUM(CASE WHEN a.status='late'    THEN 1 ELSE 0 END)          AS late,
        SUM(CASE WHEN a.status='excused' THEN 1 ELSE 0 END)          AS excused,
        ROUND(100.0*(SUM(CASE WHEN a.status IN ('present','late') THEN 1 ELSE 0 END))
              / NULLIF(COUNT(DISTINCT l.id),0), 1)                   AS pct
      FROM students s
      LEFT JOIN attendance a ON a.student_id=s.id
      LEFT JOIN lessons l    ON a.lesson_id=l.id AND $where
      WHERE s.group_id=?
      GROUP BY s.id
      ORDER BY s.last_name ASC
    ''', [...a, groupId]);
  }

  Future<List<Map<String,dynamic>>> exportData(int groupId,
      {String? from, String? to}) async {
    final a = <dynamic>[groupId];
    String f = '';
    if (from != null) { f += ' AND l.date>=?'; a.add(from); }
    if (to   != null) { f += ' AND l.date<=?'; a.add(to); }
    return (await _db).rawQuery('''
      SELECT s.last_name||' '||s.first_name AS name, s.student_id AS sid,
             l.date, l.time_slot, sub.name AS subject, a.status, a.note
      FROM students s
      JOIN attendance a ON a.student_id=s.id
      JOIN lessons l    ON a.lesson_id=l.id
      JOIN subjects sub ON l.subject_id=sub.id
      WHERE s.group_id=? $f
      ORDER BY l.date DESC, s.last_name ASC
    ''', a);
  }
}

// ── GradeDao ──────────────────────────────────────────────────────────────────
class GradeDao {
  Future<int> insert(GradeModel g) async =>
      (await _db).insert('grades', g.toMap());

  Future<int> update(GradeModel g) async =>
      (await _db).update('grades', g.toMap(), where: 'id=?', whereArgs: [g.id]);

  Future<int> delete(int id) async =>
      (await _db).delete('grades', where: 'id=?', whereArgs: [id]);

  Future<List<GradeModel>> getByStudent(int studentId, {int? subjectId}) async {
    String w = 'student_id=?';
    final a = <dynamic>[studentId];
    if (subjectId != null) { w += ' AND subject_id=?'; a.add(subjectId); }
    final r = await (await _db).query('grades',
        where: w, whereArgs: a, orderBy: 'date DESC');
    return r.map(GradeModel.fromMap).toList();
  }

  Future<List<GradeModel>> getByGroupSubject(int groupId, int subjectId) async {
    final r = await (await _db).rawQuery('''
      SELECT g.* FROM grades g
      JOIN students s ON g.student_id=s.id
      WHERE s.group_id=? AND g.subject_id=?
      ORDER BY s.last_name ASC, g.date DESC
    ''', [groupId, subjectId]);
    return r.map(GradeModel.fromMap).toList();
  }

  Future<List<Map<String,dynamic>>> summaryByStudent(int studentId) async =>
      (await _db).rawQuery('''
        SELECT sub.name AS subject, sub.id AS subject_id,
               ROUND(AVG(g.grade),1) AS avg, COUNT(*) AS cnt
        FROM grades g
        JOIN subjects sub ON g.subject_id=sub.id
        WHERE g.student_id=?
        GROUP BY g.subject_id
        ORDER BY sub.name ASC
      ''', [studentId]);

  /// Все оценки по группе (для журнала)
  Future<List<Map<String,dynamic>>> journalByGroup(int groupId) async =>
      (await _db).rawQuery('''
        SELECT s.id AS student_id, s.last_name, s.first_name,
               sub.id AS subject_id, sub.name AS subject,
               GROUP_CONCAT(g.grade||':'||g.grade_type||':'||g.date, '|') AS grades_raw,
               ROUND(AVG(g.grade),1) AS avg
        FROM students s
        LEFT JOIN grades g ON g.student_id=s.id
        LEFT JOIN subjects sub ON g.subject_id=sub.id
        WHERE s.group_id=?
        GROUP BY s.id, sub.id
        ORDER BY s.last_name ASC, sub.name ASC
      ''', [groupId]);
}
