import '../database/sqlite_helper.dart';

class RecommendationEngine {
  final DatabaseHelper dbHelper = DatabaseHelper.instance;

  Future<List<Map<String, dynamic>>> getRecommendations(String studentId, int studentGrade, String primaryLanguage, List<String> gapTypes) async {
    final db = await dbHelper.database;
    List<Map<String, dynamic>> recommendations = [];
    Set<String> seenIds = {};

    for (String gap in gapTypes.take(3)) {
      final List<Map<String, dynamic>> activities = await db.query(
        'activity_library',
        where: 'gap_type LIKE ? AND grade_min <= ? AND grade_max >= ?',
        whereArgs: ['%$gap%', studentGrade, studentGrade],
        orderBy: 'effectiveness_votes DESC',
        limit: 2,
      );

      for (var activity in activities) {
        String actId = activity['activity_id'];
        if (!seenIds.contains(actId)) {
          seenIds.add(actId);
          // Simple JSON array check fallback if language not strictly parsed
          // Ideally parse 'languages' format
          if (activity['languages'].toString().contains(primaryLanguage)) {
             recommendations.add(activity);
          }
        }
      }
    }
    return recommendations.take(3).toList();
  }
}
