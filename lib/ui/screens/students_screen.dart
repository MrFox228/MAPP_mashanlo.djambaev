// lib/ui/screens/students_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';

class StudentsScreen extends StatefulWidget {
  final GroupModel group;
  const StudentsScreen({super.key, required this.group});
  @override State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final prov    = context.watch<AppProvider>();
    final isAdmin = prov.isAdmin;
    final List<StudentModel> all = prov.students
        .where((StudentModel s) =>
            s.fullName.toLowerCase().contains(_query) ||
            s.studentId.toLowerCase().contains(_query))
        .toList();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(widget.group.name),
        actions: [
          if (isAdmin)
            IconButton(icon: const Icon(Icons.person_add_outlined),
                onPressed: _showAddDialog),
        ],
      ),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12),
          child: TextField(controller: _searchCtrl,
            decoration: const InputDecoration(hintText: 'Поиск...',
                prefixIcon: Icon(Icons.search, size: 20)),
            onChanged: (v) => setState(() => _query = v.toLowerCase()),
          ),
        ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(children: [
            const Icon(Icons.people, size: 16, color: Colors.black45),
            const SizedBox(width: 6),
            Text('${all.length} студентов',
                style: const TextStyle(fontSize: 12, color: Colors.black45,
                    fontWeight: FontWeight.w600)),
          ]),
        ),
        const SizedBox(height: 8),
        Expanded(child: all.isEmpty
            ? const Center(child: Text('Нет студентов',
                style: TextStyle(color: Colors.black38)))
            : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: all.length,
                itemBuilder: (_, i) {
                  final StudentModel s = all[i];
                  return Card(child: ListTile(
                    leading: Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(width: 22, child: Text('${i + 1}',
                          style: const TextStyle(fontSize: 12, color: Colors.black45))),
                      const SizedBox(width: 6),
                      CircleAvatar(radius: 18,
                        backgroundColor: Colors.blue.withOpacity(0.12),
                        child: Text(s.initials, style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w800,
                            color: Colors.blue)),
                      ),
                    ]),
                    title: Text(s.fullName, style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(s.studentId,
                        style: const TextStyle(fontSize: 11)),
                    trailing: isAdmin
                        ? IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18,
                                color: Colors.black38),
                            onPressed: () =>
                                prov.deleteStudent(s.id!),
                          )
                        : null,
                  ));
                },
              )),
      ]),
      floatingActionButton: isAdmin
          ? FloatingActionButton(onPressed: _showAddDialog,
              child: const Icon(Icons.person_add))
          : null,
    );
  }

  void _showAddDialog() {
    final fCtrl = TextEditingController();
    final lCtrl = TextEditingController();
    final mCtrl = TextEditingController();
    final iCtrl = TextEditingController();

    showModalBottomSheet(
      context: context, isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Добавить студента', style: TextStyle(fontSize: 18,
              fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _F('Фамилия *', 'Ахметов', lCtrl)),
            const SizedBox(width: 10),
            Expanded(child: _F('Имя *', 'Арман', fCtrl)),
          ]),
          const SizedBox(height: 10),
          _F('Отчество', 'Бекович', mCtrl),
          const SizedBox(height: 10),
          _F('ID студента *', 'IS204-007', iCtrl),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () async {
              if (fCtrl.text.isEmpty || lCtrl.text.isEmpty || iCtrl.text.isEmpty) return;
              final ok = await context.read<AppProvider>().addStudent(StudentModel(
                  groupId: widget.group.id!, firstName: fCtrl.text.trim(),
                  lastName: lCtrl.text.trim(), middleName: mCtrl.text.trim(),
                  studentId: iCtrl.text.trim()));
              if (ctx.mounted) Navigator.pop(ctx);
              if (!ok && context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ID уже существует'),
                      backgroundColor: AppTheme.danger));
            },
            child: const Text('Добавить'),
          )),
        ]),
      ),
    );
  }
}

Widget _F(String label, String hint, TextEditingController ctrl) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
          color: Colors.black54)),
      const SizedBox(height: 5),
      TextField(controller: ctrl, decoration: InputDecoration(hintText: hint)),
    ]);
