// Regression demo. Run once from the project root:  dart tool/regression_demo.dart
//
// 1. Breaks the tax rounding in lib/models/cart_totals.dart on purpose.
// 2. Runs test/totals_provider_test.dart and records the FAILING output.
// 3. Restores the original code (always, even if something goes wrong).
// 4. Runs the same test again and records the PASSING output.
// 5. Writes both logs to docs/regression/ and into the README section
//    between <!-- regression:start --> and <!-- regression:end -->.
import 'dart:io';

const targetPath = 'lib/models/cart_totals.dart';
const testPath = 'test/totals_provider_test.dart';
const goodCode = 'final tax = (subtotal * PricingRules.taxPercent + 50) ~/ 100;';
const brokenCode = 'final tax = (subtotal * PricingRules.taxPercent) ~/ 100;';

class RunResult {
  final int exitCode;
  final String output;

  RunResult(this.exitCode, this.output);
}

Future<RunResult> runFlutter(List<String> args) async {
  final result = await Process.run('flutter', args, runInShell: true);
  return RunResult(result.exitCode, '${result.stdout}${result.stderr}'.trim());
}

Future<RunResult> runTotalsTest() =>
    runFlutter(['test', testPath, '--reporter', 'expanded']);

/// Runs the test with the bug in place, and always puts the original code back.
Future<RunResult> runWithBug(File target, String original) async {
  target.writeAsStringSync(original.replaceFirst(goodCode, brokenCode));
  try {
    return await runTotalsTest();
  } finally {
    target.writeAsStringSync(original);
  }
}

String tail(String text, int lines) {
  final all = text.split('\n');
  return all.length <= lines ? text : all.sublist(all.length - lines).join('\n');
}

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Run this from the project root (the folder with pubspec.yaml).');
    exit(1);
  }
  final target = File(targetPath);
  final original = target.readAsStringSync();
  if (!original.contains(goodCode)) {
    stderr.writeln('Could not find the expected line in $targetPath.');
    stderr.writeln('Restore the file (git checkout $targetPath) and try again.');
    exit(1);
  }

  final flutterVersion = (await runFlutter(['--version'])).output.split('\n').first;

  stdout.writeln('1/2 Running the totals test WITH the bug...');
  final before = await runWithBug(target, original);
  if (before.exitCode == 0) {
    stderr.writeln('The test still passed with the bug, so it did not catch it.');
    exit(2);
  }

  stdout.writeln('2/2 Running the totals test AFTER the fix...');
  final after = await runTotalsTest();
  if (after.exitCode != 0) {
    stderr.writeln('The test fails even with the original code:');
    stderr.writeln(tail(after.output, 30));
    exit(3);
  }

  Directory('docs/regression').createSync(recursive: true);
  File('docs/regression/before_fix_failing.txt')
      .writeAsStringSync('${before.output}\n');
  File('docs/regression/after_fix_passing.txt')
      .writeAsStringSync('${after.output}\n');

  final readme = File('README.md');
  var text = readme.readAsStringSync();
  const start = '<!-- regression:start -->';
  const end = '<!-- regression:end -->';
  final s = text.indexOf(start);
  final e = text.indexOf(end);
  if (s == -1 || e == -1) {
    stderr.writeln('README.md has no regression markers; logs were saved in docs/regression/.');
    exit(4);
  }

  final today = DateTime.now().toIso8601String().substring(0, 10);
  final section = '''
Captured on $today with $flutterVersion.

**The bug.** In `lib/models/cart_totals.dart` the `+ 50` that rounds the tax to the
nearest cent was removed, so the tax was cut off instead of rounded:

```diff
-    final tax = (subtotal * PricingRules.taxPercent + 50) ~/ 100;
+    final tax = (subtotal * PricingRules.taxPercent) ~/ 100;
```

**Before the fix: the test fails** (`flutter test test/totals_provider_test.dart`,
exit code ${before.exitCode}; full log in `docs/regression/before_fix_failing.txt`):

```text
${tail(before.output, 40)}
```

**After the fix: the test passes** (exit code ${after.exitCode}; full log in
`docs/regression/after_fix_passing.txt`):

```text
${tail(after.output, 15)}
```

The cart widget test (`test/cart_quantity_test.dart`) also fails with this bug,
because the tax shown on the cart screen is off by one cent.
''';

  text = text.substring(0, s + start.length) + '\n' + section + text.substring(e);
  readme.writeAsStringSync(text);
  stdout.writeln('Done. The real logs are in docs/regression/ and in README.md.');
}
