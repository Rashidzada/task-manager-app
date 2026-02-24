import 'package:daily_task_manager/domain/entities/task.dart';
import 'package:daily_task_manager/presentation/screens/all_tasks_screen.dart';
import 'package:daily_task_manager/presentation/screens/home_shell_screen.dart';
import 'package:daily_task_manager/presentation/screens/settings_screen.dart';
import 'package:daily_task_manager/presentation/screens/splash_screen.dart';
import 'package:daily_task_manager/presentation/screens/task_form_screen.dart';
import 'package:flutter/material.dart';

class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case SplashScreen.routeName:
        return _route(const SplashScreen(), settings);
      case HomeShellScreen.routeName:
        return _route(const HomeShellScreen(), settings);
      case AllTasksScreen.routeName:
        return _route(const AllTasksScreen(), settings);
      case TaskFormScreen.routeName:
        return _route(TaskFormScreen(task: settings.arguments as Task?), settings);
      case SettingsScreen.routeName:
        return _route(const SettingsScreen(), settings);
      default:
        return _route(const HomeShellScreen(), settings);
    }
  }

  static MaterialPageRoute<dynamic> _route(
    Widget child,
    RouteSettings settings,
  ) {
    return MaterialPageRoute<dynamic>(
      builder: (_) => child,
      settings: settings,
    );
  }
}
