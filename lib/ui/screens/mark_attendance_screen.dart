// lib/ui/screens/mark_attendance_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';

class MarkAttendanceScreen extends StatefulWidget {
  const MarkAttendanceScreen({super.key});
  @override State<MarkAttendanceScreen> createState() => _MarkState();
}

class _MarkState extends State<MarkAttendanceScreen> {
  final Map<int, AttendanceStatus> _marks = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<AppProvider>();
      for (final StudentModel s in prov.students) {
        if (s.id != null) _marks[s.id!] = AttendanceStatus.present;
      }
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov     = context.watch<AppProvider>();
    final List<StudentModel> students = prov.students;
    // Null-safe
    final group = prov.selectedGroup;
    final today = DateFormat('d MMMM yyyy', 'ru').format(DateTime.now());

    if (group == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Отметить посещаемость')),
        body: const Center(child: Text('Группа не выбрана',
            style: TextStyle(color: Colors.black38, fontSize: 16))),
      );
    }

    if (students.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('${group.name} · Посещаемость')),
        body: const Center(child: Text('В группе нет студентов',
            style: TextStyle(color: Colors.black38, fontSize: 16))),
      );
    }

    final pCount = _marks.values.where((v) => v == AttendanceStatus.present).length;
    final aCount = _marks.values.where((v) => v == AttendanceStatus.absent).length;
    final lCount = _marks.values.where((v) => v == AttendanceStatus.late).length;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Отметить посещаемость'),
          Text('${group.name} · $today',
              style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ]),
        actions: [IconButton(icon: const Icon(Icons.save_outlined),
            onPressed: _saving ? null : _save)],
      ),
      body: Column(children: [
        Container(color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            Expanded(child: _QBtn('✓ Все присутствуют', AppTheme.success,
                () => _markAll(AttendanceStatus.present, students))),
            const SizedBox(width: 8),
            Expanded(child: _QBtn('✗ Все отсутствуют', AppTheme.danger,
                () => _markAll(AttendanceStatus.absent, students))),
          ]),
        ),
        Container(color: const Color(0xFFF5F7FA),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(children: [
            _Leg('П', AppTheme.success), const SizedBox(width: 8),
            _Leg('О', AppTheme.danger),  const SizedBox(width: 8),
            _Leg('З', AppTheme.warning), const SizedBox(width: 8),
            _Leg('У', AppTheme.primary),
            const Spacer(),
            _CBadge(pCount, AppTheme.success),
            const SizedBox(width: 4),
            _CBadge(aCount, AppTheme.danger),
            const SizedBox(width: 4),
            _CBadge(lCount, AppTheme.warning),
          ]),
        ),
        const Divider(height: 0),
        Expanded(child: ListView.builder(
          itemCount: students.length,
          itemBuilder: (_, i) {
            final StudentModel s = students[i];
            if (s.id == null) return const SizedBox.shrink();
            final status = _marks[s.id] ?? AttendanceStatus.present;
            return Container(
              decoration: BoxDecoration(color: Colors.white,
                  border: Border(bottom: BorderSide(color: Colors.grey.shade100))),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(children: [
                SizedBox(width: 22, child: Text('${i + 1}',
                    style: const TextStyle(fontSize: 12, color: Colors.black38))),
                const SizedBox(width: 6),
                Expanded(child: Text(s.fullName,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                Row(children: AttendanceStatus.values.map((st) {
                  final active = status == st;
                  final c = StatusColors.forStatus(st.dbValue);
                  return Padding(padding: const EdgeInsets.only(left: 4),
                    child: GestureDetector(
                      onTap: () => setState(() => _marks[s.id!] = st),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 100),
                        width: 32, height: 28,
                        decoration: BoxDecoration(
                          color: active ? StatusColors.bgForStatus(st.dbValue)
                              : const Color(0xFFF5F7FA),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                              color: active ? c : const Color(0xFFE0E7EF),
                              width: active ? 1.5 : 1),
                        ),
                        alignment: Alignment.center,
                        child: Text(st.short, style: TextStyle(fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: active ? c : Colors.black38)),
                      ),
                    ),
                  );
                }).toList()),
              ]),
            );
          },
        )),
        SafeArea(child: Container(color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SizedBox(width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save),
              label: const Text('Сохранить посещаемость'),
            ),
          ),
        )),
      ]),
    );
  }

  void _markAll(AttendanceStatus st, List<StudentModel> students) {
    setState(() {
      for (final s in students) {
        if (s.id != null) _marks[s.id!] = st;
      }
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final prov  = context.read<AppProvider>();
    final group = prov.selectedGroup;
    if (group == null) { setState(() => _saving = false); return; }

    final subs  = prov.subjects;
    final subId = subs.isNotEmpty ? subs.first.id! : 1;

    final lesson = await prov.createLesson(LessonModel(
      subjectId: subId, groupId: group.id!,
      date: DateTime.now(), timeSlot: '09:40-11:10',
    ));

    await prov.saveAttendance(_marks.entries.map((e) =>
        AttendanceModel(lessonId: lesson.id!,
            studentId: e.key, status: e.value)).toList());

    setState(() => _saving = false);
    if (!mounted) return;

    showDialog(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.check_circle, color: AppTheme.success, size: 56),
        const SizedBox(height: 12),
        const Text('Сохранено!', style: TextStyle(fontSize: 20,
            fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Посещаемость ${group.name} отмечена.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54)),
      ]),
      actions: [TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Готово'))],
    ));
  }
}

Widget _QBtn(String l, Color c, VoidCallback t) => GestureDetector(onTap: t,
  child: Container(padding: const EdgeInsets.symmetric(vertical: 8),
    decoration: BoxDecoration(color: c.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.withOpacity(0.5))),
    alignment: Alignment.center,
    child: Text(l, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c))));

Widget _Leg(String code, Color c) => Row(mainAxisSize: MainAxisSize.min, children: [
  Container(width: 20, height: 18,
    decoration: BoxDecoration(color: c.withOpacity(0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: c.withOpacity(0.4))),
    alignment: Alignment.center,
    child: Text(code, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: c))),
]);

Widget _CBadge(int count, Color c) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
  decoration: BoxDecoration(color: c.withOpacity(0.1),
      borderRadius: BorderRadius.circular(6)),
  child: Text('$count', style: TextStyle(fontSize: 12,
      fontWeight: FontWeight.w800, color: c)));
