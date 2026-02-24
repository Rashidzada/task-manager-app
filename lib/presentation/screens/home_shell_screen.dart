import 'package:daily_task_manager/presentation/screens/month_tab_screen.dart';
import 'package:daily_task_manager/presentation/screens/settings_screen.dart';
import 'package:daily_task_manager/presentation/screens/task_form_screen.dart';
import 'package:daily_task_manager/presentation/widgets/task_list_content.dart';
import 'package:daily_task_manager/application/controllers/task_filter_controller.dart';
import 'package:flutter/material.dart';

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  static const routeName = '/home';

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _selectedIndex = 0;

  final _pages = const [
    TaskListContent(
      scope: TaskListScope.today,
      showDashboard: true,
      showGreeting: true,
    ),
    TaskListContent(scope: TaskListScope.upcoming),
    MonthTabScreen(),
    TaskListContent(scope: TaskListScope.completed),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titleForIndex(_selectedIndex)),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () =>
                Navigator.of(context).pushNamed(SettingsScreen.routeName),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: IndexedStack(
          key: ValueKey(_selectedIndex),
          index: _selectedIndex,
          children: _pages,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).pushNamed(TaskFormScreen.routeName),
        icon: const Icon(Icons.add),
        label: const Text('Add Task'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.upcoming_outlined),
            selectedIcon: Icon(Icons.upcoming),
            label: 'Upcoming',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Month',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle),
            label: 'Completed',
          ),
        ],
      ),
    );
  }

  String _titleForIndex(int index) => switch (index) {
        0 => 'Daily Task Manager',
        1 => 'Upcoming',
        2 => 'Month',
        3 => 'Completed',
        _ => 'Daily Task Manager',
      };
}
