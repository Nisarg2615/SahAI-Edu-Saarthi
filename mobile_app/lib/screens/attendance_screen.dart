import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../providers/data_provider.dart';


class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  _AttendanceScreenState createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  List<Map<String, dynamic>> studentsList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    final db = await ref.read(databaseProvider);
    final List<Map<String, dynamic>> results = await db.query('students', where: 'is_active = 1');
    setState(() {
      studentsList = results.map((student) {
        return {
          'student_id': student['student_id'],
          'name': student['name'],
          'status': 'present'
        };
      }).toList();
      _isLoading = false;
    });
  }

  void _markAllPresent() {
    setState(() {
      for (var s in studentsList) {
        s['status'] = 'present';
      }
    });
  }

  Future<void> _submitAttendance() async {
    if (studentsList.isEmpty) return;

    setState(() {
      _isLoading = true;
    });

    final db = await ref.read(databaseProvider);
    final String todayStr = DateTime.now().toIso8601String().split('T')[0];
    final riskEngine = ref.read(riskEngineProvider);

    for (var s in studentsList) {
      final attendanceId = Uuid().v4();
      final record = {
        'attendance_id': attendanceId,
        'student_id': s['student_id'],
        'teacher_id': 'T001',
        'date': todayStr,
        'status': s['status'],
        'created_at': DateTime.now().toIso8601String()
      };

      // Write locally with conflict replace
      await db.insert('attendance', record, conflictAlgorithm: ConflictAlgorithm.replace);

      // Queue for sync
      await db.insert('sync_queue', {
        'sync_id': Uuid().v4(),
        'table_name': 'attendance',
        'record_id': attendanceId,
        'operation': 'INSERT',
        'payload': jsonEncode(record),
        'created_at': DateTime.now().toIso8601String()
      });

      // Recalculate Risk Score
      await riskEngine.computeRiskScore(s['student_id'], 'T001');
      ref.invalidate(studentRiskProvider(s['student_id']));
    }

    ref.invalidate(studentsProvider);

    if (!mounted) return;
    Navigator.pop(context);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Attendance submitted locally and risk scores updated')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Attendance · Class 5A', style: TextStyle(fontSize: 18, color: Colors.white)),
            Text('Today: ${DateTime.now().toLocal().toString().split(' ')[0]}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        backgroundColor: const Color(0xFF1B2A4A),
        foregroundColor: Colors.white,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                   width: double.infinity,
                   child: OutlinedButton.icon(
                     onPressed: _markAllPresent, 
                     icon: const Icon(Icons.check, color: Colors.green), 
                     label: const Text('Mark All Present'),
                     style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12))
                   ),
                ),
              ),
              Expanded(
                child: studentsList.isEmpty
                    ? const Center(child: Text('No active students found in class roster.'))
                    : ListView.builder(
                        itemCount: studentsList.length,
                        itemBuilder: (context, index) {
                          final student = studentsList[index];
                          return ListTile(
                            title: Text(student['name']),
                            trailing: SegmentedButton<String>(
                              segments: const <ButtonSegment<String>>[
                                ButtonSegment<String>(value: 'present', label: Text('Present'), icon: Icon(Icons.check_circle_outline)),
                                ButtonSegment<String>(value: 'absent', label: Text('Absent'), icon: Icon(Icons.cancel_outlined)),
                              ],
                              selected: <String>{student['status']},
                              onSelectionChanged: (Set<String> newSelection) {
                                setState(() {
                                  student['status'] = newSelection.first;
                                });
                              },
                              style: SegmentedButton.styleFrom(
                                selectedForegroundColor: Colors.white,
                                selectedBackgroundColor: student['status'] == 'present' ? const Color(0xFF2ECC71) : const Color(0xFFE74C3C),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submitAttendance,
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE87722), padding: const EdgeInsets.symmetric(vertical: 16)),
                    child: const Text('Submit Attendance', style: TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                ),
              ),
            ],
          )
    );
  }
}
