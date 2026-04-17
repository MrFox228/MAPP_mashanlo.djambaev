// lib/providers/app_provider.dart
import 'package:flutter/material.dart';
import '../data/dao/dao.dart';
import '../data/models/models.dart';

class AppProvider extends ChangeNotifier {
  final _uDao = UserDao();
  final _gDao = GroupDao();
  final _sDao = StudentDao();
  final _subDao = SubjectDao();
  final _lDao = LessonDao();
  final _aDao = AttendanceDao();
  final _grDao = GradeDao();

  // ── Auth ──────────────────────────────────────────────────────────────────
  UserModel?   currentUser;
  StudentModel? currentStudent; // для роли student

  UserRole get role    => currentUser?.role ?? UserRole.student;
  bool get isAdmin     => role == UserRole.admin;
  bool get isTeacher   => role == UserRole.teacher;
  bool get isStudent   => role == UserRole.student;
  bool get canEdit     => isAdmin || isTeacher;

  // ── App state ─────────────────────────────────────────────────────────────
  List<GroupModel>   groups   = [];
  List<StudentModel> students = [];
  List<SubjectModel> subjects = [];
  List<LessonModel>  lessons  = [];
  List<UserModel>    users    = [];
  GroupModel? selectedGroup;
  String? error;
  bool loading = false;

  // ── Login ─────────────────────────────────────────────────────────────────
  Future<String?> login(String login, String password) async {
    loading = true; notifyListeners();
    try {
      final u = await _uDao.login(login.trim(), password.trim());
      if (u == null) { loading = false; notifyListeners(); return 'Неверный логин или пароль'; }

      currentUser    = u;
      currentStudent = null;
      groups         = await _gDao.getAll();

      if (u.role == UserRole.teacher && u.teacherGroupId != null) {
        final g = _findGroup(u.teacherGroupId!);
        if (g != null) await _loadGroup(g);
      }
      if (u.role == UserRole.student && u.groupId != null) {
        final g = _findGroup(u.groupId!);
        if (g != null) {
          await _loadGroup(g);
          // Шаг 1: ищем по точному совпадению student_id = login (LOWER обеспечивается в DAO)
          currentStudent = await _sDao.getByStudentId(login.trim());

          // Шаг 2: если не нашли — ищем в загруженном списке students этой группы
          if (currentStudent == null) {
            final loginLower = login.trim().toLowerCase();
            for (final s in students) {
              if (s.studentId.toLowerCase() == loginLower) {
                currentStudent = s;
                break;
              }
            }
          }

          // Шаг 3: если совсем не нашли — пишем в лог, НЕ берём чужого студента
          if (currentStudent == null) {
            // Студент залогинен но записи в students нет — данные не отображаем
            // (admins могли создать user без записи в students)
            currentStudent = null;
          }
        }
      }
      loading = false; notifyListeners();
      return null; // success
    } catch (e) {
      loading = false; error = e.toString(); notifyListeners();
      return 'Ошибка: $e';
    }
  }

  void logout() {
    currentUser = null; currentStudent = null;
    groups = []; students = []; subjects = []; lessons = []; users = [];
    selectedGroup = null; error = null; loading = false;
    notifyListeners();
  }

  GroupModel? _findGroup(int id) {
    try { return groups.firstWhere((g) => g.id == id); } catch (_) { return null; }
  }

  Future<void> _loadGroup(GroupModel g) async {
    selectedGroup = g;
    students = await _sDao.getByGroup(g.id!);
    subjects = await _subDao.getByGroup(g.id!);
    notifyListeners();
  }

  // ── Groups ────────────────────────────────────────────────────────────────
  Future<void> reloadGroups() async {
    groups = await _gDao.getAll();
    notifyListeners();
  }

  Future<bool> addGroup(GroupModel g) async {
    try {
      final id = await _gDao.insert(g);
      groups.add(g.copyWith(id: id));
      notifyListeners(); return true;
    } catch (_) { error = 'Группа с таким именем уже существует'; notifyListeners(); return false; }
  }

  Future<bool> updateGroup(GroupModel g) async {
    try {
      await _gDao.update(g);
      final i = groups.indexWhere((x) => x.id == g.id);
      if (i >= 0) groups[i] = g;
      if (selectedGroup?.id == g.id) selectedGroup = g;
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<void> deleteGroup(int id) async {
    await _gDao.delete(id);
    groups.removeWhere((g) => g.id == id);
    if (selectedGroup?.id == id) { selectedGroup = null; students = []; subjects = []; }
    notifyListeners();
  }

  Future<void> selectGroup(GroupModel g) => _loadGroup(g);

  // ── Students ──────────────────────────────────────────────────────────────
  Future<bool> addStudent(StudentModel s) async {
    try {
      final id = await _sDao.insert(s);
      students.add(s.copyWith(id: id));
      notifyListeners(); return true;
    } catch (_) { error = 'Студент с таким ID уже существует'; notifyListeners(); return false; }
  }

  Future<bool> updateStudent(StudentModel s) async {
    try {
      await _sDao.update(s);
      final i = students.indexWhere((x) => x.id == s.id);
      if (i >= 0) students[i] = s;
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<void> deleteStudent(int id) async {
    await _sDao.delete(id);
    students.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  // ── Users (admin) ─────────────────────────────────────────────────────────
  Future<void> reloadUsers() async {
    users = await _uDao.getAll();
    notifyListeners();
  }

  Future<bool> addUser(UserModel u, {String firstName='', String lastName='', String middleName=''}) async {
    try {
      final uid = await _uDao.insert(u);
      users.add(UserModel(id:uid, login:u.login, password:u.password, role:u.role,
          fullName:u.fullName, groupId:u.groupId, teacherGroupId:u.teacherGroupId));

      // Автосоздание записи студента
      if (u.role == UserRole.student && u.groupId != null) {
        final ln = lastName.isNotEmpty  ? lastName  : (u.fullName.split(' ').isNotEmpty ? u.fullName.split(' ')[0] : '');
        final fn = firstName.isNotEmpty ? firstName : (u.fullName.split(' ').length > 1  ? u.fullName.split(' ')[1] : '');
        final mn = middleName.isNotEmpty ? middleName : (u.fullName.split(' ').length > 2 ? u.fullName.split(' ')[2] : '');
        final s = StudentModel(groupId:u.groupId!, firstName:fn, lastName:ln,
            middleName:mn, studentId:u.login);
        try {
          final sid = await _sDao.insert(s);
          if (selectedGroup?.id == u.groupId) students.add(s.copyWith(id:sid));
        } catch (_) {} // уже есть — не страшно
      }

      notifyListeners(); return true;
    } catch (_) { error = 'Логин уже занят'; notifyListeners(); return false; }
  }

  Future<void> deleteUser(int id) async {
    final u = users.firstWhere((x) => x.id == id,
        orElse: () => const UserModel(login:'', password:'', role:UserRole.student, fullName:''));
    await _uDao.delete(id);
    users.removeWhere((x) => x.id == id);
    if (u.role == UserRole.student) {
      try {
        final s = await _sDao.getByStudentId(u.login);
        if (s?.id != null) { await _sDao.delete(s!.id!); students.removeWhere((x) => x.id == s.id); }
      } catch (_) {}
    }
    notifyListeners();
  }

  // ── Subjects ──────────────────────────────────────────────────────────────
  Future<bool> addSubject(SubjectModel s) async {
    try {
      final id = await _subDao.insert(s);
      subjects.add(SubjectModel(id:id, name:s.name, groupId:s.groupId,
          teacherName:s.teacherName, hoursPerWeek:s.hoursPerWeek));
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> updateSubject(SubjectModel s) async {
    try {
      await _subDao.update(s);
      final i = subjects.indexWhere((x) => x.id == s.id);
      if (i >= 0) subjects[i] = s;
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<void> deleteSubject(int id) async {
    await _subDao.delete(id);
    subjects.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  // ── Lessons ───────────────────────────────────────────────────────────────
  Future<void> reloadLessons() async {
    if (selectedGroup == null) return;
    lessons = await _lDao.getByGroup(selectedGroup!.id!);
    notifyListeners();
  }

  /// Создаёт или обновляет урок (1 урок = группа+предмет+дата+слот).
  /// Возвращает id урока.
  Future<int> upsertLesson(LessonModel l) async {
    final id = await _lDao.upsert(l);
    await reloadLessons();
    return id;
  }

  Future<void> updateLesson(LessonModel l) async {
    await _lDao.update(l);
    final i = lessons.indexWhere((x) => x.id == l.id);
    if (i >= 0) lessons[i] = l;
    notifyListeners();
  }

  Future<void> deleteLesson(int id) async {
    await _lDao.delete(id);
    lessons.removeWhere((l) => l.id == id);
    notifyListeners();
  }

  // ── Attendance ────────────────────────────────────────────────────────────
  Future<Map<int, AttendanceModel>> getAttendanceForLesson(int lessonId) =>
      _aDao.getByLessonMap(lessonId);

  /// Сохраняет посещаемость — идемпотентно (REPLACE).
  /// Вызывай хоть 1000 раз — результат одинаков.
  Future<void> saveAttendance(List<AttendanceModel> records) async {
    await _aDao.batchUpsert(records);
    notifyListeners();
  }

  Future<List<Map<String,dynamic>>> getGroupStats(int groupId,
      {String? from, String? to}) => _aDao.groupStats(groupId, from:from, to:to);

  Future<List<Map<String,dynamic>>> getStudentHistory(int studentId) =>
      _aDao.getStudentHistory(studentId);

  // ── Grades ────────────────────────────────────────────────────────────────
  Future<List<GradeModel>> getStudentGrades(int studentId, {int? subjectId}) =>
      _grDao.getByStudent(studentId, subjectId: subjectId);

  Future<List<GradeModel>> getGroupSubjectGrades(int groupId, int subjectId) =>
      _grDao.getByGroupSubject(groupId, subjectId);

  Future<List<Map<String,dynamic>>> getStudentGradesSummary(int studentId) =>
      _grDao.summaryByStudent(studentId);

  Future<bool> addGrade(GradeModel g) async {
    try {
      await _grDao.insert(g);
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> updateGrade(GradeModel g) async {
    try {
      await _grDao.update(g);
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<void> deleteGrade(int id) async {
    await _grDao.delete(id);
    notifyListeners();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  void clearError() { error = null; notifyListeners(); }
}
