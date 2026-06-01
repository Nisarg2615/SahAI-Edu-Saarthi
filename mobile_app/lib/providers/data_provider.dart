import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/sqlite_helper.dart';
import '../ai/risk_engine.dart';

class LocaleNotifier extends Notifier<String> {
  @override
  String build() => 'en';

  void changeLocale(String newLocale) {
    state = newLocale;
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, String>(LocaleNotifier.new);

// --- Database provider ---
final databaseProvider = Provider((ref) => DatabaseHelper.instance.database);

// --- Students provider ---
final studentsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final db = await ref.watch(databaseProvider);
  return await db.query('students');
});

// --- Risk engine provider ---
final riskEngineProvider = Provider((ref) => RiskEngine());

// --- Per-student risk score provider ---
final studentRiskProvider = FutureProvider.family<RiskResult, String>((ref, studentId) async {
  final riskEngine = ref.watch(riskEngineProvider);
  return riskEngine.computeRiskScore(studentId, 'T001');
});

// --- Assessments provider ---
final assessmentsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final db = await ref.watch(databaseProvider);
  return await db.query('assessments', orderBy: 'date_conducted DESC');
});
