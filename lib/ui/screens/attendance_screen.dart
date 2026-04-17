// lib/ui/screens/attendance_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import '../../utils/csv_exporter.dart';
import '../widgets/widgets.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});
  @override State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  // Выбранные параметры занятия
  DateTime   _date     = DateTime.now();
  SubjectModel? _subject;
  String     _timeSlot = '09:40-11:10';
  String     _room     = '';
  String     _topic    = '';

  // Текущие отметки по student_id
  final Map<int, AttendanceStatus> _marks = {};
  bool _saving = false;
  int? _lessonId; // id существующего или только что созданного урока

  final _timeSlots = ['08:00-09:30','09:40-11:10','11:20-12:50','13:30-15:00','15:10-16:40'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    final p = context.read<AppProvider>();
    if (p.subjects.isNotEmpty && _subject == null) {
      _subject = p.subjects.first;
    }
    _initMarks(p.students);
    await _loadExistingLesson();
    setState(() {});
  }

  void _initMarks(List<StudentModel> students) {
    for (final s in students) {
      if (s.id != null) _marks.putIfAbsent(s.id!, () => AttendanceStatus.present);
    }
  }

  Future<void> _loadExistingLesson() async {
    if (_subject == null) return;
    final p   = context.read<AppProvider>();
    final grp = p.selectedGroup;
    if (grp == null) return;
    // Ищем урок на эту дату/предмет/слот
    final dateStr = DateFormat('yyyy-MM-dd').format(_date);
    final lessons = await context.read<AppProvider>().getGroupStats(grp.id!); // dummy call
    // Используем DAO напрямую через провайдер
    final existing = await _findLesson(p, grp.id!, _subject!.id!, dateStr, _timeSlot);
    if (existing != null) {
      _lessonId = existing.id;
      // Загрузить текущие отметки
      final att = await p.getAttendanceForLesson(existing.id!);
      for (final e in att.entries) {
        _marks[e.key] = e.value.status;
      }
      if (mounted) setState(() {});
    } else {
      _lessonId = null;
    }
  }

  Future<LessonModel?> _findLesson(AppProvider p, int groupId,
      int subjectId, String date, String slot) async {
    // Получаем список занятий и ищем нужный
    final list = await Future.value(p.lessons.where((l) =>
        l.groupId == groupId && l.subjectId == subjectId &&
        l.dateStr == date && l.timeSlot == slot).toList());
    if (list.isNotEmpty) return list.first;
    // Если не в кэше — перезагружаем
    await p.reloadLessons();
    final refreshed = p.lessons.where((l) =>
        l.groupId == groupId && l.subjectId == subjectId &&
        l.dateStr == date && l.timeSlot == slot).toList();
    return refreshed.isNotEmpty ? refreshed.first : null;
  }

  @override
  Widget build(BuildContext context) {
    final p        = context.watch<AppProvider>();
    final students = p.students;
    final group    = p.selectedGroup;

    if (group == null) return Scaffold(
      appBar: AppBar(title: const Text('Посещаемость')),
      body: const EmptyState(icon: Icons.group_outlined, message: 'Группа не выбрана'),
    );
    if (students.isEmpty) return Scaffold(
      appBar: AppBar(title: const Text('Посещаемость')),
      body: const EmptyState(icon: Icons.people_outline, message: 'В группе нет студентов'),
    );

    final pCount = _marks.values.where((v) => v == AttendanceStatus.present).length;
    final aCount = _marks.values.where((v) => v == AttendanceStatus.absent).length;
    final lCount = _marks.values.where((v) => v == AttendanceStatus.late).length;
    final eCount = _marks.values.where((v) => v == AttendanceStatus.excused).length;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Посещаемость'),
          Text('${group.name} · ${DateFormat('d MMM', 'ru').format(_date)}',
              style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ]),
        actions: [
          if (_lessonId != null)
            Padding(padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: const Text('Изменение', style: TextStyle(fontSize: 11)),
                backgroundColor: AppColors.warning.withOpacity(0.15),
                side: BorderSide.none,
              )),
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Экспорт CSV',
            onPressed: () => _exportCsv(context),
          ),
          IconButton(icon: const Icon(Icons.save_outlined),
              tooltip: 'Сохранить', onPressed: _saving ? null : _save),
        ],
      ),
      body: Column(children: [
        // ── Параметры урока ──────────────────────────────────────────────
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(children: [
            Row(children: [
              Expanded(child: _ParamBtn(
                icon: Icons.calendar_today,
                label: DateFormat('d MMM yyyy', 'ru').format(_date),
                onTap: _pickDate,
              )),
              const SizedBox(width: 8),
              Expanded(child: _ParamBtn(
                icon: Icons.access_time,
                label: _timeSlot,
                onTap: _pickTimeSlot,
              )),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _SubjectBtn(
                subject: _subject,
                subjects: p.subjects,
                onSelect: (s) { setState(() => _subject = s); _loadExistingLesson(); },
              )),
            ]),
          ]),
        ),
        // ── Быстрые кнопки ────────────────────────────────────────────────
        Container(
          color: const Color(0xFFF8F9FA),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(children: [
            _QBtn('✓ Все П', AppColors.success, () => _markAll(AttendanceStatus.present, students)),
            const SizedBox(width: 6),
            _QBtn('✗ Все О', AppColors.danger,  () => _markAll(AttendanceStatus.absent,  students)),
            const Spacer(),
            _CBadge(pCount, AppColors.success),
            const SizedBox(width: 4),
            _CBadge(aCount, AppColors.danger),
            const SizedBox(width: 4),
            _CBadge(lCount, AppColors.warning),
            const SizedBox(width: 4),
            _CBadge(eCount, AppColors.primary),
          ]),
        ),
        const Divider(height: 0),
        // ── Список студентов ──────────────────────────────────────────────
        Expanded(child: ListView.builder(
          itemCount: students.length,
          itemBuilder: (_, i) {
            final s = students[i];
            if (s.id == null) return const SizedBox.shrink();
            final status = _marks[s.id] ?? AttendanceStatus.present;
            return _StudentRow(
              index: i + 1, student: s, status: status,
              onChanged: (st) => setState(() => _marks[s.id!] = st),
            );
          },
        )),
        // ── Кнопка сохранить ──────────────────────────────────────────────
        SafeArea(child: Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SizedBox(width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save),
              label: Text(_lessonId != null ? 'Обновить посещаемость' : 'Сохранить посещаемость'),
            ),
          ),
        )),
      ]),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      locale: const Locale('ru'),
    );
    if (picked != null && picked != _date) {
      setState(() { _date = picked; _lessonId = null; });
      await _loadExistingLesson();
    }
  }

  Future<void> _pickTimeSlot() async {
    final picked = await showDialog<String>(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('Выберите время'),
        children: _timeSlots.map((t) => SimpleDialogOption(
          onPressed: () => Navigator.pop(context, t),
          child: Text(t, style: const TextStyle(fontSize: 15)),
        )).toList(),
      ),
    );
    if (picked != null && picked != _timeSlot) {
      setState(() { _timeSlot = picked; _lessonId = null; });
      await _loadExistingLesson();
    }
  }

  void _markAll(AttendanceStatus st, List<StudentModel> students) {
    setState(() {
      for (final s in students) { if (s.id != null) _marks[s.id!] = st; }
    });
  }

  Future<void> _exportCsv(BuildContext context) async {
    final p = context.read<AppProvider>();
    final group = p.selectedGroup;
    if (group == null) return;
    try {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Подготовка CSV...'), duration: Duration(seconds: 1)));
      final path = await CsvExporter.exportAttendance(group);
      await CsvExporter.share(path, 'Посещаемость ${group.name}');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Ошибка: \$e'), backgroundColor: AppColors.danger));
    }
  }

  Future<void> _save() async {
    if (_subject == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Выберите предмет'), backgroundColor: AppColors.warning));
      return;
    }
    setState(() => _saving = true);
    final p     = context.read<AppProvider>();
    final group = p.selectedGroup;
    if (group == null) { setState(() => _saving = false); return; }
    final dateStr = DateFormat('yyyy-MM-dd').format(_date);

    // Upsert lesson — 1 урок на группа+предмет+дата+слот
    final lessonId = await p.upsertLesson(LessonModel(
      subjectId: _subject!.id!,
      groupId:   group.id!,
      date:      DateTime.parse(dateStr),
      timeSlot:  _timeSlot,
      room:      _room,
      topic:     _topic,
    ));
    _lessonId = lessonId;

    // Upsert attendance — REPLACE, никаких дублей
    await p.saveAttendance(_marks.entries
        .map((e) => AttendanceModel(
              lessonId:  lessonId,
              studentId: e.key,
              status:    e.value,
            ))
        .toList());

    setState(() => _saving = false);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('✓ Посещаемость сохранена — ${DateFormat('d MMM', 'ru').format(_date)}'),
      backgroundColor: AppColors.success,
      duration: const Duration(seconds: 2),
    ));
  }
}

// ── Вспомогательные виджеты ───────────────────────────────────────────────────
class _StudentRow extends StatelessWidget {
  final int index; final StudentModel student;
  final AttendanceStatus status; final ValueChanged<AttendanceStatus> onChanged;
  const _StudentRow({required this.index, required this.student,
      required this.status, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade100))),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    child: Row(children: [
      SizedBox(width: 24, child: Text('$index', style: const TextStyle(
          fontSize: 12, color: Colors.black38))),
      const SizedBox(width: 6),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(student.shortName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        Text(student.studentId, style: const TextStyle(fontSize: 10, color: Colors.black38)),
      ])),
      Row(children: AttendanceStatus.values.map((st) {
        final active = status == st;
        return Padding(padding: const EdgeInsets.only(left: 4),
          child: GestureDetector(
            onTap: () => onChanged(st),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              width: 32, height: 28,
              decoration: BoxDecoration(
                color: active ? st.bgColor : const Color(0xFFF5F7FA),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                    color: active ? st.color : const Color(0xFFE0E7EF),
                    width: active ? 1.5 : 1),
              ),
              alignment: Alignment.center,
              child: Text(st.short, style: TextStyle(fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: active ? st.color : Colors.black38)),
            ),
          ),
        );
      }).toList()),
    ]),
  );
}

class _ParamBtn extends StatelessWidget {
  final IconData icon; final String label; final VoidCallback onTap;
  const _ParamBtn({required this.icon, required this.label, required this.onTap});
  @override Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
          color: AppColors.bg, borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border)),
      child: Row(children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(child: Text(label, style: const TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryDark),
            overflow: TextOverflow.ellipsis)),
        const Icon(Icons.arrow_drop_down, size: 18, color: Colors.black38),
      ]),
    ),
  );
}

class _SubjectBtn extends StatelessWidget {
  final SubjectModel? subject; final List<SubjectModel> subjects;
  final ValueChanged<SubjectModel> onSelect;
  const _SubjectBtn({required this.subject, required this.subjects, required this.onSelect});
  @override Widget build(BuildContext context) => GestureDetector(
    onTap: () => _pick(context),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
          color: subject != null ? AppColors.secondary : AppColors.bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: subject != null ? AppColors.primary : AppColors.border)),
      child: Row(children: [
        Icon(Icons.book_outlined, size: 16,
            color: subject != null ? AppColors.primary : Colors.black38),
        const SizedBox(width: 6),
        Expanded(child: Text(subject?.name ?? 'Выберите предмет',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                color: subject != null ? AppColors.primaryDark : Colors.black38))),
        const Icon(Icons.arrow_drop_down, size: 18, color: Colors.black38),
      ]),
    ),
  );

  void _pick(BuildContext ctx) => showDialog(
    context: ctx,
    builder: (_) => SimpleDialog(
      title: const Text('Выберите предмет'),
      children: subjects.map((s) => SimpleDialogOption(
        onPressed: () { Navigator.pop(ctx); onSelect(s); },
        child: Text(s.name, style: const TextStyle(fontSize: 15)),
      )).toList(),
    ),
  );
}

Widget _QBtn(String l, Color c, VoidCallback t) => GestureDetector(
  onTap: t,
  child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(color: c.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.withOpacity(0.4))),
    child: Text(l, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c))));

Widget _CBadge(int n, Color c) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
  decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
  child: Text('$n', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c)));
