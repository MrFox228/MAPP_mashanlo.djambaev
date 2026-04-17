// lib/ui/screens/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p    = context.watch<AppProvider>();
    final user = p.currentUser;
    if (user == null) return const Scaffold(body: LoadingOverlay());

    final rc = user.role == UserRole.admin   ? AppColors.danger
        : user.role == UserRole.teacher ? AppColors.primary
        : AppColors.success;

    final initials = user.fullName.split(' ')
        .where((w) => w.isNotEmpty).take(2).map((w) => w[0]).join().toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Профиль')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: Column(children: [
          CircleAvatar(radius: 46, backgroundColor: rc.withOpacity(0.12),
              child: Text(initials, style: TextStyle(
                  fontSize: 30, fontWeight: FontWeight.w800, color: rc))),
          const SizedBox(height: 12),
          Text(user.fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text('@${user.login}', style: const TextStyle(fontSize: 13, color: Colors.black45)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(color: rc.withOpacity(0.10),
                borderRadius: BorderRadius.circular(20)),
            child: Text(user.role.label, style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: rc))),
        ])),
        const SizedBox(height: 24),
        _Section('Аккаунт', [
          _Info(Icons.person_outline,  'Логин',  user.login),
          _Info(Icons.badge_outlined,  'Роль',   user.role.label),
          if (p.selectedGroup != null)
            _Info(Icons.group_outlined, 'Группа', p.selectedGroup?.name ?? ''),
          if (p.isStudent && p.currentStudent != null)
            _Info(Icons.credit_card, 'ID студента', p.currentStudent!.studentId),
        ]),
        const SizedBox(height: 12),
        _Section('Возможности', [
          if (user.role == UserRole.admin) ...[
            _Perm(Icons.group,           'Управление группами',      true),
            _Perm(Icons.people,          'Управление студентами',    true),
            _Perm(Icons.manage_accounts, 'Управление аккаунтами',    true),
            _Perm(Icons.bar_chart,       'Полная статистика',        true),
            _Perm(Icons.download,        'Экспорт CSV',              true),
            _Perm(Icons.book,            'Управление предметами',    true),
          ] else if (user.role == UserRole.teacher) ...[
            _Perm(Icons.check_circle,   'Отметка посещаемости',      true),
            _Perm(Icons.grade,          'Выставление оценок',        true),
            _Perm(Icons.bar_chart,      'Статистика своей группы',   true),
            _Perm(Icons.calendar_today, 'Управление расписанием',    true),
            _Perm(Icons.download,       'Экспорт CSV',               true),
            _Perm(Icons.group,          'Создание групп',            false),
          ] else ...[
            _Perm(Icons.visibility,     'Просмотр посещаемости',     true),
            _Perm(Icons.grade,          'Просмотр оценок',           true),
            _Perm(Icons.people,         'Статистика группы',         true),
            _Perm(Icons.edit,           'Изменение данных',          false),
          ],
        ]),
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: () => p.logout(),
          icon: const Icon(Icons.logout),
          label: const Text('Выйти из аккаунта'),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
        ),
        const SizedBox(height: 8),
        const Center(child: Text('EduTrack v2.0.0  ·  Колледж',
            style: TextStyle(fontSize: 11, color: Colors.black38))),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  final String title; final List<Widget> children;
  const _Section(this.title, this.children);
  @override Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(bottom: 8),
          child: Text(title, style: const TextStyle(fontSize: 12,
              fontWeight: FontWeight.w700, color: Colors.black45))),
      Card(child: Column(children: children)),
    ]);
}

class _Info extends StatelessWidget {
  final IconData icon; final String label, value;
  const _Info(this.icon, this.label, this.value);
  @override Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, size: 20, color: AppColors.primary),
    title: Text(label, style: const TextStyle(fontSize: 12, color: Colors.black45)),
    trailing: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)));
}

class _Perm extends StatelessWidget {
  final IconData icon; final String label; final bool ok;
  const _Perm(this.icon, this.label, this.ok);
  @override Widget build(BuildContext context) => ListTile(
    dense: true,
    leading: Icon(icon, size: 18, color: ok ? AppColors.primary : Colors.black26),
    title: Text(label, style: TextStyle(fontSize: 13,
        color: ok ? Colors.black87 : Colors.black38)),
    trailing: Icon(ok ? Icons.check_circle : Icons.cancel_outlined,
        size: 18, color: ok ? AppColors.success : Colors.black26));
}
