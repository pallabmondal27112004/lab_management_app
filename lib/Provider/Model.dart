class Student {
  final int id;
  final String name;
  final String rollNo;
  final DateTime createdAt;

  Student({
    required this.id, 
    required this.name, 
    required this.rollNo,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  // Create student from roll number (for scanner functionality)
  factory Student.fromRollNumber(int id, String rollNo) {
    // Extract name from roll number pattern or use default
    String name = _generateNameFromRollNo(rollNo);
    return Student(id: id, name: name, rollNo: rollNo);
  }

  static String _generateNameFromRollNo(String rollNo) {
    // For now, return a placeholder name that can be edited later
    return "Student ${rollNo.split('-').last}";
  }
}

class Batch {
  final int id;
  final String name;
  final List<Student> students;
  final DateTime createdAt;

  Batch({
    required this.id, 
    required this.name, 
    required this.students,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}

class AssignmentRecord {
  final int batchId;
  final int studentId;
  final DateTime date;
  List<String> assignmentNumbers;
  bool completed;
  String? remarks;

  AssignmentRecord({
    required this.batchId,
    required this.studentId,
    required this.date,
    this.assignmentNumbers = const [],
    this.completed = false,
    this.remarks,
  });
}
