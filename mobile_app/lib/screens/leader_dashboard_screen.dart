import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/data_provider.dart';

class LeaderDashboardScreen extends ConsumerStatefulWidget {
  const LeaderDashboardScreen({super.key});

  @override
  _LeaderDashboardScreenState createState() => _LeaderDashboardScreenState();
}

class _LeaderDashboardScreenState extends ConsumerState<LeaderDashboardScreen> {
  int totalStudents = 0;
  int highRiskStudents = 0;
  double avgAttendance = 0.0;
  List<double> gradeRiskCounts = [0, 0, 0, 0, 0]; // Grade 1 to 5
  int interventionsCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLeaderMetrics();
  }

  Future<void> _loadLeaderMetrics() async {
    final db = await ref.read(databaseProvider);

    // 1. Total Students
    final totalResult = await db.rawQuery('SELECT COUNT(*) as count FROM students WHERE is_active = 1');
    final total = totalResult.first['count'] as int? ?? 0;

    // 2. High Risk Students
    final highRiskResult = await db.rawQuery('''
      SELECT COUNT(*) as count 
      FROM students s 
      JOIN risk_scores r ON s.student_id = r.student_id 
      WHERE r.computed_at = (
        SELECT MAX(r2.computed_at) 
        FROM risk_scores r2 
        WHERE r2.student_id = s.student_id
      ) AND r.risk_level = 'HIGH' AND s.is_active = 1
    ''');
    final high = highRiskResult.first['count'] as int? ?? 0;

    // 3. Average Attendance
    final attResult = await db.rawQuery('''
      SELECT AVG(CASE WHEN status IN ('present', 'late') THEN 1.0 ELSE 0.0 END) as avg_att
      FROM attendance
    ''');
    double attendance = 0.85; // Fallback default
    if (attResult.isNotEmpty && attResult.first['avg_att'] != null) {
      attendance = (attResult.first['avg_att'] as num).toDouble();
    }

    // 4. Risk level by Class (Grades 1 to 5)
    final List<double> gradeRisks = [0, 0, 0, 0, 0];
    for (int g = 1; g <= 5; g++) {
      final gradeResult = await db.rawQuery('''
        SELECT COUNT(*) as count 
        FROM students s 
        JOIN risk_scores r ON s.student_id = r.student_id 
        WHERE s.grade = ? AND r.risk_level = 'HIGH' AND s.is_active = 1
        AND r.computed_at = (SELECT MAX(r2.computed_at) FROM risk_scores r2 WHERE r2.student_id = s.student_id)
      ''', [g]);
      if (gradeResult.isNotEmpty) {
        gradeRisks[g - 1] = (gradeResult.first['count'] as int? ?? 0).toDouble();
      }
    }

    // 5. Interventions count
    final interResult = await db.rawQuery("SELECT COUNT(*) as count FROM recommendations WHERE status = 'tried'");
    final loggedInterventions = interResult.first['count'] as int? ?? 0;

    setState(() {
      totalStudents = total;
      highRiskStudents = high;
      avgAttendance = attendance;
      gradeRiskCounts = gradeRisks;
      interventionsCount = loggedInterventions;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('School Leader Dashboard')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('School Leader Dashboard', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1B2A4A),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildMetricsRow(),
          const SizedBox(height: 24),
          const Text('High Risk Count by Class (Grades 1-5)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          _buildClassRiskBarChart(),
          const SizedBox(height: 24),
          const Text('Teacher Engagement (Interventions)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          _buildEngagementList(),
        ],
      ),
    );
  }

  Widget _buildMetricsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _metricCard('Total Students', '$totalStudents', Colors.blue),
        _metricCard('High Risk', '$highRiskStudents', Colors.red),
        _metricCard('Avg Attendance', '${(avgAttendance * 100).toInt()}%', Colors.green),
      ],
    );
  }

  Widget _metricCard(String title, String value, Color color) {
    return Expanded(
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
              const SizedBox(height: 4),
              Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[700]), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClassRiskBarChart() {
    double maxVal = 10.0;
    for (var val in gradeRiskCounts) {
      if (val > maxVal) maxVal = val;
    }

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxVal + 2,
          barTouchData: BarTouchData(enabled: true),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  int gradeNum = value.toInt() + 1;
                  if (gradeNum >= 1 && gradeNum <= 5) {
                    return Text('Class $gradeNum');
                  }
                  return const Text('');
                },
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(gradeRiskCounts.length, (index) {
            return BarChartGroupData(
              x: index,
              barRods: [BarChartRodData(toY: gradeRiskCounts[index], color: Colors.red, width: 16, borderRadius: BorderRadius.circular(4))],
            );
          }),
        )
      ),
    );
  }

  Widget _buildEngagementList() {
    return Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Priya Teacher (Class 5A)'), 
            trailing: Text('$interventionsCount interventions logged'),
          ),
        ]
      )
    );
  }
}
