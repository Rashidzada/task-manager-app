import 'package:daily_task_manager/application/controllers/task_filter_controller.dart';
import 'package:daily_task_manager/presentation/screens/task_form_screen.dart';
import 'package:daily_task_manager/presentation/widgets/task_list_content.dart';
import 'package:flutter/material.dart';

class AllTasksScreen extends StatelessWidget {
  const AllTasksScreen({super.key});

  static const routeName = '/all-tasks';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All Tasks')),
      body: const TaskListContent(scope: TaskListScope.all),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).pushNamed(TaskFormScreen.routeName);
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Task'),
      ),
    );
  }
}
