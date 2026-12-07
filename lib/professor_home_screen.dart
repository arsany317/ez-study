import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data_store.dart';
import 'course_screen.dart';
import 'profile_screen.dart';
import 'user_store.dart';

class ProfessorHomeScreen extends StatefulWidget {
  final String name;
  const ProfessorHomeScreen({super.key, required this.name});

  @override
  State<ProfessorHomeScreen> createState() => _ProfessorHomeScreenState();
}

class _ProfessorHomeScreenState extends State<ProfessorHomeScreen> {
  int? _grade; // null = all grades
  Term? _term; // null = all terms

  bool get _filtering => _grade != null || _term != null;

  Future<void> _addCourse() async {
    final controller = TextEditingController();
    int grade = _grade ?? 1; // pre-select the current filter
    Term term = _term ?? Term.first;

    final result = await showDialog<(String, int, Term)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('New course'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Course name'),
                ),
                const SizedBox(height: 20),
                const Text('Grade'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (var i = 0; i < gradeNames.length; i++)
                      ChoiceChip(
                        label: Text(gradeNames[i]),
                        selected: grade == i + 1,
                        onSelected: (_) => setLocal(() => grade = i + 1),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text('Term'),
                const SizedBox(height: 8),
                SegmentedButton<Term>(
                  segments: [
                    for (final t in Term.values)
                      ButtonSegment(value: t, label: Text(t.label)),
                  ],
                  selected: {term},
                  onSelectionChanged: (s) => setLocal(() => term = s.first),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final title = controller.text.trim();
                if (title.isEmpty) return;
                Navigator.pop(dialogContext, (title, grade, term));
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      store.addCourse(result.$1, result.$2, result.$3,
          owner: userStore.current?.email ?? '');
    }
  }

  Future<void> _deleteCourse(Course course) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete course?'),
        content: Text('"${course.title}" and all its materials will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) store.deleteCourse(course);
  }

  Widget _filterRow(String label, List<Widget> chips) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
          ...chips.map((c) => Padding(padding: const EdgeInsets.only(right: 8), child: c)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final me = userStore.current?.email ?? '';
        final all = store.courses.where((c) => c.owner == me).toList();
        final courses = all
            .where((c) =>
        (_grade == null || c.grade == _grade) &&
            (_term == null || c.term == _term))
            .toList()
          ..sort((a, b) {
            final byGrade = a.grade.compareTo(b.grade);
            return byGrade != 0 ? byGrade : a.term.index.compareTo(b.term.index);
          });

        // Unique students across the courses currently shown
        final studentCount = {
          for (final c in courses) ...c.students.map((s) => s.id),
        }.length;

        return PopScope(
          // The back arrow / back gesture must not leave the courses screen.
          // The only way out is the log out button.
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) SystemNavigator.pop(); // close the app
          },
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false, // no back arrow
              title: const Text('My Courses'),
              actions: [
                IconButton(
                  tooltip: 'My profile',
                  icon: ListenableBuilder(
                    listenable: userStore,
                    builder: (_, __) => UserAvatar(user: userStore.current, radius: 16),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  ),
                ),
                IconButton(
                  tooltip: 'Log out',
                  icon: const Icon(Icons.logout),
                  onPressed: () {
                    userStore.logout();
                    Navigator.popUntil(context, (route) => route.isFirst);
                  },
                ),
              ],
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Text('Welcome, ${widget.name}',
                      style: Theme.of(context).textTheme.titleLarge),
                ),

                if (all.isNotEmpty) ...[
                  // Grade filter
                  _filterRow('Grade', [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _grade == null,
                      onSelected: (_) => setState(() => _grade = null),
                    ),
                    for (var i = 0; i < gradeNames.length; i++)
                      ChoiceChip(
                        label: Text(gradeNames[i]),
                        selected: _grade == i + 1,
                        onSelected: (_) => setState(() => _grade = i + 1),
                      ),
                  ]),

                  // Term filter
                  _filterRow('Term', [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _term == null,
                      onSelected: (_) => setState(() => _term = null),
                    ),
                    for (final t in Term.values)
                      ChoiceChip(
                        label: Text(t.label),
                        selected: _term == t,
                        onSelected: (_) => setState(() => _term = t),
                      ),
                  ]),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Showing ${courses.length} of ${all.length} course(s)  •  '
                                '$studentCount student(s)',
                          ),
                        ),
                        if (_filtering)
                          TextButton(
                            onPressed: () => setState(() {
                              _grade = null;
                              _term = null;
                            }),
                            child: const Text('Clear filters'),
                          ),
                      ],
                    ),
                  ),
                ],

                Expanded(
                  child: courses.isEmpty
                      ? _EmptyCourses(
                    hasAnyCourse: all.isNotEmpty,
                    onAdd: _addCourse,
                    onClearFilters: () => setState(() {
                      _grade = null;
                      _term = null;
                    }),
                  )
                      : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
                    itemCount: courses.length,
                    itemBuilder: (_, i) {
                      final c = courses[i];
                      return Card(
                        child: ListTile(
                          contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          leading: const CircleAvatar(child: Icon(Icons.menu_book)),
                          title: Text(c.title,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            '${c.gradeLabel}  •  ${c.term.label}\n'
                                '${c.materials.length} material(s)  •  ${c.students.length} student(s)  •  Code: ${c.code}',
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            onSelected: (_) => _deleteCourse(c),
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'delete', child: Text('Delete course')),
                            ],
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => CourseScreen(course: c)),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('New course'),
              onPressed: _addCourse,
            ),
          ),
        );
      },
    );
  }
}

/// Shown when the list is empty: a new professor has no courses at all, while
/// an existing one may just be filtering them all out.
class _EmptyCourses extends StatelessWidget {
  final bool hasAnyCourse;
  final VoidCallback onAdd;
  final VoidCallback onClearFilters;

  const _EmptyCourses({
    required this.hasAnyCourse,
    required this.onAdd,
    required this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    if (hasAnyCourse) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('No courses match this filter.'),
            const SizedBox(height: 8),
            TextButton(onPressed: onClearFilters, child: const Text('Clear filters')),
          ],
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text('No courses yet', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'Your courses will show up here. Create the first one to get started.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Create your first course'),
            ),
          ],
        ),
      ),
    );
  }
}
