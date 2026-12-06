import 'package:flutter/material.dart';
import 'data_store.dart';
import 'study_tools_store.dart';
import 'user_store.dart';

// Everything that has to survive closing the app is turned into plain JSON
// here, and turned back into objects when the app opens. The stores stay the
// only place the screens read from.

Map<String, dynamic> _m(Object? raw) => Map<String, dynamic>.from(raw as Map);

String _s(Object? raw) => raw is String ? raw : '';

int _i(Object? raw) => raw is num ? raw.toInt() : 0;

double _d(Object? raw) => raw is num ? raw.toDouble() : 0;

bool _b(Object? raw) => raw is bool ? raw : false;

List _l(Object? raw) => raw is List ? raw : const [];

DateTime? _date(Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}

// ------------------------------------------------------------------ users

Map<String, dynamic> userStoreToJson() => {
      'current': userStore.current?.email ?? '',
      'users': [
        for (final u in userStore.users)
          {
            'email': u.email,
            'phone': u.phone,
            'name': u.name,
            'role': u.role,
            'photoPath': u.photoPath,
            'salt': u.salt,
            'passwordHash': u.passwordHash,
          }
      ],
    };

void userStoreFromJson(Map<String, dynamic> json) {
  final restored = <AppUser>[];
  for (final raw in _l(json['users'])) {
    final m = _m(raw);
    final email = _s(m['email']);
    final role = _s(m['role']);
    if (email.isEmpty || role.isEmpty) continue;
    restored.add(AppUser.restored(
      email: email,
      phone: _s(m['phone']),
      name: _s(m['name']),
      role: role,
      photoPath: _s(m['photoPath']),
      salt: _s(m['salt']),
      passwordHash: _s(m['passwordHash']),
    ));
  }
  if (restored.isNotEmpty) {
    userStore.users
      ..clear()
      ..addAll(restored);
  }

  // Stay logged in after a restart.
  final email = _s(json['current']);
  userStore.current = null;
  for (final u in userStore.users) {
    if (u.email == email) {
      userStore.current = u;
      break;
    }
  }
}

// ------------------------------------------------------------------ courses

Map<String, dynamic> dataStoreToJson() => {
      'nextId': store.nextIdCounter,
      'students': [
        for (final s in store.allStudents)
          {
            'id': s.id,
            'name': s.name,
            'email': s.email,
            'grade': s.grade,
            'failedCourseIds': s.failedCourseIds.toList(),
          }
      ],
      'courses': [
        for (final c in store.courses)
          {
            'id': c.id,
            'title': c.title,
            'code': c.code,
            'grade': c.grade,
            'term': c.term.index,
            'studentIds': [for (final s in c.students) s.id],
            'materials': [
              for (final m in c.materials)
                {
                  'id': m.id,
                  'title': m.title,
                  'kind': m.kind.index,
                  'link': m.link,
                  'filePath': m.filePath,
                  'fileName': m.fileName,
                  'fileSize': m.fileSize,
                  'addedAt': m.addedAt.toIso8601String(),
                  'viewedBy': m.viewedBy.toList(),
                }
            ],
            'assignments': [
              for (final a in c.assignments)
                {
                  'id': a.id,
                  'title': a.title,
                  'description': a.description,
                  'dueDate': a.dueDate.toIso8601String(),
                  'maxGrade': a.maxGrade,
                  'createdAt': a.createdAt.toIso8601String(),
                  'submissions': {
                    for (final e in a.submissions.entries)
                      e.key: {
                        'studentId': e.value.studentId,
                        'fileName': e.value.fileName,
                        'filePath': e.value.filePath,
                        'fileSize': e.value.fileSize,
                        'fileHash': e.value.fileHash,
                        'submittedAt': e.value.submittedAt.toIso8601String(),
                        'grade': e.value.grade,
                        'feedback': e.value.feedback,
                        'gradedAt': e.value.gradedAt?.toIso8601String(),
                      }
                  },
                  'alerts': [
                    for (final al in a.alerts)
                      {
                        'attemptStudentId': al.attemptStudentId,
                        'originalStudentId': al.originalStudentId,
                        'fileName': al.fileName,
                        'fileHash': al.fileHash,
                        'time': al.time.toIso8601String(),
                      }
                  ],
                }
            ],
            'quizzes': [
              for (final q in c.quizzes)
                {
                  'id': q.id,
                  'title': q.title,
                  'timeLimitMinutes': q.timeLimitMinutes,
                  'showAnswers': q.showAnswers,
                  'published': q.published,
                  'dueDate': q.dueDate.toIso8601String(),
                  'createdAt': q.createdAt.toIso8601String(),
                  'questions': [
                    for (final qq in q.questions)
                      {
                        'id': qq.id,
                        'text': qq.text,
                        'choices': qq.choices,
                        'correctIndex': qq.correctIndex,
                      }
                  ],
                  'attempts': {
                    for (final e in q.attempts.entries)
                      e.key: {
                        'studentId': e.value.studentId,
                        'answers': e.value.answers,
                        'score': e.value.score,
                        'total': e.value.total,
                        'timedOut': e.value.timedOut,
                        'submittedAt': e.value.submittedAt.toIso8601String(),
                      }
                  },
                }
            ],
          }
      ],
    };

void dataStoreFromJson(Map<String, dynamic> json) {
  final students = <Student>[];
  final byId = <String, Student>{};
  for (final raw in _l(json['students'])) {
    final m = _m(raw);
    final id = _s(m['id']);
    if (id.isEmpty) continue;
    final s = Student(
      id: id,
      name: _s(m['name']),
      email: _s(m['email']),
      grade: _i(m['grade']),
    );
    for (final failed in _l(m['failedCourseIds'])) {
      if (failed is String) s.failedCourseIds.add(failed);
    }
    students.add(s);
    byId[id] = s;
  }

  final courses = <Course>[];
  for (final raw in _l(json['courses'])) {
    final m = _m(raw);
    final id = _s(m['id']);
    if (id.isEmpty) continue;
    final course = Course(
      id: id,
      title: _s(m['title']),
      code: _s(m['code']),
      grade: _i(m['grade']),
      term: Term.values[_i(m['term']).clamp(0, Term.values.length - 1).toInt()],
    );

    for (final sid in _l(m['studentIds'])) {
      final s = byId[sid];
      if (s != null) course.students.add(s);
    }

    for (final rawMaterial in _l(m['materials'])) {
      final mm = _m(rawMaterial);
      final material = StudyMaterial(
        id: _s(mm['id']),
        title: _s(mm['title']),
        kind: MaterialKind
            .values[_i(mm['kind']).clamp(0, MaterialKind.values.length - 1).toInt()],
        link: _s(mm['link']),
        filePath: _s(mm['filePath']),
        fileName: _s(mm['fileName']),
        fileSize: _i(mm['fileSize']),
        addedAt: _date(mm['addedAt']),
      );
      for (final sid in _l(mm['viewedBy'])) {
        if (sid is String) material.viewedBy.add(sid);
      }
      course.materials.add(material);
    }

    for (final rawAssignment in _l(m['assignments'])) {
      final am = _m(rawAssignment);
      final assignment = Assignment(
        id: _s(am['id']),
        title: _s(am['title']),
        description: _s(am['description']),
        dueDate: _date(am['dueDate']) ?? DateTime.now(),
        maxGrade: _d(am['maxGrade']),
        createdAt: _date(am['createdAt']),
      );

      final submissions = am['submissions'];
      if (submissions is Map) {
        submissions.forEach((key, rawSubmission) {
          final sm = _m(rawSubmission);
          final submission = Submission(
            studentId: _s(sm['studentId']).isEmpty ? '$key' : _s(sm['studentId']),
            fileName: _s(sm['fileName']),
            filePath: _s(sm['filePath']),
            fileSize: _i(sm['fileSize']),
            fileHash: _s(sm['fileHash']),
            submittedAt: _date(sm['submittedAt']),
          );
          if (sm['grade'] is num) submission.grade = _d(sm['grade']);
          submission.feedback = _s(sm['feedback']);
          submission.gradedAt = _date(sm['gradedAt']);
          assignment.submissions['$key'] = submission;
        });
      }

      for (final rawAlert in _l(am['alerts'])) {
        final al = _m(rawAlert);
        assignment.alerts.add(DuplicateAlert(
          attemptStudentId: _s(al['attemptStudentId']),
          originalStudentId: _s(al['originalStudentId']),
          fileName: _s(al['fileName']),
          fileHash: _s(al['fileHash']),
          time: _date(al['time']),
        ));
      }
      course.assignments.add(assignment);
    }

    for (final rawQuiz in _l(m['quizzes'])) {
      final qm = _m(rawQuiz);
      final quiz = Quiz(
        id: _s(qm['id']),
        title: _s(qm['title']),
        timeLimitMinutes: qm['timeLimitMinutes'] is num ? _i(qm['timeLimitMinutes']) : null,
        showAnswers: _b(qm['showAnswers']),
        published: _b(qm['published']),
        dueDate: _date(qm['dueDate']) ?? DateTime.now(),
        createdAt: _date(qm['createdAt']),
      );

      for (final rawQuestion in _l(qm['questions'])) {
        final qq = _m(rawQuestion);
        quiz.questions.add(QuizQuestion(
          id: _s(qq['id']),
          text: _s(qq['text']),
          choices: [for (final choice in _l(qq['choices'])) '$choice'],
          correctIndex: _i(qq['correctIndex']),
        ));
      }

      final attempts = qm['attempts'];
      if (attempts is Map) {
        attempts.forEach((key, rawAttempt) {
          final at = _m(rawAttempt);
          final answers = <String, int>{};
          final rawAnswers = at['answers'];
          if (rawAnswers is Map) {
            rawAnswers.forEach((questionId, choice) {
              if (choice is num) answers['$questionId'] = choice.toInt();
            });
          }
          quiz.attempts['$key'] = QuizAttempt(
            studentId: _s(at['studentId']).isEmpty ? '$key' : _s(at['studentId']),
            answers: answers,
            score: _i(at['score']),
            total: _i(at['total']),
            timedOut: _b(at['timedOut']),
            submittedAt: _date(at['submittedAt']),
          );
        });
      }
      course.quizzes.add(quiz);
    }

    courses.add(course);
  }

  store.allStudents
    ..clear()
    ..addAll(students);
  store.courses
    ..clear()
    ..addAll(courses);
  store.nextIdCounter = json['nextId'] is num ? _i(json['nextId']) : 100;
}

// -------------------------------------------------------------- study tools

Map<String, dynamic> studyToolsToJson() => {
      'nextId': studyTools.nextIdCounter,
      'todos': [
        for (final t in studyTools.todos)
          {'id': t.id, 'text': t.text, 'done': t.done}
      ],
      'notes': [
        for (final n in studyTools.notes)
          {'id': n.id, 'text': n.text, 'color': n.color.toARGB32()}
      ],
      'strokes': [
        for (final s in studyTools.strokes)
          {
            'color': s.color.toARGB32(),
            'width': s.width,
            'points': [
              for (final p in s.points) [p.dx, p.dy]
            ],
          }
      ],
      'laps': [for (final l in studyTools.laps) l.inMilliseconds],
      'stopwatchMs': studyTools.elapsed.inMilliseconds,
      'stopwatchRunning': studyTools.running,
    };

void studyToolsFromJson(Map<String, dynamic> json) {
  final todos = <TodoItem>[];
  for (final raw in _l(json['todos'])) {
    final m = _m(raw);
    final text = _s(m['text']);
    if (text.isEmpty) continue;
    todos.add(TodoItem(id: _s(m['id']), text: text, done: _b(m['done'])));
  }

  final notes = <StickyNote>[];
  for (final raw in _l(json['notes'])) {
    final m = _m(raw);
    final text = _s(m['text']);
    if (text.isEmpty) continue;
    notes.add(StickyNote(
      id: _s(m['id']),
      text: text,
      color: Color(_i(m['color'])),
    ));
  }

  final strokes = <Stroke>[];
  for (final raw in _l(json['strokes'])) {
    final m = _m(raw);
    final points = <Offset>[];
    for (final rawPoint in _l(m['points'])) {
      if (rawPoint is List && rawPoint.length >= 2) {
        points.add(Offset(_d(rawPoint[0]), _d(rawPoint[1])));
      }
    }
    if (points.isEmpty) continue;
    strokes.add(Stroke(
      points: points,
      color: Color(_i(m['color'])),
      width: _d(m['width']) == 0 ? 4.0 : _d(m['width']),
    ));
  }

  final laps = <Duration>[
    for (final raw in _l(json['laps']))
      if (raw is num) Duration(milliseconds: raw.toInt())
  ];

  studyTools.todos
    ..clear()
    ..addAll(todos);
  studyTools.notes
    ..clear()
    ..addAll(notes);
  studyTools.strokes
    ..clear()
    ..addAll(strokes);
  studyTools.nextIdCounter = json['nextId'] is num ? _i(json['nextId']) : 1;
  studyTools.restoreStopwatch(
    elapsed: Duration(milliseconds: _i(json['stopwatchMs'])),
    running: _b(json['stopwatchRunning']),
    savedLaps: laps,
  );
}
