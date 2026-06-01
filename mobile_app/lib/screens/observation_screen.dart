import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../providers/data_provider.dart';


class ObservationScreen extends ConsumerStatefulWidget {
  final String studentId;
  final String studentName;

  const ObservationScreen({super.key, required this.studentId, required this.studentName});

  @override
  _ObservationScreenState createState() => _ObservationScreenState();
}

class _ObservationScreenState extends ConsumerState<ObservationScreen> {
  final TextEditingController _noteController = TextEditingController();
  bool _isLoading = false;
  
  final List<Map<String, dynamic>> _quickTags = [
    {"label": "😶 Not Participating", "value": "not_participating", "selected": false},
    {"label": "😕 Confused During Lesson", "value": "confused_during_lesson", "selected": false},
    {"label": "📚 Struggling with Reading", "value": "struggling_with_reading", "selected": false},
    {"label": "🔢 Struggling with Numbers", "value": "struggling_with_numbers", "selected": false},
    {"label": "🌟 Showed Improvement", "value": "showed_improvement", "selected": false},
    {"label": "❓ Needs Extra Help", "value": "needs_extra_help", "selected": false},
    {"label": "🗣️ Language Barrier", "value": "language_barrier", "selected": false},
  ];

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveObservation() async {
    final List<String> selectedTags = _quickTags
        .where((t) => t['selected'] == true)
        .map((t) => t['value'] as String)
        .toList();

    if (selectedTags.isEmpty && _noteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select at least one tag or add a note')));
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final db = await ref.read(databaseProvider);
    final String observationId = Uuid().v4();
    final String todayStr = DateTime.now().toIso8601String().split('T')[0];
    final riskEngine = ref.read(riskEngineProvider);

    final observationMap = {
      'observation_id': observationId,
      'student_id': widget.studentId,
      'teacher_id': 'T001',
      'date': todayStr,
      'tags': jsonEncode(selectedTags),
      'free_text': _noteController.text.trim(),
      'subject': 'General',
      'created_at': DateTime.now().toIso8601String()
    };

    await db.insert('observations', observationMap);

    await db.insert('sync_queue', {
      'sync_id': Uuid().v4(),
      'table_name': 'observations',
      'record_id': observationId,
      'operation': 'INSERT',
      'payload': jsonEncode(observationMap),
      'created_at': DateTime.now().toIso8601String()
    });

    // Recompute Risk
    await riskEngine.computeRiskScore(widget.studentId, 'T001');
    ref.invalidate(studentRiskProvider(widget.studentId));
    ref.invalidate(studentsProvider);

    if (!mounted) return;
    Navigator.pop(context);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Observation logged successfully')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Observation: ${widget.studentName}'),
        backgroundColor: const Color(0xFF1B2A4A),
        foregroundColor: Colors.white,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Quick-Flag Tags', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: _quickTags.map((tagObj) {
                    return FilterChip(
                      label: Text(tagObj['label']),
                      selected: tagObj['selected'],
                      selectedColor: const Color(0xFFFDECEA),
                      onSelected: (bool selected) {
                        setState(() {
                          tagObj['selected'] = selected;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _noteController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Additional Notes (Optional)',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saveObservation,
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2ECC71), padding: const EdgeInsets.symmetric(vertical: 16)),
                    child: const Text('Save Observation', style: TextStyle(fontSize: 18, color: Colors.white)),
                  ),
                )
              ],
            ),
          ),
    );
  }
}
