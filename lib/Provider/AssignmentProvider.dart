import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import 'Model.dart';

class AssignmentProvider extends ChangeNotifier {
  final List<Batch> _batches = [];
  final List<AssignmentRecord> _records = [];
  int _nextBatchId = 1;
  int _nextStudentId = 1;

  List<Batch> get batches => List.unmodifiable(_batches);

  // Create a new batch
  void createBatch(String batchName) {
    final batch = Batch(
      id: _nextBatchId++,
      name: batchName,
      students: [],
    );
    _batches.add(batch);
    notifyListeners();
  }

  // Add student to batch by roll number (from scanner)
  bool addStudentToBatch(int batchId, String rollNo, {String? customName}) {
    final batchIndex = _batches.indexWhere((b) => b.id == batchId);
    if (batchIndex == -1) return false;

    // Check if student already exists in this batch
    final existingStudents = _batches[batchIndex].students
        .where((s) => s.rollNo == rollNo);
    final existingStudent = existingStudents.isNotEmpty ? existingStudents.first : null;
    
    if (existingStudent != null) {
      // Student already exists, don't add duplicate
      return false;
    }

    final student = Student(
      id: _nextStudentId++,
      name: customName ?? _generateNameFromRollNo(rollNo),
      rollNo: rollNo,
    );

    _batches[batchIndex].students.add(student);
    notifyListeners();
    return true;
  }

  // Update student name
  void updateStudentName(int batchId, int studentId, String newName) {
    final batches = _batches.where((b) => b.id == batchId);
    final batch = batches.isNotEmpty ? batches.first : null;
    if (batch == null) return;

    final studentIndex = batch.students.indexWhere((s) => s.id == studentId);
    if (studentIndex == -1) return;

    final oldStudent = batch.students[studentIndex];
    final updatedStudent = Student(
      id: oldStudent.id,
      name: newName,
      rollNo: oldStudent.rollNo,
      createdAt: oldStudent.createdAt,
    );

    batch.students[studentIndex] = updatedStudent;
    notifyListeners();
  }

  // Delete batch
  void deleteBatch(int batchId) {
    _batches.removeWhere((b) => b.id == batchId);
    _records.removeWhere((r) => r.batchId == batchId);
    notifyListeners();
  }

  // Remove student from batch
  void removeStudentFromBatch(int batchId, int studentId) {
    final batches = _batches.where((b) => b.id == batchId);
    final batch = batches.isNotEmpty ? batches.first : null;
    if (batch == null) return;

    batch.students.removeWhere((s) => s.id == studentId);
    _records.removeWhere((r) => r.batchId == batchId && r.studentId == studentId);
    notifyListeners();
  }

  // Generate name from roll number
  String _generateNameFromRollNo(String rollNo) {
    // For now, return a placeholder name that can be edited later
    return "Student ${rollNo.split('-').last}";
  }

  List<Student> studentsOfBatch(int batchId) =>
      _batches.firstWhere((b) => b.id == batchId).students;

  // Utility to normalize date to midnight so same-day matches work
  DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  AssignmentRecord getOrCreateRecord({
    required int batchId,
    required int studentId,
    required DateTime date,
  }) {
    final day = _day(date);
    try {
      return _records.firstWhere(
        (r) =>
            r.batchId == batchId &&
            r.studentId == studentId &&
            _day(r.date) == day,
      );
    } catch (_) {
      final rec = AssignmentRecord(
        batchId: batchId,
        studentId: studentId,
        date: day,
        completed: false,
        assignmentNumbers: [],
      );
      _records.add(rec);
      return rec;
    }
  }

  void updateRecord({
    required int batchId,
    required int studentId,
    required DateTime date,
    required List<String> assignmentNumbers,
    required bool completed,
    String? remarks,
  }) {
    final rec = getOrCreateRecord(
      batchId: batchId,
      studentId: studentId,
      date: date,
    );
    rec.assignmentNumbers = assignmentNumbers;
    rec.completed = completed;
    rec.remarks = remarks;
    notifyListeners();
  }

  List<AssignmentRecord> recordsForBatchOnDate({
    required int batchId,
    required DateTime date,
  }) {
    final day = _day(date);
    return _records
        .where((r) => r.batchId == batchId && _day(r.date) == day)
        .toList();
  }

  Future<File> exportBatchToExcel({
    required int batchId,
    required DateTime date,
  }) async {
    final batch = _batches.firstWhere((b) => b.id == batchId);
    final students = batch.students;

    final day = _day(date);
    final dateLabel = DateFormat('yyyy-MM-dd').format(day);

    // Build a map studentId -> record for O(1) lookup
    final recs = recordsForBatchOnDate(batchId: batchId, date: day);
    final byStudent = {for (var r in recs) r.studentId: r};

    // Create workbook
    final workbook = xlsio.Workbook();
    final sheet = workbook.worksheets[0];
    sheet.name = 'Assignments';

    // Headers
    const headers = [
      'Date',
      'Batch',
      'Student Name',
      'Roll No',
      'Assignments',
      'Status',
      'Remarks',
    ];
    for (int i = 0; i < headers.length; i++) {
      sheet.getRangeByIndex(1, i + 1).setText(headers[i]);
      sheet.getRangeByIndex(1, i + 1).cellStyle.bold = true;
    }

    int row = 2;
    for (final s in students) {
      final r = byStudent[s.id];
      sheet.getRangeByIndex(row, 1).setText(dateLabel);
      sheet.getRangeByIndex(row, 2).setText(batch.name);
      sheet.getRangeByIndex(row, 3).setText(s.name);
      sheet.getRangeByIndex(row, 4).setText(s.rollNo);
      sheet
          .getRangeByIndex(row, 5)
          .setText(
            (r?.assignmentNumbers.isEmpty ?? true)
                ? '-'
                : r!.assignmentNumbers.join(', '),
          );
      sheet
          .getRangeByIndex(row, 6)
          .setText(r?.completed == true ? 'Completed' : 'Not Completed');
      sheet.getRangeByIndex(row, 7).setText(r?.remarks ?? '');
      row++;
    }

    for (int col = 1; col <= headers.length; col++) {
      sheet.autoFitColumn(col);
    }

    final bytes = workbook.saveAsStream();
    workbook.dispose();

    final dir = await getApplicationDocumentsDirectory();
    final fileName =
        'Assignments_${batch.name.replaceAll(' ', '')}_${DateFormat('yyyyMMdd').format(day)}.xlsx';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}
