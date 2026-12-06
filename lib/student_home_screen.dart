import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data_store.dart';
import 'file_helpers.dart';
import 'profile_screen.dart';
import 'student_course_screen.dart';
import 'user_store.dart';
import 'study_tools_bar.dart';

class StudentHomeScreen extends StatelessWidget {
  const StudentHomeScreen({super.key});

  Future<void> _joinCourse(BuildContext context, Student me) async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Join a course'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Course code',
            hintText: 'Ask your professor',
          ),
          onSubmitted: (v) => Navigator.pop(dialogContext, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Join'),
          ),
        ],
      ),
    );
    if (code == null || code.isEmpty || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final matches = store.courses.where((c) => c.code == code.toUpperCase());
    if (matches.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('No course has this code.')));
      return;
    }
    final course = matches.first;
    // The grade rule is checked inside enroll().
    final error = store.enroll(course, me);
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'You joined ${course.title}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([store, userStore]),
      builder: (context, _) {
        final user = userStore.current;
        if (user == null) return const Scaffold(body: SizedBox.shrink());

        final me = store.studentByEmail(user.email, user.name);
        final courses = store.courses.where((c) => c.students.any((s) => s.id == me.id)).toList()
          ..sort((x, y) {
            final byGrade = x.grade.compareTo(y.grade);
            return byGrade != 0 ? byGrade : x.term.index.compareTo(y.term.index);
          });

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
                  icon: UserAvatar(user: user, radius: 16),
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
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: Text('Welcome, ${user.name}',
                      style: Theme.of(context).textTheme.titleLarge),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text('${me.gradeLabel}  •  ${courses.length} course(s)'),
                ),
                Expanded(
                  child: courses.isEmpty
                      ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'You have no courses yet.\nTap "Join a course" and enter the code from your professor.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                      : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
                    itemCount: courses.length,
                    itemBuilder: (_, i) {
                      final c = courses[i];
                      final todo = c.assignments
                          .where((a) => !a.submissions.containsKey(me.id))
                          .length;
                      return Card(
                        child: ListTile(
                          contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          leading: const CircleAvatar(child: Icon(Icons.menu_book)),
                          title: Text(c.title,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          isThreeLine: true,
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${c.gradeLabel}  •  ${c.term.label}\n'
                                  '${c.materials.length} material(s)  •  '
                                  '$todo assignment(s) to do'),
                              if (c.isCarryOver(me)) ...[
                                const SizedBox(height: 4),
                                tagChip('Carry-over', Colors.orange),
                              ],
                            ],
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StudentCourseScreen(course: c, me: me),
                            ),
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
              label: const Text('Join a course'),
              onPressed: () => _joinCourse(context, me),
            ),
            bottomNavigationBar: const StudyToolsBar(),
          ),
        );
      },
    );
  }
}
