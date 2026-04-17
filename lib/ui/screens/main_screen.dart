// lib/ui/screens/main_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../data/models/models.dart';
import 'dashboard_screen.dart';
import 'groups_screen.dart';
import 'attendance_screen.dart';
import 'grades_screen.dart';
import 'statistics_screen.dart';
import 'schedule_screen.dart';
import 'admin_screen.dart';
import 'student_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _idx = 0;

  List<_Tab> _tabs(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return [
          _Tab(Icons.dashboard_outlined,      Icons.dashboard,      'Главная',   const DashboardScreen()),
          _Tab(Icons.group_outlined,           Icons.group,          'Группы',    const GroupsScreen()),
          _Tab(Icons.bar_chart_outlined,       Icons.bar_chart,      'Статистика',const StatisticsScreen()),
          _Tab(Icons.manage_accounts_outlined, Icons.manage_accounts,'Аккаунты',  const AdminScreen()),
          _Tab(Icons.person_outline,           Icons.person,         'Профиль',   const ProfileScreen()),
        ];
      case UserRole.teacher:
        return [
          _Tab(Icons.dashboard_outlined,   Icons.dashboard,    'Главная',    const DashboardScreen()),
          _Tab(Icons.check_circle_outline, Icons.check_circle, 'Посещаемость',const AttendanceScreen()),
          _Tab(Icons.grade_outlined,       Icons.grade,        'Оценки',     const GradesScreen()),
          _Tab(Icons.calendar_today_outlined,Icons.calendar_today,'Расписание',const ScheduleScreen()),
          _Tab(Icons.person_outline,       Icons.person,       'Профиль',    const ProfileScreen()),
        ];
      case UserRole.student:
        return [
          _Tab(Icons.home_outlined,        Icons.home,         'Главная',    const StudentHomeScreen()),
          // _Tab(Icons.fact_check_outlined,  Icons.fact_check,   'Посещаемость',const StudentAttendanceScreen()),
          _Tab(Icons.grade_outlined,       Icons.grade,        'Оценки',     const StudentGradesScreen()),
          _Tab(Icons.people_outlined,      Icons.people,       'Группа',     const StudentGroupScreen()),
          _Tab(Icons.person_outline,       Icons.person,       'Профиль',    const ProfileScreen()),
        ];
    }
  } 

  @override
  Widget build(BuildContext context) {
    final role  = context.watch<AppProvider>().role;
    final tabs  = _tabs(role);
    final idx   = _idx.clamp(0, tabs.length - 1);

    return Scaffold(
      body: IndexedStack(index: idx, children: tabs.map((t) => t.screen).toList()),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: idx,
        onTap: (i) => setState(() => _idx = i),
        items: tabs.map((t) => BottomNavigationBarItem(
          icon: Icon(t.iconOff), activeIcon: Icon(t.iconOn), label: t.label,
        )).toList(),
      ),
    );
  }
}

class _Tab { final IconData iconOff, iconOn; final String label; final Widget screen;
  const _Tab(this.iconOff, this.iconOn, this.label, this.screen); }
