// lib/ui/screens/statistics_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import '../../utils/csv_exporter.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});
  @override State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  GroupModel? _selGroup;
  List<Map<String,dynamic>> _stats = [];
  String _filter = 'all';
  String? _dateFrom, _dateTo;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _init() async {
    final p = context.read<AppProvider>();
    // Для преподавателя/студента — берём текущую группу
    // Для админа — если нет выбранной — берём первую
    GroupModel? g = p.selectedGroup;
    if (g == null && p.groups.isNotEmpty) {
      g = p.groups.first;
      // Для не-админа не переключаем selectedGroup, просто грузим статистику
    }
    if (g != null) await _loadFor(g);
  }

  Future<void> _loadFor(GroupModel g) async {
    setState(() { _selGroup = g; _loading = true; });
    final s = await context.read<AppProvider>()
        .getGroupStats(g.id!, from: _dateFrom, to: _dateTo);
    setState(() { _stats = s; _loading = false; });
  }

  double _pct(Map<String,dynamic> s) => (s['pct'] as double?) ?? 0.0;

  List<Map<String,dynamic>> get _filtered {
    if (_filter == 'risk') return _stats.where((s) => _pct(s) < 75).toList();
    if (_filter == 'good') return _stats.where((s) => _pct(s) >= 85).toList();
    return _stats;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(_selGroup != null ? 'Статистика · ${_selGroup!.name}' : 'Статистика'),
        actions: [
          IconButton(icon: const Icon(Icons.date_range_outlined), onPressed: _pickDates),
          if (_selGroup != null)
            IconButton(icon: const Icon(Icons.download_outlined), onPressed: _export),
          IconButton(icon: const Icon(Icons.refresh), onPressed: () {
            if (_selGroup != null) _loadFor(_selGroup!);
          }),
        ],
        bottom: TabBar(controller: _tabs, tabs: const [
          Tab(text: 'Таблица'), Tab(text: 'Обзор'),
        ]),
      ),
      body: Column(children: [
        // Выбор группы (только для админа)
        if (p.isAdmin && p.groups.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(children: p.groups.map((g) {
              final sel = _selGroup?.id == g.id;
              return Padding(padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(onTap: () => _loadFor(g),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 130),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                        color: sel ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: sel ? AppColors.primary : AppColors.border)),
                    child: Text(g.name, style: TextStyle(fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: sel ? Colors.white : Colors.black54)))));
            }).toList()),
          ),
        // Фильтры
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(children: [
            _FChip('Все', 'all', _filter, () => setState(() => _filter = 'all')),
            const SizedBox(width: 8),
            _FChip('⚠ < 75%', 'risk', _filter, () => setState(() => _filter = 'risk'), AppColors.danger),
            const SizedBox(width: 8),
            _FChip('✓ ≥ 85%', 'good', _filter, () => setState(() => _filter = 'good'), AppColors.success),
            if (_dateFrom != null) ...[
              const SizedBox(width: 8),
              Chip(
                label: Text('$_dateFrom — $_dateTo', style: const TextStyle(fontSize: 11)),
                onDeleted: () { setState(() { _dateFrom = null; _dateTo = null; }); if (_selGroup != null) _loadFor(_selGroup!); },
                deleteIcon: const Icon(Icons.close, size: 14),
              ),
            ],
          ]),
        ),
        // Сводка
        if (_stats.isNotEmpty)
          Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(children: [
              _Mini('${_filtered.length}', 'студентов', AppColors.primary),
              const SizedBox(width: 8),
              _Mini('${_filtered.where((s) => _pct(s) < 75).length}', 'под риском', AppColors.danger),
              const SizedBox(width: 8),
              _Mini('${_avg(_filtered).toStringAsFixed(1)}%', 'средняя', AppColors.success),
            ])),
        Expanded(child: _loading
            ? const LoadingOverlay()
            : _filtered.isEmpty
                ? const EmptyState(icon: Icons.bar_chart_outlined, message: 'Нет данных')
                : TabBarView(controller: _tabs, children: [
                    _TableTab(stats: _filtered, pctOf: _pct),
                    _OverviewTab(stats: _filtered, pctOf: _pct),
                  ])),
      ]),
    );
  }

  double _avg(List<Map<String,dynamic>> list) =>
      list.isEmpty ? 0 : list.fold(0.0, (a, s) => a + _pct(s)) / list.length;

  Future<void> _pickDates() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020), lastDate: DateTime.now(),
      locale: const Locale('ru'),
    );
    if (range != null) {
      setState(() {
        _dateFrom = range.start.toIso8601String().substring(0,10);
        _dateTo   = range.end.toIso8601String().substring(0,10);
      });
      if (_selGroup != null) _loadFor(_selGroup!);
    }
  }

  Future<void> _export() async {
    try {
      final path = await CsvExporter.exportStats(_selGroup!, _stats);
      await CsvExporter.share(path, 'Статистика ${_selGroup!.name}');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Ошибка: $e'), backgroundColor: AppColors.danger));
    }
  }
}

class _TableTab extends StatelessWidget {
  final List<Map<String,dynamic>> stats;
  final double Function(Map<String,dynamic>) pctOf;
  const _TableTab({required this.stats, required this.pctOf});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(12),
    child: Card(child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(AppColors.secondary),
        columnSpacing: 12,
        columns: const [
          DataColumn(label: Text('№', style: TextStyle(fontWeight: FontWeight.w700))),
          DataColumn(label: Text('ФИО', style: TextStyle(fontWeight: FontWeight.w700))),
          DataColumn(label: Text('Всего', style: TextStyle(fontWeight: FontWeight.w700))),
          DataColumn(label: Text('П', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.success))),
          DataColumn(label: Text('О', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.danger))),
          DataColumn(label: Text('З', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.warning))),
          DataColumn(label: Text('У', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary))),
          DataColumn(label: Text('%', style: TextStyle(fontWeight: FontWeight.w700))),
        ],
        rows: stats.asMap().entries.map((e) {
          final i = e.key + 1; final s = e.value;
          final pct = pctOf(s);
          final c = pct < 75 ? AppColors.danger : pct >= 85 ? AppColors.success : AppColors.warning;
          return DataRow(cells: [
            DataCell(Text('$i', style: const TextStyle(fontSize: 12, color: Colors.black45))),
            DataCell(SizedBox(width: 130, child: Text(
                '${s['last_name']} ${s['first_name']}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis))),
            DataCell(Text('${(s['total'] as int?) ?? 0}',
                style: const TextStyle(fontSize: 12))),
            DataCell(Text('${(s['present'] as int?) ?? 0}',
                style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700))),
            DataCell(Text('${(s['absent'] as int?) ?? 0}',
                style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700))),
            DataCell(Text('${(s['late'] as int?) ?? 0}',
                style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w700))),
            DataCell(Text('${(s['excused'] as int?) ?? 0}',
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700))),
            DataCell(Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Text('${pct.toStringAsFixed(1)}%', style: TextStyle(
                    color: c, fontWeight: FontWeight.w800, fontSize: 12)))),
          ]);
        }).toList(),
      ),
    )),
  );
}

class _OverviewTab extends StatelessWidget {
  final List<Map<String,dynamic>> stats;
  final double Function(Map<String,dynamic>) pctOf;
  const _OverviewTab({required this.stats, required this.pctOf});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(12),
    children: stats.map((s) {
      final pct = pctOf(s);
      final c = pct < 75 ? AppColors.danger : pct >= 85 ? AppColors.success : AppColors.warning;
      return Card(child: ListTile(
        leading: CircleAvatar(
            backgroundColor: c.withOpacity(0.12),
            child: Text('${s['last_name']}'[0],
                style: TextStyle(color: c, fontWeight: FontWeight.w800))),
        title: Text('${s['last_name']} ${s['first_name']}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        subtitle: AttProgress(pct),
      ));
    }).toList(),
  );
}

Widget _FChip(String l, String val, String cur, VoidCallback tap, [Color? c]) {
  final active = val == cur; final color = c ?? AppColors.primary;
  return GestureDetector(onTap: tap,
    child: AnimatedContainer(duration: const Duration(milliseconds: 120),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: active ? color.withOpacity(0.12) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: active ? color : AppColors.border),
      ),
      child: Text(l, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
          color: active ? color : Colors.black45))));
}

Widget _Mini(String v, String l, Color c) => Expanded(child: Container(
  padding: const EdgeInsets.symmetric(vertical: 8),
  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.border)),
  child: Column(children: [
    Text(v, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c)),
    Text(l, style: const TextStyle(fontSize: 10, color: Colors.black45)),
  ])));
