// lib/utils/csv_exporter.dart
import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../data/dao/dao.dart';
import '../data/models/models.dart';

class CsvExporter {
  static Future<String> exportStats(GroupModel g, List<Map<String,dynamic>> stats) async {
    final rows = <List<dynamic>>[
      ['EduTrack — Статистика посещаемости'],
      ['Группа: ${g.name}', 'Специальность: ${g.speciality}', '', '', '', '', '', '', ''],
      ['Дата: ${DateTime.now().toString().substring(0,10)}','','','','','','','',''],
      [],
      ['#','ФИО','ID','Всего','Присут.','Отсут.','Опозд.','Уважит.','%'],
    ];
    int i = 1;
    for (final s in stats) {
      rows.add([i++,
        '${s['last_name']} ${s['first_name']}', s['sid'] ?? '',
        s['total'] ?? 0, s['present'] ?? 0, s['absent'] ?? 0,
        s['late'] ?? 0, s['excused'] ?? 0,
        '${((s['pct'] as double?) ?? 0.0).toStringAsFixed(1)}%',
      ]);
    }
    return _write(rows, 'stats_${g.name}');
  }

  static Future<String> exportAttendance(GroupModel g, {String? from, String? to}) async {
    final dao  = AttendanceDao();
    final data = await dao.exportData(g.id!, from: from, to: to);
    final rows = <List<dynamic>>[
      ['EduTrack — Журнал посещаемости'],
      ['Группа: ${g.name}', '', '', '', '', '', ''],
      [],
      ['ФИО','ID','Дата','Время','Предмет','Статус','Примечание'],
    ];
    for (final r in data) {
      rows.add([r['name'], r['sid'], r['date'], r['time_slot'],
                r['subject'], _statusRu(r['status'] as String), r['note'] ?? '']);
    }
    return _write(rows, 'journal_${g.name}');
  }

  static Future<String> _write(List<List<dynamic>> rows, String name) async {
    final csv  = const ListToCsvConverter().convert(rows);
    final dir  = await getApplicationDocumentsDirectory();
    final date = DateTime.now().toString().substring(0, 10);
    final file = File('${dir.path}/edutrack_${name}_$date.csv');
    await file.writeAsString('\uFEFF$csv', encoding: utf8);
    return file.path;
  }

  static Future<void> share(String path, String subject) async =>
      Share.shareXFiles([XFile(path, mimeType: 'text/csv')], subject: subject);

  static String _statusRu(String s) {
    switch (s) {
      case 'present': return 'Присутствовал';
      case 'absent':  return 'Отсутствовал';
      case 'late':    return 'Опоздал';
      case 'excused': return 'Уважительная';
      default:        return s;
    }
  }
}
