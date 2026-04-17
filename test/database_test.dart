// test/database_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:edutrack/data/database/database_helper.dart';
import 'package:edutrack/data/dao/dao.dart';
import 'package:edutrack/data/models/group_model.dart';
import 'package:edutrack/data/models/student_model.dart';
import 'package:edutrack/data/models/models.dart';

void main() {
  // Инициализация SQLite для тестов (desktop/CI)
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('GroupDao — Тесты групп', () {
    late GroupDao groupDao;

    setUp(() {
      groupDao = GroupDao();
    });

    test('Создание группы', () async {
      final group = GroupModel(
        name: 'TEST-101',
        speciality: 'Тестовая специальность',
        year: 1,
        curator: 'Тестов Т.Т.',
      );
      final id = await groupDao.insert(group);
      expect(id, isPositive);
    });

    test('Получение всех групп', () async {
      final groups = await groupDao.getAll();
      expect(groups, isA<List<GroupModel>>());
    });

    test('Получение группы по ID', () async {
      final group = GroupModel(
        name: 'TEST-102',
        speciality: 'Специальность 2',
        year: 2,
        curator: 'Иванов И.И.',
      );
      final id = await groupDao.insert(group);
      final fetched = await groupDao.getById(id);
      expect(fetched, isNotNull);
      expect(fetched!.name, equals('TEST-102'));
    });

    test('Обновление группы', () async {
      final group = GroupModel(name: 'TEST-103', speciality: 'Старая', year: 1, curator: 'Куратор');
      final id = await groupDao.insert(group);
      final updated = group.copyWith(id: id, speciality: 'Новая специальность');
      await groupDao.update(updated);
      final fetched = await groupDao.getById(id);
      expect(fetched!.speciality, equals('Новая специальность'));
    });

    test('Удаление группы', () async {
      final group = GroupModel(name: 'TEST-DELETE', speciality: 'Del', year: 1, curator: 'Del');
      final id = await groupDao.insert(group);
      await groupDao.delete(id);
      final fetched = await groupDao.getById(id);
      expect(fetched, isNull);
    });

    test('Дублирующееся имя группы вызывает ошибку', () async {
      final group = GroupModel(name: 'DUP-GROUP', speciality: 'Spec', year: 1, curator: 'Cur');
      await groupDao.insert(group);
      expect(() => groupDao.insert(group), throwsException);
    });
  });

  group('StudentDao — Тесты студентов', () {
    late GroupDao groupDao;
    late StudentDao studentDao;
    late int testGroupId;

    setUp(() async {
      groupDao = GroupDao();
      studentDao = StudentDao();
      testGroupId = await groupDao.insert(GroupModel(
        name: 'STU-GROUP-${DateTime.now().millisecondsSinceEpoch}',
        speciality: 'Тест', year: 1, curator: 'Тест',
      ));
    });

    test('Добавление студента', () async {
      final student = StudentModel(
        groupId: testGroupId,
        firstName: 'Арман',
        lastName: 'Ахметов',
        studentId: 'TEST-${DateTime.now().millisecondsSinceEpoch}',
      );
      final id = await studentDao.insert(student);
      expect(id, isPositive);
    });

    test('Получение студентов группы', () async {
      final s = StudentModel(
        groupId: testGroupId,
        firstName: 'Жанар',
        lastName: 'Бекова',
        studentId: 'BJ-${DateTime.now().millisecondsSinceEpoch}',
      );
      await studentDao.insert(s);
      final students = await studentDao.getByGroup(testGroupId);
      expect(students.any((st) => st.firstName == 'Жанар'), isTrue);
    });

    test('Поиск студента', () async {
      final uid = DateTime.now().millisecondsSinceEpoch.toString();
      await studentDao.insert(StudentModel(
        groupId: testGroupId, firstName: 'Поиск',
        lastName: 'Тестов', studentId: 'FIND-$uid',
      ));
      final results = await studentDao.search('Тестов');
      expect(results.isNotEmpty, isTrue);
    });

    test('Удаление студента', () async {
      final uid = DateTime.now().millisecondsSinceEpoch.toString();
      final id = await studentDao.insert(StudentModel(
        groupId: testGroupId, firstName: 'Удалить',
        lastName: 'Студент', studentId: 'DEL-$uid',
      ));
      await studentDao.delete(id);
      final fetched = await studentDao.getById(id);
      expect(fetched, isNull);
    });

    test('fullName возвращает корректную строку', () {
      final s = StudentModel(
        groupId: 1, firstName: 'Арман',
        lastName: 'Ахметов', middleName: 'Бекович',
        studentId: 'X001',
      );
      expect(s.fullName, equals('Ахметов Арман Бекович'));
    });

    test('initials возвращает 2 буквы', () {
      final s = StudentModel(
        groupId: 1, firstName: 'Арман',
        lastName: 'Ахметов', studentId: 'X002',
      );
      expect(s.initials.length, equals(2));
    });
  });

  group('AttendanceDao — Тесты посещаемости', () {
    late AttendanceDao attendanceDao;

    setUp(() {
      attendanceDao = AttendanceDao();
    });

    test('Upsert записи посещаемости', () async {
      final record = AttendanceModel(
        lessonId: 1,
        studentId: 1,
        status: AttendanceStatus.present,
      );
      final id = await attendanceDao.upsert(record);
      expect(id, isPositive);
    });

    test('Повторный upsert обновляет запись', () async {
      final record = AttendanceModel(
        lessonId: 1, studentId: 2,
        status: AttendanceStatus.present,
      );
      await attendanceDao.upsert(record);

      final updated = AttendanceModel(
        lessonId: 1, studentId: 2,
        status: AttendanceStatus.absent,
      );
      await attendanceDao.upsert(updated);

      final list = await attendanceDao.getByLesson(1);
      final found = list.firstWhere((a) => a.studentId == 2);
      expect(found.status, equals(AttendanceStatus.absent));
    });

    test('Пакетный upsert (batch)', () async {
      final records = List.generate(5, (i) => AttendanceModel(
        lessonId: 2, studentId: i + 1,
        status: i % 2 == 0 ? AttendanceStatus.present : AttendanceStatus.absent,
      ));
      await attendanceDao.batchUpsert(records);
      final fetched = await attendanceDao.getByLesson(2);
      expect(fetched.length, greaterThanOrEqualTo(5));
    });

    test('Статистика студента по урокам', () async {
      final stats = await attendanceDao.getStudentStats(1);
      expect(stats.containsKey('present'), isTrue);
      expect(stats.containsKey('absent'), isTrue);
      expect(stats.containsKey('late'), isTrue);
      expect(stats.containsKey('excused'), isTrue);
    });
  });

  group('Фильтры статистики', () {
    late AttendanceDao dao;

    setUp(() { dao = AttendanceDao(); });

    test('Фильтр по дате возвращает данные', () async {
      final stats = await dao.getGroupStats(1,
        dateFrom: '2024-01-01', dateTo: '2030-12-31');
      expect(stats, isA<List<Map<String, dynamic>>>());
    });

    test('Фильтр по несуществующей дате — пустой результат', () async {
      final stats = await dao.getGroupStats(1,
        dateFrom: '2000-01-01', dateTo: '2000-01-02');
      // Студенты есть но все 0 занятий
      for (final s in stats) {
        expect((s['total_lessons'] as int?) ?? 0, equals(0));
      }
    });

    test('Процент посещаемости в диапазоне 0-100', () async {
      final stats = await dao.getGroupStats(1);
      for (final s in stats) {
        final total = (s['total_lessons'] as int?) ?? 0;
        final present = (s['present_count'] as int?) ?? 0;
        final late = (s['late_count'] as int?) ?? 0;
        if (total > 0) {
          final pct = (present + late) / total * 100;
          expect(pct, greaterThanOrEqualTo(0));
          expect(pct, lessThanOrEqualTo(100));
        }
      }
    });
  });

  group('Модели — Сериализация', () {
    test('GroupModel toMap / fromMap', () {
      final g = GroupModel(id: 1, name: 'ИС-204', speciality: 'ИС', year: 2, curator: 'Иванов');
      final map = g.toMap();
      final restored = GroupModel.fromMap(map);
      expect(restored.name, equals(g.name));
      expect(restored.year, equals(g.year));
    });

    test('AttendanceModel toMap / fromMap', () {
      final a = AttendanceModel(
        id: 1, lessonId: 5, studentId: 3,
        status: AttendanceStatus.late, note: 'Тест',
      );
      final map = a.toMap();
      final restored = AttendanceModel.fromMap(map);
      expect(restored.status, equals(AttendanceStatus.late));
      expect(restored.note, equals('Тест'));
    });

    test('AttendanceStatus short labels', () {
      expect(AttendanceStatus.present.short, equals('П'));
      expect(AttendanceStatus.absent.short, equals('О'));
      expect(AttendanceStatus.late.short, equals('З'));
      expect(AttendanceStatus.excused.short, equals('У'));
    });

    test('StudentStats.isAtRisk корректно работает', () {
      final s = StudentModel(groupId: 1, firstName: 'А', lastName: 'Б', studentId: 'X');
      final stats = StudentStats(
        student: s, totalLessons: 10,
        present: 7, absent: 3, late: 0, excused: 0,
      );
      expect(stats.attendancePercent, equals(70.0));
      expect(stats.isAtRisk, isTrue);
    });
  });
}
