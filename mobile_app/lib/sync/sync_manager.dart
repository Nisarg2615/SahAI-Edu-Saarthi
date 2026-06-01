import 'package:dio/dio.dart';
import 'package:sqflite/sqflite.dart';
import '../database/sqlite_helper.dart';

class SyncManager {
  final Dio dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8000/v1'));
  // Use 10.0.2.2 for Android Emulator, or localhost for local web/desktop

  Future<void> pushChanges() async {
    final db = await DatabaseHelper.instance.database;
    final List<Map<String, dynamic>> queue = await db.query('sync_queue');

    if (queue.isEmpty) {
      print('No local changes to sync.');
      return;
    }

    try {
      final response = await dio.post('/sync/push', data: {'changes': queue});
      
      if (response.statusCode == 200) {
        // Clear queue on success
        await db.delete('sync_queue');
        print('Sync pushed successfully.');
      }
    } catch (e) {
      print('Push sync failed: $e');
    }
  }

  Future<void> queueChange(String table, String recordId, String operation, Map<String, dynamic> payload) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert(
      'sync_queue',
      {
        'sync_id': DateTime.now().millisecondsSinceEpoch.toString(), // or generate proper uuid
        'table_name': table,
        'record_id': recordId,
        'operation': operation,
        'payload': payload.toString(), // Store JSON string
        'created_at': DateTime.now().toIso8601String()
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
