// lib/ui/screens/admin_users_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override State<AdminUsersScreen> createState() => _AdminUsersState();
}

class _AdminUsersState extends State<AdminUsersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) =>
        context.read<AppProvider>().loadUsers());
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final prov     = context.watch<AppProvider>();
    final teachers = prov.users.where((u) => u.role == UserRole.teacher).toList();
    final students = prov.users.where((u) => u.role == UserRole.student).toList();
    final admins   = prov.users.where((u) => u.role == UserRole.admin).toList();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Управление аккаунтами'),
        actions: [
          IconButton(icon: const Icon(Icons.person_add_outlined),
              onPressed: _showAddDialog),
        ],
        bottom: TabBar(controller: _tabs, tabs: [
          Tab(text: 'Преподы (${teachers.length})'),
          Tab(text: 'Студенты (${students.length})'),
          Tab(text: 'Админы (${admins.length})'),
        ]),
      ),
      body: TabBarView(controller: _tabs, children: [
        _UserList(users: teachers, onDelete: (u) => _delete(prov, u)),
        _UserList(users: students, onDelete: (u) => _delete(prov, u)),
        _UserList(users: admins,   onDelete: (u) => _delete(prov, u)),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.person_add),
        label: const Text('Создать аккаунт'),
      ),
    );
  }

  void _delete(AppProvider prov, UserModel u) => showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Удалить аккаунт?'),
      content: Text('Удалить "${u.login}" (${u.fullName})?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context),
            child: const Text('Отмена')),
        TextButton(
          onPressed: () { prov.deleteUser(u.id!); Navigator.pop(context); },
          style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
          child: const Text('Удалить'),
        ),
      ],
    ),
  );

  void _showAddDialog() {
    final prov      = context.read<AppProvider>();
    final loginCtrl = TextEditingController();
    final passCtrl  = TextEditingController(text: '1234');
    final lastCtrl  = TextEditingController(); // Фамилия
    final firstCtrl = TextEditingController(); // Имя
    final midCtrl   = TextEditingController(); // Отчество
    UserRole role   = UserRole.student;
    int? selectedGroupId;

    showModalBottomSheet(
      context: context, isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, ss) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Создать аккаунт', style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w700)),
            IconButton(icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(ctx)),
          ]),
          const SizedBox(height: 12),

          // Роль
          const Text('Роль', style: TextStyle(fontSize: 12,
              fontWeight: FontWeight.w600, color: Colors.black54)),
          const SizedBox(height: 8),
          Row(children: [UserRole.student, UserRole.teacher, UserRole.admin]
              .map((r) => Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(
              onTap: () => ss(() => role = r),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: role == r ? AppTheme.primary : const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: role == r
                      ? AppTheme.primary : const Color(0xFFE0E7EF)),
                ),
                alignment: Alignment.center,
                child: Text(r.label, style: TextStyle(fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: role == r ? Colors.white : Colors.black54)),
              ),
            ),
          ))).toList()),
          const SizedBox(height: 14),

          // ФИО — отдельные поля
          Row(
            : [
            Expanded(child: _LF('Фамилия *', 'Ахметов', lastCtrl)),
            const SizedBox(width: 8),
            Expanded(child: _LF('Имя *', 'Арман', firstCtrl)),
          ]),
          const SizedBox(height: 8),
          _LF('Отчество', 'Бекович (необяз.)', midCtrl),
          const SizedBox(height: 10),

          // Логин
          _LF('Логин *', role == UserRole.student
              ? 'is204-007' : 'ivanov2', loginCtrl),
          const SizedBox(height: 8),
          _LF('Пароль *', '1234', passCtrl),

          // Группа (для студента или препода)
          if (role == UserRole.student || role == UserRole.teacher) ...[
            const SizedBox(height: 12),
            Text(role == UserRole.student
                ? 'Группа студента *' : 'Закреплённая группа *',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                    color: Colors.black54)),
            const SizedBox(height: 6),
            DropdownButtonFormField<int>(
              value: selectedGroupId,
              hint: const Text('Выберите группу'),
              isExpanded: true,
              decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10))),
              items: prov.groups.map((g) => DropdownMenuItem(
                  value: g.id, child: Text(g.name))).toList(),
              onChanged: (v) => ss(() => selectedGroupId = v),
            ),
          ],

          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () async {
              if (loginCtrl.text.isEmpty || passCtrl.text.isEmpty ||
                  lastCtrl.text.isEmpty || firstCtrl.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Заполните все обязательные поля'),
                    backgroundColor: AppTheme.danger));
                return;
              }
              if ((role == UserRole.student || role == UserRole.teacher)
                  && selectedGroupId == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Выберите группу'),
                    backgroundColor: AppTheme.warning));
                return;
              }

              final ln   = lastCtrl.text.trim();
              final fn   = firstCtrl.text.trim();
              final mn   = midCtrl.text.trim();
              final name = mn.isEmpty ? '$ln $fn' : '$ln $fn $mn';

              final ok = await prov.addUser(
                UserModel(
                  login:          loginCtrl.text.trim(),
                  password:       passCtrl.text.trim(),
                  role:           role,
                  fullName:       name,
                  groupId:        role == UserRole.student ? selectedGroupId : null,
                  teacherGroupId: role == UserRole.teacher ? selectedGroupId : null,
                ),
                firstName:  fn,
                lastName:   ln,
                middleName: mn,
              );

              if (ctx.mounted) Navigator.pop(ctx);

              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(prov.error ?? 'Ошибка создания аккаунта'),
                    backgroundColor: AppTheme.danger));
                prov.clearError();
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Аккаунт @${loginCtrl.text.trim()} создан!'),
                    backgroundColor: AppTheme.success));
              }
            },
            child: const Text('Создать аккаунт'),
          )),

          // Подсказка
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: const Color(0xFFE3F2FD),
                borderRadius: BorderRadius.circular(8)),
            child: const Text(
              'Студент автоматически добавляется в таблицу группы.\n'
              'Логин студента используется как ID для входа.',
              style: TextStyle(fontSize: 11, color: AppTheme.primary),
            ),
          ),
        ])),
      )),
    );
  }
}

class _UserList extends StatelessWidget {
  final List<UserModel> users;
  final Function(UserModel) onDelete;
  const _UserList({required this.users, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) return const Center(
        child: Text('Нет аккаунтов', style: TextStyle(color: Colors.black38)));

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: users.length,
      itemBuilder: (_, i) {
        final u = users[i];
        final roleColor = u.role == UserRole.admin   ? AppTheme.danger
            : u.role == UserRole.teacher ? AppTheme.primary
            : AppTheme.success;
        return Card(child: ListTile(
          leading: CircleAvatar(
            backgroundColor: roleColor.withOpacity(0.12),
            child: Text(
              u.fullName.isNotEmpty ? u.fullName[0].toUpperCase() : '?',
              style: TextStyle(fontWeight: FontWeight.w800, color: roleColor)),
          ),
          title: Text(u.fullName, style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600)),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('@${u.login}  ·  ${u.role.label}',
                style: const TextStyle(fontSize: 11)),
            if (u.groupId != null)
              _GroupChip(groupId: u.groupId!),
          ]),
          isThreeLine: u.groupId != null,
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline, size: 18, color: Colors.black38),
            onPressed: () => onDelete(u),
          ),
        ));
      },
    );
  }
}

class _GroupChip extends StatelessWidget {
  final int groupId;
  const _GroupChip({required this.groupId});
  @override
  Widget build(BuildContext context) {
    final prov   = context.watch<AppProvider>();
    final groups = prov.groups;
    final group  = groups.cast<GroupModel?>().firstWhere(
      (g) => g?.id == groupId, orElse: () => null);
    if (group == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
          color: AppTheme.secondary,
          borderRadius: BorderRadius.circular(6)),
      child: Text(group.name, style: const TextStyle(
          fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.primary)),
    );
  }
}

Widget _LF(String label, String hint, TextEditingController ctrl) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
          color: Colors.black54)),
      const SizedBox(height: 5),
      TextField(controller: ctrl, decoration: InputDecoration(hintText: hint)),
    ]);
