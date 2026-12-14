// Runs the integration test on a device or emulator and records the real result.
//   dart tool/run_integration_test.dart <device id>      (see: flutter devices)
// The log is saved to docs/integration/last_run.txt and written into the README
// section between <!-- integration:start --> and <!-- integration:end -->.
// The result is recorded whether it passes or fails.
import 'dart:io';

const testPath = 'integration_test/catalogue_to_order_test.dart';

Future<ProcessResult> runFlutter(List<String> args) =>
    Process.run('flutter', args, runInShell: true);

String tail(String text, int lines) {
  final all = text.split('\n');
  return all.length <= lines ? text : all.sublist(all.length - lines).join('\n');
}

Future<void> main(List<String> args) async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Run this from the project root (the folder with pubspec.yaml).');
    exit(1);
  }

  final device = args.isEmpty ? null : args.first;
  final flutterVersion =
      '${(await runFlutter(['--version'])).stdout}'.trim().split('\n').first;

  stdout.writeln('Running $testPath on ${device ?? 'the default device'}...');
  final result = await runFlutter([
    'test',
    testPath,
    if (device != null) ...['-d', device],
    '--reporter',
    'expanded',
  ]);
  final output = '${result.stdout}${result.stderr}'.trim();
  final passed = result.exitCode == 0;

  Directory('docs/integration').createSync(recursive: true);
  File('docs/integration/last_run.txt').writeAsStringSync('$output\n');

  final readme = File('README.md');
  var text = readme.readAsStringSync();
  const start = '<!-- integration:start -->';
  const end = '<!-- integration:end -->';
  final s = text.indexOf(start);
  final e = text.indexOf(end);
  if (s == -1 || e == -1) {
    stderr.writeln('README.md has no integration markers; the log is in docs/integration/.');
    exit(4);
  }

  final today = DateTime.now().toIso8601String().substring(0, 10);
  final section = '''
Run on $today with $flutterVersion, device: ${device ?? 'default'}.
Result: **${passed ? 'PASSED' : 'FAILED'}** (exit code ${result.exitCode}).
Full log: `docs/integration/last_run.txt`.

```text
${tail(output, 25)}
```
''';

  text = text.substring(0, s + start.length) + '\n' + section + text.substring(e);
  readme.writeAsStringSync(text);
  stdout.writeln(passed ? 'PASSED. Log saved and README updated.' : 'FAILED. Log saved and README updated.');
  exit(result.exitCode);
}
