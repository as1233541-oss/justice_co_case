// Measures startup on a real Android device or emulator and writes the numbers
// into the README (between <!-- startup:start --> and <!-- startup:end -->).
//
//   1. Install the RELEASE build first:   flutter install --release -d <device id>
//   2. Run:  dart tool/measure_startup.dart <device id> [number of runs, default 10]
//
// Cold start: the app is force-stopped, then launched with `adb shell am start -W`;
// TotalTime is the time until the app's first screen is shown. Median of N runs.
// First frame: `flutter run --profile --trace-startup` (profile mode, because the
// Flutter VM service and DevTools cannot attach to a release build). This last step
// replaces the installed app with a profile build.
// Needs `adb` and `flutter` on PATH.
import 'dart:convert';
import 'dart:io';

Never fail(String message) {
  stderr.writeln(message);
  exit(1);
}

Future<ProcessResult> run(String exe, List<String> args) =>
    Process.run(exe, args, runInShell: true);

String? applicationId() {
  for (final path in ['android/app/build.gradle.kts', 'android/app/build.gradle']) {
    final file = File(path);
    if (!file.existsSync()) continue;
    final match = RegExp(r'''applicationId\s*=?\s*["']([^"']+)["']''')
        .firstMatch(file.readAsStringSync());
    if (match != null) return match.group(1);
  }
  return null;
}

Future<void> main(List<String> args) async {
  if (!File('pubspec.yaml').existsSync()) {
    fail('Run this from the project root (the folder with pubspec.yaml).');
  }
  final device = args.isNotEmpty ? args[0] : null;
  final runs = args.length > 1 ? (int.tryParse(args[1]) ?? 10) : 10;
  final adb = <String>[if (device != null) ...['-s', device]];
  final pkg = applicationId() ?? fail('Could not read applicationId from android/app/build.gradle(.kts).');

  final listed = await run('adb', [...adb, 'shell', 'pm', 'list', 'packages', pkg]);
  if (!'${listed.stdout}'.contains(pkg)) {
    fail('$pkg is not installed. Run: flutter install --release -d <device id>');
  }

  Future<String> prop(String name) async =>
      '${(await run('adb', [...adb, 'shell', 'getprop', name])).stdout}'.trim();
  final model = await prop('ro.product.model');
  final androidVersion = await prop('ro.build.version.release');
  final isEmulator = await prop('ro.kernel.qemu') == '1' ||
      model.toLowerCase().contains('sdk') ||
      model.toLowerCase().contains('emulator');
  final emulatorNote = isEmulator
      ? ', Android emulator, so absolute times differ from a real phone'
      : '';
  final flutterVersion =
      '${(await run('flutter', ['--version'])).stdout}'.trim().split('\n').first;

  // 1. Cold start of the installed (release) app.
  final times = <int>[];
  for (var i = 1; i <= runs; i++) {
    await run('adb', [...adb, 'shell', 'am', 'force-stop', pkg]);
    await Future<void>.delayed(const Duration(seconds: 2));
    final result = await run('adb', [
      ...adb, 'shell', 'am', 'start', '-W', '-p', pkg,
      '-a', 'android.intent.action.MAIN',
      '-c', 'android.intent.category.LAUNCHER',
    ]);
    final match = RegExp(r'TotalTime:\s*(\d+)').firstMatch('${result.stdout}');
    if (match == null) {
      stderr.writeln('Run $i: could not read TotalTime.\n${result.stdout}');
      continue;
    }
    times.add(int.parse(match.group(1)!));
    stdout.writeln('Cold start run $i: ${times.last} ms');
  }
  if (times.isEmpty) fail('No timings were collected.');
  final sorted = [...times]..sort();
  final median = sorted.length.isOdd
      ? sorted[sorted.length ~/ 2]
      : ((sorted[sorted.length ~/ 2 - 1] + sorted[sorted.length ~/ 2]) / 2).round();

  // 2. First frame, from a profile build with --trace-startup.
  stdout.writeln('Measuring the first frame with a profile build (slow: it builds the app)...');
  final info = File('build/start_up_info.json');
  if (info.existsSync()) info.deleteSync();
  final trace = await run('flutter', [
    'run', '--profile', '--trace-startup',
    if (device != null) ...['-d', device],
  ]);
  var frameRows = '';
  if (trace.exitCode == 0 && info.existsSync()) {
    final data = json.decode(info.readAsStringSync()) as Map<String, dynamic>;
    String ms(String key) {
      final value = data[key];
      return value is num ? '${(value / 1000).toStringAsFixed(1)} ms' : 'n/a';
    }

    const how = '`flutter run --profile --trace-startup`';
    frameRows = '| Time to framework init (profile build) | ${ms('timeToFrameworkInitMicros')} | $how |\n'
        '| Time to first frame (profile build) | ${ms('timeToFirstFrameMicros')} | $how |\n'
        '| Time to first frame rasterized (profile build) | ${ms('timeToFirstFrameRasterizedMicros')} | $how |\n';
  } else {
    frameRows = '| First frame (profile build) | not measured (flutter run exit code ${trace.exitCode}) | |\n';
  }

  Directory('docs/performance').createSync(recursive: true);
  File('docs/performance/cold_start_runs.txt')
      .writeAsStringSync('${times.map((t) => '$t ms').join('\n')}\n');

  final readme = File('README.md');
  var text = readme.readAsStringSync();
  const start = '<!-- startup:start -->';
  const end = '<!-- startup:end -->';
  final s = text.indexOf(start);
  final e = text.indexOf(end);
  if (s == -1 || e == -1) {
    fail('README.md has no startup markers; raw runs are in docs/performance/.');
  }

  final today = DateTime.now().toIso8601String().substring(0, 10);
  final section = '''
Measured on $today. Device: $model (Android $androidVersion$emulatorNote). $flutterVersion.

| Metric | Value | How |
|---|---|---|
| Cold start, release APK, median of ${times.length} runs | $median ms | `adb shell am start -W` TotalTime after `am force-stop` |
| Cold start, fastest / slowest run | ${sorted.first} ms / ${sorted.last} ms | same runs (all runs in `docs/performance/cold_start_runs.txt`) |
$frameRows''';

  text = text.substring(0, s + start.length) + '\n' + section + text.substring(e);
  readme.writeAsStringSync(text);
  stdout.writeln('Done. Median cold start: $median ms. README.md updated.');
}
