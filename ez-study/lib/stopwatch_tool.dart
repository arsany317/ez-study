import 'package:flutter/material.dart';
import 'study_tools_store.dart';

/// Stopwatch with laps. It keeps running when you close the tool,
/// and the time shows in the study tools bar.
class StopwatchTool extends StatelessWidget {
  const StopwatchTool({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: studyTools,
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Text(
                fmtDuration(studyTools.elapsed),
                style: Theme.of(context)
                    .textTheme
                    .displayLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed:
                        studyTools.running ? studyTools.pauseStopwatch : studyTools.startStopwatch,
                    icon: Icon(studyTools.running ? Icons.pause : Icons.play_arrow),
                    label: Text(studyTools.running ? 'Pause' : 'Start'),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: studyTools.running ? studyTools.lap : null,
                    icon: const Icon(Icons.flag_outlined),
                    label: const Text('Lap'),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: studyTools.resetStopwatch,
                    child: const Text('Reset'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  itemCount: studyTools.laps.length,
                  itemBuilder: (_, i) {
                    final number = studyTools.laps.length - i;
                    return ListTile(
                      dense: true,
                      leading: Text('Lap $number'),
                      trailing: Text(fmtDuration(studyTools.laps[i])),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
