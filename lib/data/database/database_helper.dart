// lib/data/database/database_helper.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _db;
  DatabaseHelper._();

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'edutrack_v4.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _create,
    );
  }

  Future<void> _create(Database db, int _) async {
    await db.execute('''CREATE TABLE users(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      login TEXT NOT NULL UNIQUE COLLATE NOCASE,
      password TEXT NOT NULL,
      role TEXT NOT NULL,
      full_name TEXT NOT NULL,
      group_id INTEGER,
      teacher_group_id INTEGER
    )''');

    await db.execute('''CREATE TABLE groups(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL UNIQUE,
      speciality TEXT NOT NULL,
      year INTEGER NOT NULL,
      curator TEXT NOT NULL,
      created_at TEXT NOT NULL
    )''');

    await db.execute('''CREATE TABLE students(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      group_id INTEGER NOT NULL,
      first_name TEXT NOT NULL,
      last_name TEXT NOT NULL,
      middle_name TEXT DEFAULT '',
      student_id TEXT NOT NULL UNIQUE COLLATE NOCASE,
      created_at TEXT NOT NULL,
      FOREIGN KEY(group_id) REFERENCES groups(id) ON DELETE CASCADE
    )''');

    await db.execute('''CREATE TABLE subjects(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      group_id INTEGER NOT NULL,
      teacher_name TEXT NOT NULL,
      hours_per_week INTEGER DEFAULT 2,
      FOREIGN KEY(group_id) REFERENCES groups(id) ON DELETE CASCADE
    )''');

    await db.execute('''CREATE TABLE lessons(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      subject_id INTEGER NOT NULL,
      group_id INTEGER NOT NULL,
      date TEXT NOT NULL,
      time_slot TEXT NOT NULL,
      room TEXT DEFAULT '',
      topic TEXT DEFAULT '',
      FOREIGN KEY(subject_id) REFERENCES subjects(id) ON DELETE CASCADE,
      FOREIGN KEY(group_id)   REFERENCES groups(id)   ON DELETE CASCADE,
      UNIQUE(group_id, subject_id, date, time_slot)
    )''');

    await db.execute('''CREATE TABLE attendance(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      lesson_id  INTEGER NOT NULL,
      student_id INTEGER NOT NULL,
      status TEXT NOT NULL,
      note TEXT DEFAULT '',
      marked_at TEXT NOT NULL,
      UNIQUE(lesson_id, student_id),
      FOREIGN KEY(lesson_id)  REFERENCES lessons(id)  ON DELETE CASCADE,
      FOREIGN KEY(student_id) REFERENCES students(id) ON DELETE CASCADE
    )''');

    await db.execute('''CREATE TABLE grades(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      student_id INTEGER NOT NULL,
      subject_id INTEGER NOT NULL,
      grade INTEGER NOT NULL CHECK(grade BETWEEN 1 AND 5),
      grade_type TEXT NOT NULL DEFAULT 'current',
      note TEXT DEFAULT '',
      date TEXT NOT NULL,
      FOREIGN KEY(student_id) REFERENCES students(id) ON DELETE CASCADE,
      FOREIGN KEY(subject_id) REFERENCES subjects(id) ON DELETE CASCADE
    )''');

    // Индексы
    for (final sql in [
      'CREATE INDEX idx_att_lesson  ON attendance(lesson_id)',
      'CREATE INDEX idx_att_student ON attendance(student_id)',
      'CREATE INDEX idx_les_group   ON lessons(group_id)',
      'CREATE INDEX idx_stu_group   ON students(group_id)',
      'CREATE INDEX idx_grd_student ON grades(student_id)',
      'CREATE INDEX idx_grd_subject ON grades(subject_id)',
    ]) {
      await db.execute(sql);
    }

    // Создаём первоначальный аккаунт администратора
    await _createAdmin(db);
  }

  /// Создаёт аккаунт администратора по умолчанию.
  /// Логин: admin  Пароль: admin123
  /// После первого входа администратор создаёт остальные аккаунты.
  Future<void> _createAdmin(Database db) async {
    await db.insert('users', {
      'login':     'admin',
      'password':  'admin123',
      'role':      'admin',
      'full_name': 'Администратор',
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  // _seed removed — demo data disabled
  Future<void> _DISABLED_seed(Database db) async {
    final now = DateTime.now().toIso8601String();

    // Группы
    final g1 = await db.insert('groups', {'name':'ИС-204','speciality':'Информационные системы','year':2,'curator':'Иванов И.И.','created_at':now});
    final g2 = await db.insert('groups', {'name':'ИС-301','speciality':'Информационные системы','year':3,'curator':'Петрова А.Н.','created_at':now});

    // Аккаунты
    await db.insert('users', {'login':'admin','password':'1234','role':'admin','full_name':'Администратор Колледжа'});
    await db.insert('users', {'login':'ivanov','password':'1234','role':'teacher','full_name':'Иванов Иван Иванович','teacher_group_id':g1});
    await db.insert('users', {'login':'petrova','password':'1234','role':'teacher','full_name':'Петрова Анна Николаевна','teacher_group_id':g2});

    // Студенты ИС-204
    final List<Map<String,String>> s204 = [
      {'fn':'Арман','ln':'Ахметов',  'mn':'Бекович',        'sid':'is204-001'},
      {'fn':'Жанар','ln':'Бекова',   'mn':'Алиевна',         'sid':'is204-002'},
      {'fn':'Дамир','ln':'Карибаев', 'mn':'Сейткалиевич',   'sid':'is204-003'},
      {'fn':'Сейіт','ln':'Нурлан',   'mn':'',                'sid':'is204-004'},
      {'fn':'Мадина','ln':'Алиева',  'mn':'Тимуровна',       'sid':'is204-005'},
      {'fn':'Руслан','ln':'Оразов',  'mn':'',                'sid':'is204-006'},
    ];
    final List<int> sid204 = [];
    for (final s in s204) {
      final id = await db.insert('students', {'group_id':g1,'first_name':s['fn'],'last_name':s['ln'],'middle_name':s['mn'],'student_id':s['sid'],'created_at':now});
      sid204.add(id);
      await db.insert('users', {'login':s['sid'],'password':'1234','role':'student','full_name':'${s['ln']} ${s['fn']}','group_id':g1});
    }

    // Студенты ИС-301
    final List<Map<String,String>> s301 = [
      {'fn':'Айгерим','ln':'Сейткали','mn':'Маратовна', 'sid':'is301-001'},
      {'fn':'Нурлан', 'ln':'Досов',   'mn':'',          'sid':'is301-002'},
      {'fn':'Динара', 'ln':'Касымова','mn':'Алиевна',   'sid':'is301-003'},
      {'fn':'Тимур',  'ln':'Жанбеков','mn':'',          'sid':'is301-004'},
    ];
    for (final s in s301) {
      await db.insert('students', {'group_id':g2,'first_name':s['fn'],'last_name':s['ln'],'middle_name':s['mn'],'student_id':s['sid'],'created_at':now});
      await db.insert('users', {'login':s['sid'],'password':'1234','role':'student','full_name':'${s['ln']} ${s['fn']}','group_id':g2});
    }

    // Предметы
    final sub1 = await db.insert('subjects', {'name':'Программирование','group_id':g1,'teacher_name':'Иванов И.И.','hours_per_week':4});
    final sub2 = await db.insert('subjects', {'name':'Базы данных',      'group_id':g1,'teacher_name':'Иванов И.И.','hours_per_week':2});
    final sub3 = await db.insert('subjects', {'name':'Математика',       'group_id':g1,'teacher_name':'Иванов И.И.','hours_per_week':2});
    await db.insert('subjects', {'name':'Алгоритмы','group_id':g2,'teacher_name':'Петрова А.Н.','hours_per_week':3});

    // Занятия + посещаемость (последние 7 дней)
    final statuses = ['present','present','present','absent','late','present'];
    for (int day = 0; day < 7; day++) {
      final date = DateTime.now().subtract(Duration(days: 6 - day)).toIso8601String().substring(0,10);
      for (final sub in [sub1, sub2]) {
        int? ls;
        try {
          ls = await db.insert('lessons', {'subject_id':sub,'group_id':g1,'date':date,'time_slot':'09:40-11:10','room':'каб. 312','topic':'Занятие ${day+1}'});
        } catch (_) { continue; }
        for (int si = 0; si < sid204.length; si++) {
          await db.insert('attendance', {'lesson_id':ls,'student_id':sid204[si],'status':statuses[si%statuses.length],'note':'','marked_at':now}, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    }

    // Оценки
    final gradeVals = [5,4,5,3,4,5];
    for (int si = 0; si < sid204.length; si++) {
      for (final sub in [sub1, sub2, sub3]) {
        for (int g = 0; g < 3; g++) {
          final d = DateTime.now().subtract(Duration(days: g*7)).toIso8601String().substring(0,10);
          final types = ['current','test','homework'];
          await db.insert('grades', {'student_id':sid204[si],'subject_id':sub,'grade':gradeVals[(si+g)%gradeVals.length],'grade_type':types[g],'note':'','date':d});
        }
      }
    }
  }

  Future<void> close() async => (await instance.database).close();
}
