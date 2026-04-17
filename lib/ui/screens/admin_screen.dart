// lib/ui/screens/admin_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AppProvider>().reloadUsers());
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final teachers = p.users.where((u) => u.role == UserRole.teacher).toList();
    final students = p.users.where((u) => u.role == UserRole.student).toList();
    final admins   = p.users.where((u) => u.role == UserRole.admin).toList();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Аккаунты'),
        actions: [IconButton(icon: const Icon(Icons.person_add_outlined), onPressed: _showCreate)],
        bottom: TabBar(controller: _tabs, tabs: [
          Tab(text: 'Преподы (${teachers.length})'),
          Tab(text: 'Студенты (${students.length})'),
          Tab(text: 'Админы (${admins.length})'),
        ]),
      ),
      body: TabBarView(controller: _tabs, children: [
        _UserList(users: teachers, groups: p.groups, onDelete: (u) => _delete(p, u)),
        _UserList(users: students, groups: p.groups, onDelete: (u) => _delete(p, u)),
        _UserList(users: admins,   groups: p.groups, onDelete: (u) => _delete(p, u)),
      ]),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: _showCreate, icon: const Icon(Icons.person_add), label: const Text('Создать')),
    );
  }

  void _delete(AppProvider p, UserModel u) => showDialog(context: context,
    builder: (_) => AlertDialog(
      title: const Text('Удалить аккаунт?'),
      content: Text('@${u.login} — ${u.fullName}'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
        TextButton(onPressed: () { p.deleteUser(u.id!); Navigator.pop(context); },
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Удалить')),
      ]));

  void _showCreate() {
    final p = context.read<AppProvider>();
    final loginCtrl = TextEditingController();
    final passCtrl  = TextEditingController(text: '1234');
    final lastCtrl  = TextEditingController();
    final firstCtrl = TextEditingController();
    final midCtrl   = TextEditingController();
    UserRole role   = UserRole.student;
    int? gid;

    showModalBottomSheet(context: context, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, ss) => Padding(
        padding: EdgeInsets.only(left:20, right:20, top:20, bottom: MediaQuery.of(ctx).viewInsets.bottom+20),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Создать аккаунт', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
          ]),
          const SizedBox(height: 12),
          // Роль
          const Text('Роль', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54)),
          const SizedBox(height: 8),
          Row(children: UserRole.values.map((r) => Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(onTap: () => ss(() => role = r),
              child: AnimatedContainer(duration: const Duration(milliseconds: 100),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: role == r ? AppColors.primary : const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: role == r ? AppColors.primary : AppColors.border)),
                alignment: Alignment.center,
                child: Text(r.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                    color: role == r ? Colors.white : Colors.black54))))))).toList()),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: LabelField('Фамилия *', 'Ахметов', lastCtrl)),
            const SizedBox(width: 8),
            Expanded(child: LabelField('Имя *', 'Арман', firstCtrl)),
          ]),
          const SizedBox(height: 8),
          LabelField('Отчество', 'Бекович', midCtrl),
          const SizedBox(height: 10),
          LabelField('Логин *', role == UserRole.student ? 'is204-007' : 'ivanov2', loginCtrl),
          const SizedBox(height: 8),
          LabelField('Пароль *', '1234', passCtrl),
          if (role == UserRole.student || role == UserRole.teacher) ...[
            const SizedBox(height: 12),
            Text(role == UserRole.student ? 'Группа студента *' : 'Группа преподавателя *',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54)),
            const SizedBox(height: 6),
            DropdownButtonFormField<int>(
              value: gid, hint: const Text('Выберите группу'),
              isExpanded: true,
              decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
              items: p.groups.map((g) => DropdownMenuItem(value: g.id, child: Text(g.name))).toList(),
              onChanged: (v) => ss(() => gid = v)),
          ],
          const SizedBox(height: 16),
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(
              color: AppColors.secondary, borderRadius: BorderRadius.circular(8)),
            child: const Text('Студент автоматически добавляется в список группы. Логин = ID для входа.',
                style: TextStyle(fontSize: 11, color: AppColors.primary))),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () async {
              if (loginCtrl.text.isEmpty || passCtrl.text.isEmpty ||
                  lastCtrl.text.isEmpty || firstCtrl.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Заполните все обязательные поля'),
                    backgroundColor: AppColors.warning));
                return;
              }
              if ((role == UserRole.student || role == UserRole.teacher) && gid == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Выберите группу'), backgroundColor: AppColors.warning));
                return;
              }
              final ln = lastCtrl.text.trim(), fn = firstCtrl.text.trim(), mn = midCtrl.text.trim();
              final name = mn.isEmpty ? '$ln $fn' : '$ln $fn $mn';
              final ok = await p.addUser(
                UserModel(login: loginCtrl.text.trim(), password: passCtrl.text.trim(),
                    role: role, fullName: name,
                    groupId: role == UserRole.student ? gid : null,
                    teacherGroupId: role == UserRole.teacher ? gid : null),
                firstName: fn, lastName: ln, middleName: mn,
              );
              if (ctx.mounted) Navigator.pop(ctx);
              if (ok && context.mounted)
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Аккаунт @${loginCtrl.text.trim()} создан!'),
                    backgroundColor: AppColors.success));
              else if (!ok && context.mounted)
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(p.error ?? 'Ошибка'), backgroundColor: AppColors.danger));
            },
            child: const Text('Создать аккаунт'))),
        ])))));
  }
}

class _UserList extends StatelessWidget {
  final List<UserModel> users; final List<GroupModel> groups;
  final Function(UserModel) onDelete;
  const _UserList({required this.users, required this.groups, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) return const EmptyState(icon: Icons.people_outline, message: 'Нет аккаунтов');
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: users.length,
      itemBuilder: (_, i) {
        final u = users[i];
        final rc = u.role == UserRole.admin ? AppColors.danger
            : u.role == UserRole.teacher ? AppColors.primary : AppColors.success;
        final g = _groupName(u);
        return Card(child: ListTile(
          leading: CircleAvatar(backgroundColor: rc.withOpacity(0.12),
              child: Text(u.fullName.isNotEmpty ? u.fullName[0] : '?',
                  style: TextStyle(fontWeight: FontWeight.w800, color: rc))),
          title: Text(u.fullName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('@${u.login}  ·  ${u.role.label}', style: const TextStyle(fontSize: 11)),
            if (g.isNotEmpty) Text(g, style: TextStyle(fontSize: 11, color: rc, fontWeight: FontWeight.w600)),
          ]),
          isThreeLine: g.isNotEmpty,
          trailing: IconButton(icon: const Icon(Icons.delete_outline, size: 18, color: Colors.black38),
              onPressed: () => onDelete(u)),
        ));
      });
  }

  String _groupName(UserModel u) {
    final gid = u.groupId ?? u.teacherGroupId;
    if (gid == null) return '';
    try { return groups.firstWhere((g) => g.id == gid).name; } catch (_) { return ''; }
  }
}
