import 'package:flutter/material.dart';
import 'professor_home_screen.dart';
import 'student_home_screen.dart';

class HomeScreen extends StatelessWidget {
  final String name;
  final String role; // 'professor' or 'student'
  const HomeScreen({super.key, required this.name, required this.role});

  @override
  Widget build(BuildContext context) {
    if (role == 'professor') {
      return ProfessorHomeScreen(name: name);
    }
    return const StudentHomeScreen();
  }
}