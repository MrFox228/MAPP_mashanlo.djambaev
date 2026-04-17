// lib/ui/screens/student_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

// ── Главная студента ──────────────────────────────────────────────────────────
class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});
  @override State<StudentHomeScreen> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHomeScreen> {
  List<Map<String,dynamic>> _history = [];
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) { _loaded = true; _load(); }
  }

  Future<void> _load() async {
    final p = context.read<AppProvider>();
    final st = p.currentStudent;
    if (st?.id == null) return;
    final h = await p.getStudentHistory(st!.id!);
    if (mounted) setState(() => _history = h);
  }

  @override
  Widget build(BuildContext context) {
    final p     = context.watch<AppProvider>();
    final st    = p.currentStudent;
    final group = p.selectedGroup;
    // Guard: if no student record found, don't show wrong data
    if (st == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Моя посещаемость')),
        body: const Center(child: Text('Данные не найдены. Обратитесь к администратору.',
            style: TextStyle(color: Colors.black38), textAlign: TextAlign.center)),
      );
    }

    final total = _history.length;
    final pres  = _history.where((h) => h['status'] == 'present').length;
    final late  = _history.where((h) => h['status'] == 'late').length;
    final pct   = total == 0 ? 0.0 : (pres + late) / total * 100;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Моя посещаемость'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)]),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          // Большая карточка посещаемости
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primary],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(children: [
              Text(p.currentUser?.fullName ?? '', style: const TextStyle(
                  color: Colors.white70, fontSize: 13), textAlign: TextAlign.center),
              if (group != null) Text('Группа: ${group.name}', style: const TextStyle(
                  color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 12),
              Text('${pct.toStringAsFixed(1)}%', style: const TextStyle(
                  color: Colors.white, fontSize: 52, fontWeight: FontWeight.w900)),
              const Text('посещаемость', style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 12),
              ClipRRect(borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(value: pct / 100, minHeight: 8,
                    backgroundColor: Colors.white24,
                    valueColor: AlwaysStoppedAnimation(
                        pct >= 75 ? Colors.greenAccent : Colors.redAccent))),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('0%', style: TextStyle(color: Colors.white38, fontSize: 10)),
                Text(pct < 75 ? '⚠ Ниже нормы 75%!' : '✓ В норме',
                    style: TextStyle(color: pct < 75 ? Colors.redAccent : Colors.greenAccent,
                        fontSize: 11, fontWeight: FontWeight.w700)),
                const Text('100%', style: TextStyle(color: Colors.white38, fontSize: 10)),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          // Мини-статистика
          Row(children: [
            _MiniCard('$total', 'Всего', AppColors.primary),
            const SizedBox(width: 8),
            _MiniCard('$pres', 'Присут.', AppColors.success),
            const SizedBox(width: 8),
            _MiniCard('${_history.where((h) => h['status']=='absent').length}', 'Пропущено', AppColors.danger),
            const SizedBox(width: 8),
            _MiniCard('$late', 'Опоздал', AppColors.warning),
          ]),
          const SizedBox(height: 14),
          // История
          const SectionTitle('История посещений'),
          if (_history.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(16),
                child: Text('Нет данных', style: TextStyle(color: Colors.black38))))
          else
            Card(child: Column(children: _history.take(50).map((h) {
              final st2 = h['status'] as String;
              final c = attColor(st2);
              return Column(children: [
                ListTile(dense: true,
                  leading: CircleAvatar(radius: 16, backgroundColor: attBg(st2),
                      child: Text(AttendanceStatusExt.fromDb(st2).short,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: c))),
                  title: Text(h['subject'] as String,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: Text('${h['date']}  ·  ${h['time_slot']}',
                      style: const TextStyle(fontSize: 11)),
                  trailing: AttChip(st2),
                ),
                const Divider(height: 0),
              ]);
            }).toList())),
        ]),
      ),
    );
  }
}

Widget _MiniCard(String v, String l, Color c) => Expanded(child: Container(
  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border)),
  child: Column(children: [
    FittedBox(fit: BoxFit.scaleDown,
      child: Text(v, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c))),
    FittedBox(fit: BoxFit.scaleDown,
      child: Text(l, style: const TextStyle(fontSize: 10, color: Colors.black45))),
  ])));

// ── Посещаемость студента ─────────────────────────────────────────────────────
class StudentAttendanceScreen extends StatelessWidget {
  const StudentAttendanceScreen({super.key});
  @override Widget build(BuildContext context) => const StudentHomeScreen();
}

// ── Оценки студента ───────────────────────────────────────────────────────────
class StudentGradesScreen extends StatefulWidget {
  const StudentGradesScreen({super.key});
  @override State<StudentGradesScreen> createState() => _StudentGradesState();
}

class _StudentGradesState extends State<StudentGradesScreen> {
  List<Map<String,dynamic>> _summary = [];
  List<GradeModel> _grades = [];
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) { _loaded = true; _load(); }
  }

  Future<void> _load() async {
    final p  = context.read<AppProvider>();
    final st = p.currentStudent;
    if (st == null || st.id == null) {
      // Нет записи студента — не загружаем чужие данные
      return;
    }
    final sum = await p.getStudentGradesSummary(st.id!);
    final g   = await p.getStudentGrades(st.id!);
    if (mounted) setState(() { _summary = sum; _grades = g; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Мои оценки'),
          actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)]),
      body: _summary.isEmpty && _grades.isEmpty
          ? const EmptyState(icon: Icons.grade_outlined, message: 'Нет оценок')
          : ListView(padding: const EdgeInsets.all(12), children: [
              // Средние по предметам
              ..._summary.map((s) {
                final avg = (s['avg'] as double?) ?? 0.0;
                final c = gradeColor(avg.round().clamp(1, 5));
                return Card(child: ListTile(
                  leading: Container(width: 42, height: 42,
                      decoration: BoxDecoration(color: c.withOpacity(0.12), shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: Text(avg.toStringAsFixed(1), style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800, color: c))),
                  title: Text(s['subject'] as String,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: Text('${(s['cnt'] as int?) ?? 0} оценок',
                      style: const TextStyle(fontSize: 11)),
                  trailing: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                      child: FittedBox(fit: BoxFit.scaleDown, child: Text(avg.toStringAsFixed(1), style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800, color: c)))),
                ));
              }),
              const SizedBox(height: 8),
              const SectionTitle('Все оценки'),
              Card(child: Column(children: _grades.take(50).map((g) {
                final c = g.color;
                return Column(children: [
                  ListTile(
                    leading: GradeChip(g.grade, label: g.gradeType.label),
                    title: Text(g.gradeType.label, style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(DateFormat('d MMMM yyyy','ru').format(g.date),
                        style: const TextStyle(fontSize: 11)),
                    trailing: g.note.isNotEmpty
                        ? SizedBox(width: 80,child: Text(g.note, style: const TextStyle(fontSize: 11, color: Colors.black45)))
                        : null,
                  ),
                  const Divider(height: 0),
                ]);
              }).toList())),
            ]),
    );
  }
}

// ── Группа студента ───────────────────────────────────────────────────────────
class StudentGroupScreen extends StatefulWidget {
  const StudentGroupScreen({super.key});
  @override State<StudentGroupScreen> createState() => _StudentGroupState();
}

class _StudentGroupState extends State<StudentGroupScreen> {
  List<Map<String,dynamic>> _stats = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final p = context.read<AppProvider>();
    final g = p.selectedGroup;
    if (g == null) return;
    final s = await p.getGroupStats(g.id!);
    if (mounted) setState(() => _stats = s);
  }

  @override
  Widget build(BuildContext context) {
    final p     = context.watch<AppProvider>();
    final group = p.selectedGroup;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: Text(group != null ? 'Группа ${group.name}' : 'Моя группа')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        if (group != null) ...[
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
            Row(children: [
              const Icon(Icons.group, color: AppColors.primary, size: 20), const SizedBox(width: 8),
              Text(group.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.school_outlined, size: 16, color: Colors.black38), const SizedBox(width: 6),
              Text(group.speciality, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.person_outline, size: 16, color: Colors.black38), const SizedBox(width: 6),
              Text('Куратор: ${group.curator}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.people_outline, size: 16, color: Colors.black38), const SizedBox(width: 6),
              Text('${p.students.length} студентов · ${group.year} курс',
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
          ]))),
          const SizedBox(height: 8),
        ],
        const SectionTitle('Посещаемость группы'),
        if (_stats.isEmpty)
          const EmptyState(icon: Icons.bar_chart_outlined, message: 'Нет данных')
        else
          Card(child: Column(children: _stats.map((s) {
            final pct = (s['pct'] as double?) ?? 0.0;
            final c = pct < 75 ? AppColors.danger : pct >= 85 ? AppColors.success : AppColors.warning;
            return Column(children: [
              ListTile(dense: true,
                leading: CircleAvatar(radius: 16, backgroundColor: c.withOpacity(0.12),
                    child: Text('${s['last_name']}'[0],
                        style: TextStyle(color: c, fontWeight: FontWeight.w800))),
                title: Text('${s['last_name']} ${s['first_name']}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: LinearProgressIndicator(value: pct / 100, minHeight: 3,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation(c)),
                trailing: Text('${pct.toStringAsFixed(0)}%',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c)),
              ),
              const Divider(height: 0),
            ]);
          }).toList())),
      ]),
    );
  }
}
