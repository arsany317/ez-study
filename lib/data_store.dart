import 'dart:math';
import 'package:flutter/material.dart';

enum MaterialKind { pdf, video, slides, notes }

extension MaterialKindX on MaterialKind {
  String get label => switch (this) {
    MaterialKind.pdf => 'PDF',
    MaterialKind.video => 'Video',
    MaterialKind.slides => 'Slides',
    MaterialKind.notes => 'Notes',
  };

  IconData get icon => switch (this) {
    MaterialKind.pdf => Icons.picture_as_pdf,
    MaterialKind.video => Icons.play_circle_fill,
    MaterialKind.slides => Icons.slideshow,
    MaterialKind.notes => Icons.sticky_note_2,
  };

  Color get color => switch (this) {
    MaterialKind.pdf => Colors.red,
    MaterialKind.video => Colors.indigo,
    MaterialKind.slides => Colors.orange,
    MaterialKind.notes => Colors.teal,
  };
}

enum Term { first, second }

extension TermX on Term {
  String get label => this == Term.first ? 'First term' : 'Second term';
}

/// Grade names. Index 0 = grade 1. Add or remove names to fit your faculty.
const gradeNames = [
  'First grade',
  'Second grade',
  'Third grade',
  'Fourth grade',
  'Fifth grade',
  'Sixth grade',
];

class Student {
  final String id;
  final String name;
  final String email;

  /// Current grade of the student (1 = first grade, 2 = second grade, ...).
  int grade;

  /// IDs of the courses (from lower grades) the student failed.
  /// A student can keep studying these even after moving to a higher grade.
  final Set<String> failedCourseIds = {};

  Student({
    required this.id,
    required this.name,
    required this.email,
    required this.grade,
  });

  String get gradeLabel => gradeNames[grade - 1];

  String get initials {
    final parts = name.trim().split(' ');
    return parts.take(2).map((p) => p.isEmpty ? '' : p[0].toUpperCase()).join();
  }
}

/// Adds https:// when the professor pastes a link without it.
String normalizeLink(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return '';
  return t.startsWith('http://') || t.startsWith('https://') ? t : 'https://$t';
}

/// Formats a file size, for example 2.4 MB.
String formatSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

class StudyMaterial {
  final String id;
  String title;
  MaterialKind kind;
  String link;

  // The attached file (PDF or PowerPoint). Empty when no file is attached.
  // For now it is the path on this phone; it will be uploaded to Firebase later.
  String filePath;
  String fileName;
  int fileSize;

  final DateTime addedAt;

  /// IDs of the students who opened this material.
  final Set<String> viewedBy = {};

  StudyMaterial({
    required this.id,
    required this.title,
    required this.kind,
    this.link = '',
    this.filePath = '',
    this.fileName = '',
    this.fileSize = 0,
    DateTime? addedAt,
  }) : addedAt = addedAt ?? DateTime.now();

  bool get hasFile => filePath.isNotEmpty;
  bool get hasLink => link.isNotEmpty;
  bool get hasContent => hasFile || hasLink;
}

/// 28/11/2026
String fmtDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

/// 28/11/2026  14:05
String fmtDateTime(DateTime d) =>
    '${fmtDate(d)}  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// 18 -> "18", 17.5 -> "17.5"
String fmtGrade(double g) => g == g.roundToDouble() ? g.toInt().toString() : g.toStringAsFixed(1);

/// A solution uploaded by a student for an assignment.
class Submission {
  final String studentId;
  final String fileName;
  final String filePath; // path on this phone (will be uploaded to Firebase later)
  final int fileSize;
  final String fileHash; // SHA-256 fingerprint of the file content
  final DateTime submittedAt;

  double? grade; // null = not graded yet
  String feedback = '';
  DateTime? gradedAt;

  Submission({
    required this.studentId,
    required this.fileName,
    required this.filePath,
    required this.fileSize,
    required this.fileHash,
    DateTime? submittedAt,
  }) : submittedAt = submittedAt ?? DateTime.now();

  bool get isGraded => grade != null;
}

/// Recorded when a student tries to upload a file that another student
/// already submitted for the same assignment.
class DuplicateAlert {
  final String attemptStudentId; // the student who tried to upload the copy
  final String originalStudentId; // the student who submitted it first
  final String fileName;
  final String fileHash;
  final DateTime time;

  DuplicateAlert({
    required this.attemptStudentId,
    required this.originalStudentId,
    required this.fileName,
    required this.fileHash,
    DateTime? time,
  }) : time = time ?? DateTime.now();
}

class Assignment {
  final String id;
  String title;
  String description;
  DateTime dueDate;
  double maxGrade;
  final DateTime createdAt;

  /// studentId -> that student's submission
  final Map<String, Submission> submissions = {};

  /// Duplicate-file attempts waiting for the professor's review.
  final List<DuplicateAlert> alerts = [];

  Assignment({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.maxGrade,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isPastDue => DateTime.now().isAfter(dueDate);
  bool isLate(Submission s) => s.submittedAt.isAfter(dueDate);
}

/// 83 -> "83%"
String fmtPercent(double p) => '${p.round()}%';

/// One multiple-choice question. Exactly one choice is correct.
class QuizQuestion {
  final String id;
  String text;
  List<String> choices;
  int correctIndex;

  QuizQuestion({
    required this.id,
    required this.text,
    required this.choices,
    required this.correctIndex,
  });
}

/// A student's finished quiz. The system calculates the score.
class QuizAttempt {
  final String studentId;

  /// questionId -> index of the choice the student picked (a missing key = no answer)
  final Map<String, int> answers;
  final int score;
  final int total;
  final DateTime submittedAt;
  final bool timedOut;

  QuizAttempt({
    required this.studentId,
    required this.answers,
    required this.score,
    required this.total,
    this.timedOut = false,
    DateTime? submittedAt,
  }) : submittedAt = submittedAt ?? DateTime.now();

  double get percent => total == 0 ? 0 : score * 100 / total;
}

class Quiz {
  final String id;
  String title;
  int? timeLimitMinutes; // null = no time limit
  bool showAnswers; // show the correct answers to students after they finish
  bool published; // students can only see and take published quizzes
  DateTime dueDate; // students can not start the quiz after this time
  final DateTime createdAt;
  final List<QuizQuestion> questions = [];

  /// studentId -> that student's (only) attempt
  final Map<String, QuizAttempt> attempts = {};

  Quiz({
    required this.id,
    required this.title,
    this.timeLimitMinutes,
    this.showAnswers = true,
    this.published = false,
    required this.dueDate,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isClosed => DateTime.now().isAfter(dueDate);
  bool get hasAttempts => attempts.isNotEmpty;
  bool get isReady => questions.isNotEmpty;
  String get timeLabel => timeLimitMinutes == null ? 'No time limit' : '$timeLimitMinutes min';
}

class Course {
  final String id;
  final String title;
  final String code; // students will use this to join later
  final int grade; // 1 = first grade, 2 = second grade, ...
  final Term term;
  final List<StudyMaterial> materials = [];
  final List<Student> students = []; // enrolled students
  final List<Assignment> assignments = [];
  final List<Quiz> quizzes = [];

  Course({
    required this.id,
    required this.title,
    required this.code,
    required this.grade,
    required this.term,
  });

  String get gradeLabel => gradeNames[grade - 1];

  /// The access rule:
  /// - a student can study courses of his own grade, and
  /// - courses of a lower grade ONLY if he failed them.
  bool canAccess(Student s) =>
      grade == s.grade || (grade < s.grade && s.failedCourseIds.contains(id));

  /// A student from a higher grade who is retaking this course.
  bool isCarryOver(Student s) => s.grade > grade;

  /// Enrolled students who submitted a solution / whose solution is graded.
  int submittedCount(Assignment a) =>
      students.where((s) => a.submissions.containsKey(s.id)).length;
  int gradedCount(Assignment a) =>
      students.where((s) => a.submissions[s.id]?.isGraded ?? false).length;

  /// Enrolled students who finished this quiz.
  int quizTakenCount(Quiz q) => students.where((s) => q.attempts.containsKey(s.id)).length;

  /// How many of this course's materials the student has opened.
  int viewedCountFor(Student s) =>
      materials.where((m) => m.viewedBy.contains(s.id)).length;
}

/// Temporary in-memory data. It will be replaced by Firebase later.
class DataStore extends ChangeNotifier {
  int _nextId = 100;
  String _id() => '${_nextId++}';

  /// Used when the saved data is restored, so new ids never collide.
  int get nextIdCounter => _nextId;
  set nextIdCounter(int value) => _nextId = value;

  final List<Course> courses = [];

  // Fake students (they will come from real accounts later).
  final List<Student> allStudents = [
    Student(id: 's1', name: 'Omar Hassan', email: 'omar@ez.com', grade: 1),
    Student(id: 's2', name: 'Sara Ali', email: 'student@ez.com', grade: 2),
    Student(id: 's3', name: 'Youssef Adel', email: 'youssef@ez.com', grade: 1),
    Student(id: 's4', name: 'Mona Khaled', email: 'mona@ez.com', grade: 1),
    Student(id: 's5', name: 'Ahmed Samir', email: 'ahmed@ez.com', grade: 2),
    Student(id: 's6', name: 'Nour Ibrahim', email: 'nour@ez.com', grade: 3),
    Student(id: 's7', name: 'Hana Mostafa', email: 'hana@ez.com', grade: 3),
    Student(id: 's8', name: 'Karim Tarek', email: 'karim@ez.com', grade: 3),
  ];

  DataStore() {
    final s = allStudents;

    // ---- First grade course
    final prog = Course(
        id: _id(), title: 'Programming 1', code: 'PR101', grade: 1, term: Term.first);
    final progNotes = StudyMaterial(
        id: _id(),
        title: 'Intro to Programming',
        kind: MaterialKind.notes,
        link: 'https://en.wikipedia.org/wiki/Computer_programming');
    prog.materials.add(progNotes);
    // Omar, Youssef, Mona are in first grade.
    // Sara is in second grade but failed this course, so she can still study it.
    s[1].failedCourseIds.add(prog.id);
    prog.students.addAll([s[0], s[2], s[3], s[1]]);
    progNotes.viewedBy.addAll([s[0].id, s[1].id, s[3].id]);

    // ---- Second grade course
    final ds = Course(
        id: _id(), title: 'Data Structures', code: 'DS201', grade: 2, term: Term.first);
    final dsPdf = StudyMaterial(
        id: _id(),
        title: 'Lecture 1: Arrays and Lists',
        kind: MaterialKind.pdf,
        link: 'https://en.wikipedia.org/wiki/Array_(data_structure)');
    final dsVideo = StudyMaterial(
        id: _id(), title: 'Lecture 2: Stacks and Queues', kind: MaterialKind.video);
    ds.materials.addAll([dsPdf, dsVideo]);
    // Sara and Ahmed are in second grade.
    // Nour is in third grade but failed this course.
    s[5].failedCourseIds.add(ds.id);
    ds.students.addAll([s[1], s[4], s[5]]);
    dsPdf.viewedBy.addAll([s[1].id, s[4].id, s[5].id]);
    dsVideo.viewedBy.addAll([s[1].id]);

    // ---- Third grade course
    final db = Course(
        id: _id(), title: 'Databases', code: 'DB302', grade: 3, term: Term.second);
    final dbSlides =
    StudyMaterial(
        id: _id(),
        title: 'Intro to SQL',
        kind: MaterialKind.slides,
        link: 'https://en.wikipedia.org/wiki/SQL');
    db.materials.add(dbSlides);
    db.students.addAll([s[5], s[6], s[7]]);
    dbSlides.viewedBy.addAll([s[6].id]);

    prog.assignments.add(Assignment(
      id: _id(),
      title: 'Assignment 1: Hello World',
      description: 'Write a program that prints "Hello World" and your name. '
          'Upload a PDF with the code and a screenshot of the output.',
      dueDate: DateTime.now().add(const Duration(days: 3)),
      maxGrade: 10,
    ));
    ds.assignments.add(Assignment(
      id: _id(),
      title: 'Assignment 1: Implement a Stack',
      description: 'Implement a stack using an array. Include push, pop and peek. '
          'Upload your solution as a PDF, a DOCX or a photo of your handwritten work.',
      dueDate: DateTime.now().add(const Duration(days: 7)),
      maxGrade: 20,
    ));

    final quiz = Quiz(
      id: _id(),
      title: 'Quiz 1: Stacks and Queues',
      timeLimitMinutes: 10,
      published: true,
      dueDate: DateTime.now().add(const Duration(days: 7)),
    );
    quiz.questions.addAll([
      QuizQuestion(
        id: _id(),
        text: 'Which principle does a stack follow?',
        choices: ['FIFO', 'LIFO', 'Random access', 'Priority order'],
        correctIndex: 1,
      ),
      QuizQuestion(
        id: _id(),
        text: 'Which operation removes the top element of a stack?',
        choices: ['push', 'peek', 'pop', 'insert'],
        correctIndex: 2,
      ),
      QuizQuestion(
        id: _id(),
        text: 'Which principle does a queue follow?',
        choices: ['LIFO', 'FIFO', 'Random', 'Sorted'],
        correctIndex: 1,
      ),
      QuizQuestion(
        id: _id(),
        text: 'What is the time complexity of pop on an array-based stack?',
        choices: ['O(1)', 'O(n)', 'O(log n)', 'O(n^2)'],
        correctIndex: 0,
      ),
    ]);
    ds.quizzes.add(quiz);

    courses.addAll([prog, ds, db]);
  }

  String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  void addCourse(String title, int grade, Term term) {
    courses.add(Course(
      id: _id(),
      title: title,
      code: _generateCode(),
      grade: grade,
      term: term,
    ));
    notifyListeners();
  }

  void deleteCourse(Course course) {
    courses.remove(course);
    notifyListeners();
  }

  void addMaterial(
      Course course, {
        required String title,
        required MaterialKind kind,
        String link = '',
        String filePath = '',
        String fileName = '',
        int fileSize = 0,
      }) {
    course.materials.insert(
      0,
      StudyMaterial(
        id: _id(),
        title: title,
        kind: kind,
        link: link,
        filePath: filePath,
        fileName: fileName,
        fileSize: fileSize,
      ),
    );
    notifyListeners();
  }

  void updateMaterial(
      StudyMaterial material, {
        required String title,
        required MaterialKind kind,
        String link = '',
        String filePath = '',
        String fileName = '',
        int fileSize = 0,
      }) {
    material.title = title;
    material.kind = kind;
    material.link = link;
    material.filePath = filePath;
    material.fileName = fileName;
    material.fileSize = fileSize;
    notifyListeners();
  }

  // ---- Assignments ----

  void addAssignment(
      Course course, {
        required String title,
        required String description,
        required DateTime dueDate,
        required double maxGrade,
      }) {
    course.assignments.insert(
      0,
      Assignment(
        id: _id(),
        title: title,
        description: description,
        dueDate: dueDate,
        maxGrade: maxGrade,
      ),
    );
    notifyListeners();
  }

  void updateAssignment(
      Assignment a, {
        required String title,
        required String description,
        required DateTime dueDate,
        required double maxGrade,
      }) {
    a.title = title;
    a.description = description;
    a.dueDate = dueDate;
    a.maxGrade = maxGrade;
    notifyListeners();
  }

  void deleteAssignment(Course course, Assignment a) {
    course.assignments.remove(a);
    notifyListeners();
  }

  /// A student uploads (or replaces) his solution.
  /// Returns null on success, or an error message.
  String? submitSolution(
      Course course,
      Assignment a,
      Student student, {
        required String fileName,
        required String filePath,
        required int fileSize,
        required String fileHash,
      }) {
    if (!course.canAccess(student)) return 'You cannot access this course.';
    final old = a.submissions[student.id];
    if (old != null && old.isGraded) {
      return 'Your solution was already graded and can no longer be changed.';
    }

    // Anti-cheating: the same file content from ANOTHER student is refused.
    for (final entry in a.submissions.entries) {
      if (entry.key != student.id && entry.value.fileHash == fileHash) {
        final alreadyLogged = a.alerts.any((x) =>
        x.attemptStudentId == student.id &&
            x.originalStudentId == entry.key &&
            x.fileHash == fileHash);
        if (!alreadyLogged) {
          a.alerts.add(DuplicateAlert(
            attemptStudentId: student.id,
            originalStudentId: entry.key,
            fileName: fileName,
            fileHash: fileHash,
          ));
          notifyListeners();
        }
        return 'This exact file was already submitted by another student. '
            'Please upload your own work. Your professor has been notified.';
      }
    }

    a.submissions[student.id] = Submission(
      studentId: student.id,
      fileName: fileName,
      filePath: filePath,
      fileSize: fileSize,
      fileHash: fileHash,
    );
    notifyListeners();
    return null;
  }

  // ---- Quizzes ----

  Quiz addQuiz(
      Course course, {
        required String title,
        int? timeLimitMinutes,
        bool showAnswers = true,
        required DateTime dueDate,
      }) {
    final quiz = Quiz(
      id: _id(),
      title: title,
      timeLimitMinutes: timeLimitMinutes,
      showAnswers: showAnswers,
      dueDate: dueDate,
    );
    course.quizzes.insert(0, quiz);
    notifyListeners();
    return quiz;
  }

  void updateQuiz(
      Quiz quiz, {
        required String title,
        int? timeLimitMinutes,
        required bool showAnswers,
        required DateTime dueDate,
      }) {
    quiz.title = title;
    quiz.timeLimitMinutes = timeLimitMinutes;
    quiz.showAnswers = showAnswers;
    quiz.dueDate = dueDate;
    notifyListeners();
  }

  void deleteQuiz(Course course, Quiz quiz) {
    course.quizzes.remove(quiz);
    notifyListeners();
  }

  void setPublished(Quiz quiz, bool published) {
    quiz.published = published;
    notifyListeners();
  }

  void addQuestion(
      Quiz quiz, {
        required String text,
        required List<String> choices,
        required int correctIndex,
      }) {
    quiz.questions.add(QuizQuestion(
      id: _id(),
      text: text,
      choices: choices,
      correctIndex: correctIndex,
    ));
    notifyListeners();
  }

  void updateQuestion(
      QuizQuestion q, {
        required String text,
        required List<String> choices,
        required int correctIndex,
      }) {
    q.text = text;
    q.choices = choices;
    q.correctIndex = correctIndex;
    notifyListeners();
  }

  void deleteQuestion(Quiz quiz, QuizQuestion q) {
    quiz.questions.remove(q);
    notifyListeners();
  }

  /// A student finishes the quiz. The system gives the grade.
  /// Returns null on success, or an error message.
  String? submitQuiz(
      Course course,
      Quiz quiz,
      Student student,
      Map<String, int> answers, {
        bool timedOut = false,
      }) {
    if (!course.canAccess(student)) return 'You cannot access this course.';
    if (!quiz.published) return 'This quiz is not open.';
    if (quiz.attempts.containsKey(student.id)) return 'You already took this quiz.';
    if (DateTime.now().isAfter(quiz.dueDate.add(const Duration(minutes: 1)))) {
      return 'This quiz is closed.';
    }

    var score = 0;
    for (final q in quiz.questions) {
      if (answers[q.id] == q.correctIndex) score++;
    }
    quiz.attempts[student.id] = QuizAttempt(
      studentId: student.id,
      answers: Map.of(answers),
      score: score,
      total: quiz.questions.length,
      timedOut: timedOut,
    );
    notifyListeners();
    return null;
  }

  /// The professor reviewed a duplicate alert.
  void dismissAlert(Assignment a, DuplicateAlert alert) {
    a.alerts.remove(alert);
    notifyListeners();
  }

  Student? studentById(String id) {
    for (final s in allStudents) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// The professor gives (or changes) a grade.
  void gradeSubmission(Submission sub, double grade, String feedback) {
    sub.grade = grade;
    sub.feedback = feedback;
    sub.gradedAt = DateTime.now();
    notifyListeners();
  }

  /// Finds the student record of a logged-in account (creates one if new).
  Student studentByEmail(String email, String name) {
    for (final s in allStudents) {
      if (s.email == email) return s;
    }
    final s = Student(id: 's${allStudents.length + 1}', name: name, email: email, grade: 1);
    allStudents.add(s);
    return s;
  }

  /// Sets the grade of a student (used when a student signs up).
  void setStudentGrade(Student student, int grade) {
    student.grade = grade;
    notifyListeners();
  }

  void deleteMaterial(Course course, StudyMaterial material) {
    course.materials.remove(material);
    notifyListeners();
  }

  // ---- Used by the student side (next steps) ----

  /// Returns null on success, or an error message if the rule blocks it.
  String? enroll(Course course, Student student) {
    if (!course.canAccess(student)) {
      return 'This course is for ${course.gradeLabel} students. '
          'You are in ${student.gradeLabel}.';
    }
    if (!course.students.any((s) => s.id == student.id)) {
      course.students.add(student);
      notifyListeners();
    }
    return null;
  }

  void markViewed(Course course, StudyMaterial material, Student student) {
    if (!course.canAccess(student)) return;
    if (material.viewedBy.add(student.id)) notifyListeners();
  }

  // ---- Used by the professor ----

  /// failed = true: the student keeps access to this course in future grades.
  /// failed = false (passed): the failure is cleared, and a student from a
  /// higher grade is removed from the course.
  void setFailed(Course course, Student student, bool failed) {
    if (failed) {
      student.failedCourseIds.add(course.id);
    } else {
      student.failedCourseIds.remove(course.id);
      if (course.isCarryOver(student)) {
        course.students.removeWhere((s) => s.id == student.id);
      }
    }
    notifyListeners();
  }
}

final store = DataStore();