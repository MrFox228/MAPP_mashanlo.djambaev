// lib/ui/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override State<DashboardScreen> createState() => _DashboardState();
}

class _DashboardState extends State<DashboardScreen> {
  List<Map<String,dynamic>> _stats = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final p = context.read<AppProvider>();
    if (p.isAdmin) await p.reloadUsers();
    final g = p.selectedGroup;
    if (g != null) {
      final s = await p.getGroupStats(g.id!);
      if (mounted) setState(() => _stats = s);
    }
  }

  double _pct(Map<String,dynamic> s) {
    final t = (s['total'] as int?) ?? 0;
    return t == 0 ? 0 : ((s['pct'] as double?) ?? 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final p    = context.watch<AppProvider>();
    final user = p.currentUser;
    if (user == null) return const Scaffold(body: LoadingOverlay());

    final today = DateFormat('d MMMM yyyy', 'ru').format(DateTime.now());
    final group = p.selectedGroup;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Row(children: [Icon(Icons.school, size: 22), SizedBox(width: 8), Text('EduTrack')]),
        actions: [
          Padding(padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => _showUserMenu(context, p),
              child: CircleAvatar(
                radius: 17, backgroundColor: Colors.white24,
                child: Text(
                  user.fullName.split(' ').where((w) => w.isNotEmpty)
                      .take(2).map((w) => w[0]).join().toUpperCase(),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          // Баннер
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primary],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_greeting(user), style: const TextStyle(
                  color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(today, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              if (group != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white24,
                      borderRadius: BorderRadius.circular(8)),
                  child: Text('Группа: ${group.name}  ·  ${p.students.length} студентов',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ],
            ]),
          ),
          const SizedBox(height: 16),

          // Статистика
          GridView.count(
            crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10,
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.55,
            children: p.isAdmin ? [
              StatCard(icon: Icons.group,    value: '${p.groups.length}', label: 'Групп',        color: AppColors.primary),
              StatCard(icon: Icons.people,   value: '${p.users.where((u) => u.role == UserRole.student).length}',  label: 'Студентов',    color: AppColors.success),
              StatCard(icon: Icons.school,   value: '${p.users.where((u) => u.role == UserRole.teacher).length}',  label: 'Преподавателей',color: AppColors.accent),
              StatCard(icon: Icons.warning,  value: '${_stats.where((s) => _pct(s) < 75).length}',label: 'Под риском',   color: AppColors.danger),
            ] : [
              StatCard(icon: Icons.people,   value: '${p.students.length}',  label: 'Студентов',    color: AppColors.primary),
              StatCard(icon: Icons.book,     value: '${p.subjects.length}',  label: 'Предметов',    color: AppColors.success),
              StatCard(icon: Icons.event,    value: '${p.lessons.length}',   label: 'Занятий',      color: AppColors.accent),
              StatCard(icon: Icons.warning,  value: '${_stats.where((s) => _pct(s) < 75).length}',label: 'Под риском',   color: AppColors.danger),
            ],
          ),

          // Риск-список
          if (_stats.isNotEmpty) ...[
            const SizedBox(height: 16),
            SectionTitle('⚠ Студенты под риском', trailing:
              Text('${_stats.where((s) => _pct(s) < 75).length} чел.',
                  style: const TextStyle(fontSize: 12, color: Colors.black45))),
            ..._stats.where((s) => _pct(s) < 75).map((s) => Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.danger.withOpacity(0.12),
                  child: Text('${s['last_name']}'[0], style: const TextStyle(
                      color: AppColors.danger, fontWeight: FontWeight.w800))),
                title: Text('${s['last_name']} ${s['first_name']}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: AttProgress(_pct(s)),
              ),
            )),
            if (_stats.where((s) => _pct(s) < 75).isEmpty)
              Card(child: ListTile(
                leading: const Icon(Icons.check_circle, color: AppColors.success),
                title: const Text('Нет студентов под риском',
                    style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600)),
              )),
          ],
        ]),
      ),
    );
  }

  String _greeting(UserModel u) {
    final h = DateTime.now().hour;
    final p = h < 12 ? 'Доброе утро' : h < 17 ? 'Добрый день' : 'Добрый вечер';
    return '$p, ${u.fullName.split(' ').take(2).join(' ')} 👋';
  }

  void _showUserMenu(BuildContext ctx, AppProvider p) {
    showModalBottomSheet(context: ctx,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
        builder: (_) => Padding(padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(leading: const Icon(Icons.logout, color: AppColors.danger),
              title: const Text('Выйти', style: TextStyle(color: AppColors.danger)),
              onTap: () { Navigator.pop(ctx); p.logout(); }),
          ])));
  }
}
