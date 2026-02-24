import 'package:daily_task_manager/data/models/task_entity.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

class IsarDatabaseService {
  const IsarDatabaseService();

  Future<Isar> open() async {
    final dir = await getApplicationSupportDirectory();
    return Isar.open(
      [TaskEntitySchema],
      directory: dir.path,
      name: 'daily_task_manager_db',
      inspector: false,
    );
  }
}
