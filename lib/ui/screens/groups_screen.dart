// lib/ui/screens/groups_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});
  @override State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final groups = p.groups.where((g) =>
        g.name.toLowerCase().contains(_q) ||
        g.speciality.toLowerCase().contains(_q)).toList();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Группы'),
        actions: [if (p.isAdmin) IconButton(icon: const Icon(Icons.add), onPressed: _showAdd)],
      ),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12),
          child: TextField(controller: _search,
            decoration: const InputDecoration(hintText: 'Поиск группы...', prefixIcon: Icon(Icons.search, size: 20)),
            onChanged: (v) => setState(() => _q = v.toLowerCase()))),
        Expanded(child: groups.isEmpty
            ? EmptyState(icon: Icons.group_outlined, message: 'Нет групп',
                actionLabel: p.isAdmin ? 'Добавить группу' : null, onAction: _showAdd)
            : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: groups.length,
                itemBuilder: (_, i) => _GroupCard(group: groups[i], isAdmin: p.isAdmin,
                  onTap: () => _openGroup(context, p, groups[i]),
                  onEdit: () => _showEdit(groups[i]),
                  onDelete: () => _confirmDelete(groups[i])),
              )),
      ]),
      floatingActionButton: p.isAdmin ? FloatingActionButton.extended(
        onPressed: _showAdd, icon: const Icon(Icons.add), label: const Text('Добавить группу')) : null,
    );
  }

  Future<void> _openGroup(BuildContext ctx, AppProvider p, GroupModel g) async {
    await p.selectGroup(g);
    if (!ctx.mounted) return;
    Navigator.push(ctx, MaterialPageRoute(builder: (_) => _StudentsPage(group: g)));
  }

  void _showAdd() => _showDialog(null);
  void _showEdit(GroupModel g) => _showDialog(g);

  void _showDialog(GroupModel? ex) {
    final n = TextEditingController(text: ex?.name);
    final s = TextEditingController(text: ex?.speciality);
    final c = TextEditingController(text: ex?.curator);
    int year = ex?.year ?? 1;
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, ss) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(ex == null ? 'Добавить группу' : 'Редактировать группу',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
          ]),
          const SizedBox(height: 12),
          LabelField('Название *', 'ИС-204', n),
          const SizedBox(height: 10),
          LabelField('Специальность *', 'Информационные системы', s),
          const SizedBox(height: 10),
          LabelField('Куратор *', 'Иванов И.И.', c),
          const SizedBox(height: 12),
          const Text('Курс', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54)),
          const SizedBox(height: 8),
          Row(children: List.generate(4, (i) => Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(onTap: () => ss(() => year = i+1),
              child: AnimatedContainer(duration: const Duration(milliseconds: 100),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: year == i+1 ? AppColors.primary : const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: year == i+1 ? AppColors.primary : AppColors.border)),
                alignment: Alignment.center,
                child: Text('${i+1} курс', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                    color: year == i+1 ? Colors.white : Colors.black54)))))))),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () async {
              if (n.text.isEmpty || s.text.isEmpty || c.text.isEmpty) return;
              final p = context.read<AppProvider>();
              final ok = ex == null
                  ? await p.addGroup(GroupModel(name: n.text.trim(), speciality: s.text.trim(), year: year, curator: c.text.trim()))
                  : await p.updateGroup(ex.copyWith(name: n.text.trim(), speciality: s.text.trim(), year: year, curator: c.text.trim()));
              if (ctx.mounted) Navigator.pop(ctx);
              if (!ok && context.mounted) _showError(p.error);
            },
            child: Text(ex == null ? 'Создать' : 'Сохранить'))),
        ]))),
    );
  }

  void _confirmDelete(GroupModel g) => showDialog(context: context,
    builder: (_) => AlertDialog(
      title: const Text('Удалить группу?'),
      content: Text('Группа «${g.name}» и все данные будут удалены.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
        TextButton(onPressed: () { context.read<AppProvider>().deleteGroup(g.id!); Navigator.pop(context); },
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Удалить')),
      ]));

  void _showError(String? msg) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg ?? 'Ошибка'), backgroundColor: AppColors.danger));
}

class _GroupCard extends StatelessWidget {
  final GroupModel group; final bool isAdmin;
  final VoidCallback onTap, onEdit, onDelete;
  const _GroupCard({required this.group, required this.isAdmin, required this.onTap, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    const palette = [Colors.blue, Colors.green, Colors.orange, Colors.purple, Colors.teal];
    final c = palette[group.name.hashCode.abs() % palette.length];
    return Card(child: InkWell(
      borderRadius: BorderRadius.circular(14), onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
        CircleAvatar(radius: 22, backgroundColor: c.withOpacity(0.15),
          child: Text(group.name.substring(0, 2),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c))),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(group.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          Text(group.speciality, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          Text('${group.year} курс  ·  ${group.curator}',
              style: const TextStyle(fontSize: 11, color: Colors.black45)),
        ])),
        if (isAdmin) PopupMenuButton<String>(
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit',   child: Row(children: [Icon(Icons.edit,   size:16), SizedBox(width:8), Text('Изменить')])),
            PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size:16, color: AppColors.danger), SizedBox(width:8), Text('Удалить', style: TextStyle(color: AppColors.danger))])),
          ],
          onSelected: (v) => v == 'edit' ? onEdit() : onDelete()),
      ])),
    ));
  }
}

// ── Страница студентов группы ─────────────────────────────────────────────────
class _StudentsPage extends StatelessWidget {
  final GroupModel group;
  const _StudentsPage({required this.group});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: Text('${group.name} · Студенты'),
        actions: [if (p.isAdmin) IconButton(icon: const Icon(Icons.person_add_outlined), onPressed: () => _showAdd(context, p))]),
      body: p.students.isEmpty
          ? EmptyState(icon: Icons.people_outline, message: 'Нет студентов',
              actionLabel: p.isAdmin ? 'Добавить' : null, onAction: () => _showAdd(context, p))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: p.students.length,
              itemBuilder: (_, i) {
                final s = p.students[i];
                return Card(child: ListTile(
                  leading: CircleAvatar(backgroundColor: AppColors.secondary,
                      child: Text(s.initials, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary))),
                  title: Text(s.fullName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: Text(s.studentId),
                  trailing: p.isAdmin ? IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.black38),
                    onPressed: () => p.deleteStudent(s.id!)) : null,
                ));
              }),
      floatingActionButton: p.isAdmin ? FloatingActionButton(
          onPressed: () => _showAdd(context, p),
          child: const Icon(Icons.person_add)) : null,
    );
  }

  void _showAdd(BuildContext ctx, AppProvider p) {
    final fn = TextEditingController(), ln = TextEditingController();
    final mn = TextEditingController(), id = TextEditingController();
    showModalBottomSheet(context: ctx, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (bctx) => Padding(
        padding: EdgeInsets.only(left:20, right:20, top:20, bottom: MediaQuery.of(bctx).viewInsets.bottom+20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Добавить студента', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: LabelField('Фамилия *', 'Ахметов', ln)),
            const SizedBox(width: 10),
            Expanded(child: LabelField('Имя *', 'Арман', fn)),
          ]),
          const SizedBox(height: 10),
          LabelField('Отчество', 'Бекович', mn),
          const SizedBox(height: 10),
          LabelField('ID студента *', 'is204-007', id),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () async {
              if (fn.text.isEmpty || ln.text.isEmpty || id.text.isEmpty) return;
              final ok = await p.addStudent(StudentModel(groupId: group.id!, firstName: fn.text.trim(),
                  lastName: ln.text.trim(), middleName: mn.text.trim(), studentId: id.text.trim()));
              if (bctx.mounted) Navigator.pop(bctx);
              if (!ok && ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text(p.error ?? 'Ошибка'), backgroundColor: AppColors.danger));
            },
            child: const Text('Добавить'))),
        ])));
  }
}
