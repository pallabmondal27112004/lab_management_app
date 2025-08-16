// import 'dart:io';

// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:provider/provider.dart';
// import 'package:share_plus/share_plus.dart';
// import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;

// // ===================== MODELS =====================
// class Student {
//   final int id;
//   final String name;
//   final String rollNo;
//   Student({required this.id, required this.name, required this.rollNo});
// }

// class Batch {
//   final int id;
//   final String name;
//   final List<Student> students;
//   Batch({required this.id, required this.name, required this.students});
// }

// class AssignmentRecord {
//   final int batchId;
//   final int studentId;
//   final DateTime date; // treated as day (yyyymmdd)
//   String assignmentNo;
//   bool completed;
//   String? remarks;

//   AssignmentRecord({
//     required this.batchId,
//     required this.studentId,
//     required this.date,
//     this.assignmentNo = '',
//     this.completed = false,
//     this.remarks,
//   });
// }

// // ===================== PROVIDER =====================
// class AssignmentProvider extends ChangeNotifier {
//   final List<Batch> _batches = [
//     Batch(
//       id: 1,
//       name: 'BCA 2025',
//       students: [
//         Student(id: 1, name: 'Aditi Sharma', rollNo: 'BCA25-001'),
//         Student(id: 2, name: 'Rahul Das', rollNo: 'BCA25-002'),
//         Student(id: 3, name: 'Soham Ghosh', rollNo: 'BCA25-003'),
//         Student(id: 4, name: 'Priya Sen', rollNo: 'BCA25-004'),
//       ],
//     ),
//     Batch(
//       id: 2,
//       name: 'BCA 2026',
//       students: [
//         Student(id: 5, name: 'Neha Verma', rollNo: 'BCA26-001'),
//         Student(id: 6, name: 'Arjun Roy', rollNo: 'BCA26-002'),
//         Student(id: 7, name: 'Ritu Paul', rollNo: 'BCA26-003'),
//       ],
//     ),
//   ];

//   // In-memory store
//   final List<AssignmentRecord> _records = [];

//   List<Batch> get batches => List.unmodifiable(_batches);

//   List<Student> studentsOfBatch(int batchId) =>
//       _batches.firstWhere((b) => b.id == batchId).students;

//   // Utility to normalize date to midnight so same-day matches work
//   DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

//   AssignmentRecord getOrCreateRecord({
//     required int batchId,
//     required int studentId,
//     required DateTime date,
//   }) {
//     final day = _day(date);
//     try {
//       return _records.firstWhere(
//         (r) =>
//             r.batchId == batchId &&
//             r.studentId == studentId &&
//             _day(r.date) == day,
//       );
//     } catch (_) {
//       final rec = AssignmentRecord(
//         batchId: batchId,
//         studentId: studentId,
//         date: day,
//         completed: false,
//       );
//       _records.add(rec);
//       return rec;
//     }
//   }

//   void updateRecord({
//     required int batchId,
//     required int studentId,
//     required DateTime date,
//     required String assignmentNo,
//     required bool completed,
//     String? remarks,
//   }) {
//     final rec = getOrCreateRecord(
//       batchId: batchId,
//       studentId: studentId,
//       date: date,
//     );
//     rec.assignmentNo = assignmentNo;
//     rec.completed = completed;
//     rec.remarks = remarks;
//     notifyListeners();
//   }

//   List<AssignmentRecord> recordsForBatchOnDate({
//     required int batchId,
//     required DateTime date,
//   }) {
//     final day = _day(date);
//     return _records
//         .where((r) => r.batchId == batchId && _day(r.date) == day)
//         .toList();
//   }

//   Future<File> exportBatchToExcel({
//     required int batchId,
//     required DateTime date,
//   }) async {
//     final batch = _batches.firstWhere((b) => b.id == batchId);
//     final students = batch.students;

//     final day = _day(date);
//     final dateLabel = DateFormat('yyyy-MM-dd').format(day);

//     // Build a map studentId -> record for O(1) lookup
//     final recs = recordsForBatchOnDate(batchId: batchId, date: day);
//     final byStudent = {for (var r in recs) r.studentId: r};

//     // Create workbook
//     final workbook = xlsio.Workbook();
//     final sheet = workbook.worksheets[0];
//     sheet.name = 'Assignments';

//     // Headers
//     const headers = [
//       'Date',
//       'Batch',
//       'Student Name',
//       'Roll No',
//       'Assignment No',
//       'Status',
//       'Remarks',
//     ];
//     for (int i = 0; i < headers.length; i++) {
//       sheet.getRangeByIndex(1, i + 1).setText(headers[i]);
//       sheet.getRangeByIndex(1, i + 1).cellStyle.bold = true;
//     }

//     int row = 2;
//     for (final s in students) {
//       final r = byStudent[s.id];
//       sheet.getRangeByIndex(row, 1).setText(dateLabel);
//       sheet.getRangeByIndex(row, 2).setText(batch.name);
//       sheet.getRangeByIndex(row, 3).setText(s.name);
//       sheet.getRangeByIndex(row, 4).setText(s.rollNo);
//       sheet
//           .getRangeByIndex(row, 5)
//           .setText(
//             r?.assignmentNo.trim().isEmpty == true
//                 ? '-'
//                 : (r?.assignmentNo ?? '-'),
//           );
//       sheet
//           .getRangeByIndex(row, 6)
//           .setText(r?.completed == true ? 'Completed' : 'Not Completed');
//       sheet.getRangeByIndex(row, 7).setText(r?.remarks ?? '');
//       row++;
//     }

//     sheet.autoFitColumn(1);
//     sheet.autoFitColumn(2);
//     sheet.autoFitColumn(3);
//     sheet.autoFitColumn(4);
//     sheet.autoFitColumn(5);
//     sheet.autoFitColumn(6);
//     sheet.autoFitColumn(7);

//     final bytes = workbook.saveAsStream();
//     workbook.dispose();

//     final dir = await getApplicationDocumentsDirectory();
//     final fileName =
//         'Assignments_${batch.name.replaceAll(' ', '')}_${DateFormat('yyyyMMdd').format(day)}.xlsx';
//     final file = File('${dir.path}/$fileName');
//     await file.writeAsBytes(bytes, flush: true);
//     return file;
//   }
// }

// // ===================== APP =====================
// void main() {
//   runApp(
//     ChangeNotifierProvider(
//       create: (_) => AssignmentProvider(),
//       child: const AssignmentApp(),
//     ),
//   );
// }

// class AssignmentApp extends StatelessWidget {
//   const AssignmentApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       debugShowCheckedModeBanner: false,
//       title: 'Lab Assignment Manager',
//       theme: ThemeData(
//         colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
//         useMaterial3: true,
//       ),
//       home: const BatchListScreen(),
//     );
//   }
// }

// // ===================== SCREENS =====================
// class BatchListScreen extends StatelessWidget {
//   const BatchListScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     final batches = context.watch<AssignmentProvider>().batches;
//     return Scaffold(
//       appBar: AppBar(title: const Text('Batches')),
//       body: ListView.separated(
//         padding: const EdgeInsets.all(12),
//         itemCount: batches.length,
//         separatorBuilder: (_, __) => const SizedBox(height: 10),
//         itemBuilder: (context, i) {
//           final b = batches[i];
//           return Card(
//             elevation: 1,
//             child: ListTile(
//               title: Text(
//                 b.name,
//                 style: const TextStyle(fontWeight: FontWeight.w600),
//               ),
//               subtitle: Text('${b.students.length} students'),
//               trailing: const Icon(Icons.chevron_right),
//               onTap:
//                   () => Navigator.push(
//                     context,
//                     MaterialPageRoute(
//                       builder: (_) => StudentListScreen(batch: b),
//                     ),
//                   ),
//             ),
//           );
//         },
//       ),
//     );
//   }
// }

// class StudentListScreen extends StatefulWidget {
//   final Batch batch;
//   const StudentListScreen({super.key, required this.batch});

//   @override
//   State<StudentListScreen> createState() => _StudentListScreenState();
// }

// class _StudentListScreenState extends State<StudentListScreen> {
//   late DateTime _selectedDate;

//   @override
//   void initState() {
//     super.initState();
//     _selectedDate = DateTime.now();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final provider = context.watch<AssignmentProvider>();
//     final students = widget.batch.students;

//     return Scaffold(
//       appBar: AppBar(
//         title: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(widget.batch.name),
//             Text(
//               DateFormat('EEE, dd MMM yyyy').format(_selectedDate),
//               style: Theme.of(context).textTheme.bodySmall,
//             ),
//           ],
//         ),
//         actions: [
//           IconButton(
//             tooltip: 'Change date',
//             onPressed: () async {
//               final picked = await showDatePicker(
//                 context: context,
//                 initialDate: _selectedDate,
//                 firstDate: DateTime(2020),
//                 lastDate: DateTime(2100),
//               );
//               if (picked != null) setState(() => _selectedDate = picked);
//             },
//             icon: const Icon(Icons.calendar_today),
//           ),
//           IconButton(
//             tooltip: 'Export to Excel',
//             onPressed: () async {
//               final file = await provider.exportBatchToExcel(
//                 batchId: widget.batch.id,
//                 date: _selectedDate,
//               );
//               await Share.shareXFiles(
//                 [XFile(file.path)],
//                 text:
//                     'Assignments for ${widget.batch.name} on ${DateFormat('dd MMM yyyy').format(_selectedDate)}',
//               );
//             },
//             icon: const Icon(Icons.file_download_outlined),
//           ),
//         ],
//       ),
//       body: ListView.separated(
//         padding: const EdgeInsets.all(12),
//         itemCount: students.length,
//         separatorBuilder: (_, __) => const SizedBox(height: 8),
//         itemBuilder: (context, i) {
//           final s = students[i];
//           final rec = provider.getOrCreateRecord(
//             batchId: widget.batch.id,
//             studentId: s.id,
//             date: _selectedDate,
//           );

//           return Card(
//             child: ListTile(
//               title: Text(s.name),
//               subtitle: Text(
//                 'Roll: ${s.rollNo}' +
//                     (rec.assignmentNo.isNotEmpty
//                         ? '  ·  A#: ${rec.assignmentNo}'
//                         : ''),
//               ),
//               trailing: _StatusPill(completed: rec.completed),
//               onTap: () => _openAssignmentDialog(context, s, rec),
//             ),
//           );
//         },
//       ),
//       floatingActionButton: FloatingActionButton.extended(
//         onPressed: () async {
//           // Quick toggle: mark all Not Completed -> Completed (or vice versa)
//           final nowCompleted = provider
//               .recordsForBatchOnDate(
//                 batchId: widget.batch.id,
//                 date: _selectedDate,
//               )
//               .any((r) => !r.completed);

//           for (final s in students) {
//             final rec = provider.getOrCreateRecord(
//               batchId: widget.batch.id,
//               studentId: s.id,
//               date: _selectedDate,
//             );
//             provider.updateRecord(
//               batchId: widget.batch.id,
//               studentId: s.id,
//               date: _selectedDate,
//               assignmentNo: rec.assignmentNo,
//               completed: nowCompleted,
//               remarks: rec.remarks,
//             );
//           }
//         },
//         label: const Text('Toggle All'),
//         icon: const Icon(Icons.done_all),
//       ),
//     );
//   }

//   Future<void> _openAssignmentDialog(
//     BuildContext context,
//     Student student,
//     AssignmentRecord record,
//   ) async {
//     final assignmentController = TextEditingController(
//       text: record.assignmentNo,
//     );
//     final remarksController = TextEditingController(text: record.remarks ?? '');
//     bool completed = record.completed;

//     await showDialog(
//       context: context,
//       builder: (ctx) {
//         return AlertDialog(
//           title: Text('Assignment for ${student.name}'),
//           content: SingleChildScrollView(
//             child: Column(
//               children: [
//                 TextField(
//                   controller: assignmentController,
//                   decoration: const InputDecoration(labelText: 'Assignment No'),
//                   keyboardType: TextInputType.number,
//                 ),
//                 const SizedBox(height: 10),
//                 CheckboxListTile(
//                   value: completed,
//                   title: const Text('Completed'),
//                   onChanged: (val) {
//                     completed = val ?? false;
//                   },
//                   controlAffinity: ListTileControlAffinity.leading,
//                 ),
//                 TextField(
//                   controller: remarksController,
//                   decoration: const InputDecoration(labelText: 'Remarks'),
//                   maxLines: 2,
//                 ),
//               ],
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(ctx),
//               child: const Text('Cancel'),
//             ),
//             ElevatedButton(
//               onPressed: () {
//                 Provider.of<AssignmentProvider>(
//                   context,
//                   listen: false,
//                 ).updateRecord(
//                   batchId: widget.batch.id,
//                   studentId: student.id,
//                   date: _selectedDate,
//                   assignmentNo: assignmentController.text,
//                   completed: completed,
//                   remarks: remarksController.text,
//                 );
//                 Navigator.pop(ctx);
//               },
//               child: const Text('Save'),
//             ),
//           ],
//         );
//       },
//     );
//   }
// }

// class _StatusPill extends StatelessWidget {
//   final bool completed;
//   const _StatusPill({required this.completed});

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//       decoration: BoxDecoration(
//         color: completed ? Colors.green[100] : Colors.red[100],
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Text(
//         completed ? 'Completed' : 'Pending',
//         style: TextStyle(
//           color: completed ? Colors.green[800] : Colors.red[800],
//           fontWeight: FontWeight.w500,
//         ),
//       ),
//     );
//   }
// }
