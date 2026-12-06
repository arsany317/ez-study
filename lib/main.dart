import 'package:flutter/material.dart';
import 'app_state.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'user_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Read what was saved on the device before the first screen is built.
  await loadAppState();
  startAutoSave();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Save right away when the app goes to the background.
    _lifecycle = AppLifecycleListener(onPause: flushAppState);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = userStore.current;
    return MaterialApp(
      title: 'EZ-Study',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF4F46E5), useMaterial3: true),
      // A saved login goes straight to the home screen of its role.
      home: user == null
          ? const WelcomeScreen()
          : HomeScreen(name: user.name, role: user.role),
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/logo.png', width: 140, height: 140),
                const SizedBox(height: 16),
                Text(
                  'EZ-Study',
                  style: Theme.of(context)
                      .textTheme
                      .headlineLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text('Study your lectures, the easy way'),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen(role: 'student')),
                    ),
                    child: const Text("I'm a Student"),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen(role: 'professor')),
                    ),
                    child: const Text("I'm a Professor"),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}