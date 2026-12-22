// Runs `flutter test` and writes the real output into the README, between
// <!-- tests:start --> and <!-- tests:end -->, and into docs/test_output.txt.
//   dart tool/capture_test_output.dart
// The result is recorded whether the tests pass or fail.
import 'dart:io';

String tail(String text, int lines) {
  final all = text.split('\n');
  return all.length <= lines ? text : all.sublist(all.length - lines).join('\n');
}

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Run this from the project root (the folder with pubspec.yaml).');
    exit(1);
  }

  final version = (await Process.run('flutter', ['--version'], runInShell: true))
      .stdout
      .toString()
      .trim()
      .split('\n')
      .first;
  final result = await Process.run(
    'flutter',
    ['test', '--reporter', 'expanded'],
    runInShell: true,
  );
  final output = '${result.stdout}${result.stderr}'.trim();
  final passed = result.exitCode == 0;

  Directory('docs').createSync(recursive: true);
  File('docs/test_output.txt').writeAsStringSync('$output\n');

  final readme = File('README.md');
  var text = readme.readAsStringSync();
  const start = '<!-- tests:start -->';
  const end = '<!-- tests:end -->';
  final s = text.indexOf(start);
  final e = text.indexOf(end);
  if (s == -1 || e == -1) {
    stderr.writeln('README.md has no tests markers; the log is in docs/test_output.txt.');
    exit(4);
  }

  final today = DateTime.now().toIso8601String().substring(0, 10);
  final section = '''
Run on $today with $version (`flutter test`).
Result: **${passed ? 'ALL TESTS PASSED' : 'SOME TESTS FAILED'}** (exit code ${result.exitCode}).
Full log: `docs/test_output.txt`.

```text
${tail(output, 45)}
```
''';
  text = text.substring(0, s + start.length) + '\n' + section + text.substring(e);
  readme.writeAsStringSync(text);
  stdout.writeln(passed ? 'PASSED. README updated.' : 'FAILED. README updated.');
  exit(result.exitCode);
}
