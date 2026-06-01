import 'package:dio/dio.dart';
import '../database/sqlite_helper.dart';

class SyncApiService {
  final Dio _dio = Dio();
  // Using 127.0.0.1 for windows/chrome or 10.0.2.2 for android.
  final String _baseUrl = 'http://127.0.0.1:8000/v1/sync';

  Future<void> pushChanges() async {
    final db = await DatabaseHelper.instance.database;

    // Fetch all pending sync items
    final List<Map<String, dynamic>> queue = await db.query(
      'sync_queue',
      // Could filter out items exceeding max attempts or handle retries
    );

    if (queue.isEmpty) return;

    try {
      final response = await _dio.post(
        '$_baseUrl/push',
        data: {'changes': queue},
      );

      if (response.statusCode == 200) {
        // If push is successful, clear the synced records locally
        final ids = queue.map((e) => e['sync_id']).toList();
        final idPlaceholders = List.filled(ids.length, '?').join(',');

        await db.delete(
          'sync_queue',
          where: 'sync_id IN ($idPlaceholders)',
          whereArgs: ids,
        );

        print('Sync successful! Cleared \${ids.length} records from queue.');
      }
    } catch (e) {
      print('Sync push error: $e');
      // Update attempts count on failure
      for (var item in queue) {
        await db.update(
          'sync_queue',
          {
            'attempts': (item['attempts'] as int) + 1,
            'last_attempt': DateTime.now().toIso8601String(),
          },
          where: 'sync_id = ?',
          whereArgs: [item['sync_id']],
        );
      }
    }
  }
}
