// lib/ui/screens/grades_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class GradesScreen extends StatefulWidget {
  const GradesScreen({super.key});
  @override State<GradesScreen> createState() => _GradesScreenState();
}

class _GradesScreenState extends State<GradesScreen> {
  SubjectModel? _sub;
  List<GradeModel> _grades = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final subs = context.read<AppProvider>().subjects;
      if (subs.isNotEmpty) { _sub = subs.first; _load(); }
    });
  }

  Future<void> _load() async {
    if (_sub == null) return;
    final p   = context.read<AppProvider>();
    final grp = p.selectedGroup;
    if (grp == null) return;
    setState(() => _loading = true);
    final g = await p.getGroupSubjectGrades(grp.id!, _sub!.id!);
    setState(() { _grades = g; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final p    = context.watch<AppProvider>();
    final subs = p.subjects;
    final group = p.selectedGroup;

    if (group == null) return Scaffold(
        appBar: AppBar(title: const Text('Оценки')),
        body: const EmptyState(icon: Icons.grade_outlined, message: 'Группа не выбрана'));

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: Text('Оценки · ${group.name}')),
      body: Column(children: [
        // Выбор предмета
        if (subs.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: subs.map((s) {
              final sel = _sub?.id == s.id;
              return Padding(padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () { setState(() { _sub = s; }); _load(); },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 130),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: sel ? AppColors.primary : AppColors.border),
                    ),
                    child: Text(s.name, style: TextStyle(fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: sel ? Colors.white : Colors.black54)),
                  ),
                ));
            }).toList()),
          )
        else
          Padding(padding: const EdgeInsets.all(12),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                const Icon(Icons.info_outline, color: AppColors.primary, size: 16),
                const SizedBox(width: 8),
                const Text('Нет предметов. Добавьте в Расписании.',
                    style: TextStyle(fontSize: 12, color: AppColors.primary)),
              ]),
            )),
        Expanded(child: _loading
            ? const LoadingOverlay()
            : p.students.isEmpty
                ? const EmptyState(icon: Icons.people_outline, message: 'Нет студентов')
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: p.students.length,
                    itemBuilder: (_, i) {
                      final s = p.students[i];
                      final sg = _grades.where((g) => g.studentId == s.id).toList();
                      return _StudentGradeCard(
                        student: s, grades: sg,
                        onAdd:    () => _showGradeDialog(s),
                        onEdit:   (g) => _showGradeDialog(s, existing: g),
                        onDelete: (g) => _deleteGrade(g),
                      );
                    }),
        ),
      ]),
    );
  }

  Future<void> _deleteGrade(GradeModel g) async {
    await context.read<AppProvider>().deleteGrade(g.id!);
    _load();
  }

  void _showGradeDialog(StudentModel student, {GradeModel? existing}) {
    int grade = existing?.grade ?? 5;
    GradeType type = existing?.gradeType ?? GradeType.current;
    DateTime date = existing?.date ?? DateTime.now();
    final noteCtrl = TextEditingController(text: existing?.note ?? '');

    showModalBottomSheet(
      context: context, isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, ss) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(existing == null ? 'Добавить оценку' : 'Изменить оценку',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              Text(student.shortName,
                  style: const TextStyle(fontSize: 13, color: Colors.black54)),
            ]),
            IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
          ]),
          const SizedBox(height: 4),
          // Предмет (показываем выбранный)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: AppColors.secondary,
                borderRadius: BorderRadius.circular(8)),
            child: Row(children: [
              const Icon(Icons.book, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(_sub?.name ?? 'Не выбран', style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
            ]),
          ),
          const SizedBox(height: 16),
          // Оценка
          const Text('Оценка', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [1,2,3,4,5].map((v) =>
            Padding(padding: const EdgeInsets.symmetric(horizontal: 6),
              child: GestureDetector(onTap: () => ss(() => grade = v),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  width: 46, height: 46,
                  decoration: BoxDecoration(
                    color: grade == v ? gradeColor(v) : const Color(0xFFF5F7FA),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: grade == v ? gradeColor(v) : AppColors.border, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text('$v', style: TextStyle(fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: grade == v ? Colors.white : Colors.black38)),
                )))).toList()),
          const SizedBox(height: 16),
          // Тип
          const Text('Тип оценки', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54)),
          const SizedBox(height: 8),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: GradeType.values.map((t) => SizedBox(width: 80,
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3),
              child: GestureDetector(onTap: () => ss(() => type = t),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: type == t ? AppColors.primary : const Color(0xFFF5F7FA),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: type == t ? AppColors.primary : AppColors.border),
                  ),
                  alignment: Alignment.center,
                  child: Text(t.label, style: TextStyle(fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: type == t ? Colors.white : Colors.black54)),
                ),
              )),
          )).toList())),
          const SizedBox(height: 14),
          // Дата
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context, initialDate: date,
                firstDate: DateTime(2020), lastDate: DateTime.now(),
                locale: const Locale('ru'),
              );
              if (picked != null) ss(() => date = picked);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: AppColors.bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border)),
              child: Row(children: [
                const Icon(Icons.calendar_today, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(DateFormat('d MMMM yyyy', 'ru').format(date),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          TextField(controller: noteCtrl,
              decoration: const InputDecoration(hintText: 'Примечание (необязательно)')),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () async {
              if (_sub == null) { Navigator.pop(ctx); return; }
              final p = context.read<AppProvider>();
              bool ok;
              if (existing == null) {
                ok = await p.addGrade(GradeModel(
                    studentId: student.id!, subjectId: _sub!.id!,
                    grade: grade, gradeType: type,
                    note: noteCtrl.text.trim(), date: date));
              } else {
                ok = await p.updateGrade(existing.copyWith(
                    grade: grade, gradeType: type,
                    note: noteCtrl.text.trim(), date: date));
              }
              if (ctx.mounted) Navigator.pop(ctx);
              if (ok) _load();
              else if (context.mounted)
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(p.error ?? 'Ошибка'),
                    backgroundColor: AppColors.danger));
            },
            child: Text(existing == null ? 'Добавить оценку' : 'Сохранить изменения'),
          )),
        ])),
      )),
    );
  }
}

class _StudentGradeCard extends StatelessWidget {
  final StudentModel student;
  final List<GradeModel> grades;
  final VoidCallback onAdd;
  final ValueChanged<GradeModel> onEdit, onDelete;
  const _StudentGradeCard({required this.student, required this.grades,
      required this.onAdd, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final avg = grades.isEmpty ? 0.0
        : grades.fold(0, (s, g) => s + g.grade) / grades.length;
    final c = avg > 0 ? gradeColor(avg.round()) : Colors.grey;

    return Card(child: Column(children: [
      ListTile(
        leading: CircleAvatar(
            backgroundColor: AppColors.secondary,
            child: Text(student.initials, style: const TextStyle(
                fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary))),
        title: Text(student.shortName, style: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600)),
        subtitle: Text('${grades.length} оценок' +
            (avg > 0 ? '  ·  Средняя: ${avg.toStringAsFixed(1)}' : ''),
            style: const TextStyle(fontSize: 11)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (avg > 0) Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: c.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10)),
            child: Text(avg.toStringAsFixed(1), style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, color: c))),
          const SizedBox(width: 4),
          IconButton(icon: const Icon(Icons.add_circle_outline,
              color: AppColors.primary, size: 24), onPressed: onAdd),
        ]),
      ),
      if (grades.isNotEmpty)
        Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Wrap(spacing: 6, runSpacing: 4,
            children: grades.map((g) => GestureDetector(
              onTap: () => onEdit(g),
              onLongPress: () => _confirmDelete(context, g),
              child: GradeChip(g.grade, label: g.gradeType.label),
            )).toList())),
    ]));
  }

  void _confirmDelete(BuildContext ctx, GradeModel g) => showDialog(
    context: ctx,
    builder: (_) => AlertDialog(
      title: const Text('Удалить оценку?'),
      content: Text('Оценка ${g.grade} (${g.gradeType.label}) от ${DateFormat('d MMM','ru').format(g.date)}'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
        TextButton(
          onPressed: () { Navigator.pop(ctx); onDelete(g); },
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          child: const Text('Удалить')),
      ],
    ),
  );
}
