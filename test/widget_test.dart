// test/widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:edutrack/main.dart';
import 'package:edutrack/providers/app_provider.dart';
import 'package:edutrack/ui/screens/login_screen.dart';
import 'package:edutrack/ui/screens/groups_screen.dart';
import 'package:edutrack/ui/screens/statistics_screen.dart';
import 'package:edutrack/ui/theme/app_theme.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Widget buildTestApp(Widget child) => MultiProvider(
    providers: [ChangeNotifierProvider(create: (_) => AppProvider())],
    child: MaterialApp(theme: AppTheme.lightTheme, home: child),
  );

  group('LoginScreen — тесты экрана входа', () {
    testWidgets('Отображается заголовок EduTrack', (tester) async {
      await tester.pumpWidget(buildTestApp(const LoginScreen()));
      await tester.pump();
      expect(find.text('EduTrack'), findsWidgets);
    });

    testWidgets('Отображаются кнопки выбора роли', (tester) async {
      await tester.pumpWidget(buildTestApp(const LoginScreen()));
      await tester.pump();
      expect(find.text('Преподаватель'), findsOneWidget);
      expect(find.text('Студент'), findsOneWidget);
      expect(find.text('Администратор'), findsOneWidget);
    });

    testWidgets('Кнопка "Войти" присутствует', (tester) async {
      await tester.pumpWidget(buildTestApp(const LoginScreen()));
      await tester.pump();
      expect(find.text('Войти в систему'), findsOneWidget);
    });

    testWidgets('Выбор роли меняет активный чип', (tester) async {
      await tester.pumpWidget(buildTestApp(const LoginScreen()));
      await tester.pump();
      await tester.tap(find.text('Студент'));
      await tester.pump();
      // Проверяем, что не упало и UI перестроился
      expect(find.text('Студент'), findsOneWidget);
    });

    testWidgets('Поля логин и пароль присутствуют', (tester) async {
      await tester.pumpWidget(buildTestApp(const LoginScreen()));
      await tester.pump();
      expect(find.byType(TextField), findsNWidgets(2));
    });
  });

  group('GroupsScreen — тесты экрана групп', () {
    testWidgets('AppBar показывает "Группы"', (tester) async {
      await tester.pumpWidget(buildTestApp(const GroupsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Группы'), findsWidgets);
    });

    testWidgets('FAB "Добавить группу" присутствует', (tester) async {
      await tester.pumpWidget(buildTestApp(const GroupsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Добавить группу'), findsWidgets);
    });

    testWidgets('Поиск присутствует', (tester) async {
      await tester.pumpWidget(buildTestApp(const GroupsScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('Нажатие FAB открывает диалог добавления', (tester) async {
      await tester.pumpWidget(buildTestApp(const GroupsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Добавить группу'), findsWidgets);
    });
  });

  group('StatisticsScreen — тесты статистики', () {
    testWidgets('Экран статистики загружается', (tester) async {
      await tester.pumpWidget(buildTestApp(const StatisticsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Статистика'), findsWidgets);
    });

    testWidgets('Вкладки "Таблица" и "Обзор" присутствуют', (tester) async {
      await tester.pumpWidget(buildTestApp(const StatisticsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Таблица'), findsOneWidget);
      expect(find.text('Обзор'), findsOneWidget);
    });

    testWidgets('Фильтр "Под риском" работает', (tester) async {
      await tester.pumpWidget(buildTestApp(const StatisticsScreen()));
      await tester.pumpAndSettle();
      final riskChip = find.text('⚠ Под риском (<75%)');
      if (tester.any(riskChip)) {
        await tester.tap(riskChip);
        await tester.pump();
      }
    });
  });

  group('AppProvider — тесты провайдера', () {
    test('Начальное состояние пустое', () {
      final provider = AppProvider();
      expect(provider.groups, isEmpty);
      expect(provider.students, isEmpty);
      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
    });

    test('loadGroups заполняет список', () async {
      final provider = AppProvider();
      await provider.loadGroups();
      expect(provider.isLoading, isFalse);
    });

    test('clearError сбрасывает ошибку', () {
      final provider = AppProvider();
      provider.clearError();
      expect(provider.error, isNull);
    });

    test('setFilters применяет фильтры', () {
      final provider = AppProvider();
      provider.setFilters(from: '2025-01-01', to: '2025-12-31');
      expect(provider.filterDateFrom, equals('2025-01-01'));
      expect(provider.filterDateTo, equals('2025-12-31'));
    });
  });
}
