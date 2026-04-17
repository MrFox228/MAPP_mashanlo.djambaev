// lib/ui/screens/schedule_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});
  @override State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AppProvider>().reloadLessons()); }

  @override
  Widget build(BuildContext context) {
    final p     = context.watch<AppProvider>();
    final group = p.selectedGroup;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: Text(group != null ? 'Расписание · ${group.name}' : 'Расписание')),
      body: Column(children: [
        // Предметы
        _SubjectManager(subjects: p.subjects, groupId: group?.id, canEdit: p.canEdit),
        const Divider(height: 0),
        // Занятия
        Expanded(child: p.lessons.isEmpty
            ? const EmptyState(icon: Icons.calendar_today_outlined,
                message: 'Нет занятий.\nОни создаются при сохранении посещаемости.')
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: p.lessons.length,
                itemBuilder: (_, i) => _LessonCard(lesson: p.lessons[i],
                    subjects: p.subjects, canEdit: p.canEdit),
              )),
      ]),
    );
  }
}

class _SubjectManager extends StatelessWidget {
  final List<SubjectModel> subjects;
  final int? groupId;
  final bool canEdit;
  const _SubjectManager({required this.subjects, this.groupId, required this.canEdit});

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: Text('Предметы (${subjects.length})',
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
    trailing: canEdit ? IconButton(
      icon: const Icon(Icons.add, color: AppColors.primary),
      onPressed: () => _showAdd(context),
    ) : null,
    children: subjects.map((s) => ListTile(
      title: Text(s.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      subtitle: Text('${s.teacherName}  ·  ${s.hoursPerWeek} ч/нед'),
      trailing: canEdit ? PopupMenuButton<String>(
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'edit', child: Text('Изменить')),
          PopupMenuItem(value: 'del',  child: Text('Удалить', style: TextStyle(color: AppColors.danger))),
        ],
        onSelected: (v) { if (v == 'edit') _showEdit(context, s); else _del(context, s); },
      ) : null,
    )).toList(),
  );

  void _showAdd(BuildContext ctx) {
    final n = TextEditingController(), t = TextEditingController();
    int h = 2;
    showDialog(context: ctx, builder: (_) => StatefulBuilder(builder: (ctx, ss) => AlertDialog(
      title: const Text('Добавить предмет'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        LabelField('Название *', 'Математика', n),
        const SizedBox(height: 10),
        LabelField('Преподаватель *', 'Иванов И.И.', t),
        const SizedBox(height: 10),
        Row(children: [
          const Text('Часов в нед.: ', style: TextStyle(fontSize: 12)),
          ...([1,2,3,4].map((v) => Padding(padding: const EdgeInsets.only(left: 6),
            child: GestureDetector(onTap: () => ss(() => h = v),
              child: CircleAvatar(radius: 16,
                backgroundColor: h == v ? AppColors.primary : Colors.grey.shade200,
                child: Text('$v', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                    color: h == v ? Colors.white : Colors.black54))))))),
        ]),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
        ElevatedButton(
          onPressed: () async {
            if (n.text.isEmpty || t.text.isEmpty || groupId == null) return;
            await ctx.read<AppProvider>().addSubject(SubjectModel(
                name: n.text.trim(), groupId: groupId!,
                teacherName: t.text.trim(), hoursPerWeek: h));
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('Добавить')),
      ],
    )));
  }

  void _showEdit(BuildContext ctx, SubjectModel s) {
    final n = TextEditingController(text: s.name);
    final t = TextEditingController(text: s.teacherName);
    int h = s.hoursPerWeek;
    showDialog(context: ctx, builder: (_) => StatefulBuilder(builder: (ctx, ss) => AlertDialog(
      title: const Text('Изменить предмет'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        LabelField('Название', 'Математика', n),
        const SizedBox(height: 10),
        LabelField('Преподаватель', 'Иванов И.И.', t),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
        ElevatedButton(
          onPressed: () async {
            await ctx.read<AppProvider>().updateSubject(
                s.copyWith(name: n.text.trim(), teacherName: t.text.trim()));
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('Сохранить')),
      ],
    )));
  }

  void _del(BuildContext ctx, SubjectModel s) => showDialog(
    context: ctx,
    builder: (_) => AlertDialog(
      title: const Text('Удалить предмет?'),
      content: Text('«${s.name}» и все связанные данные будут удалены.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
        TextButton(onPressed: () { ctx.read<AppProvider>().deleteSubject(s.id!); Navigator.pop(ctx); },
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Удалить')),
      ],
    ),
  );
}

class _LessonCard extends StatelessWidget {
  final LessonModel lesson; final List<SubjectModel> subjects; final bool canEdit;
  const _LessonCard({required this.lesson, required this.subjects, required this.canEdit});

  @override
  Widget build(BuildContext context) {
    final sub = subjects.cast<SubjectModel?>().firstWhere(
        (s) => s?.id == lesson.subjectId, orElse: () => null);
    return Card(child: ListTile(
      leading: Container(
        width: 48, height: 48,
        decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(10)),
        alignment: Alignment.center,
        child: Text(DateFormat('d\nMMM','ru').format(lesson.date),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                color: AppColors.primary), textAlign: TextAlign.center),
      ),
      title: Text(sub?.name ?? 'Предмет', style: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600)),
      subtitle: Text('${lesson.timeSlot}${lesson.room.isNotEmpty ? '  ·  ${lesson.room}' : ''}'),
      trailing: canEdit ? PopupMenuButton<String>(
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'del', child: Text('Удалить', style: TextStyle(color: AppColors.danger))),
        ],
        onSelected: (_) => context.read<AppProvider>().deleteLesson(lesson.id!),
      ) : null,
    ));
  }
}
