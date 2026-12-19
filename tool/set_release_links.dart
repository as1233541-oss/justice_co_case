// Writes the APK link (and optionally the recording link) into the README.
//   dart tool/set_release_links.dart --apk <url> [--apk-note "text"]
//                                    [--recording <url>] [--recording-note "text"]
// It replaces the text between <!-- apk:start --> / <!-- apk:end --> and
// <!-- recording:start --> / <!-- recording:end -->.
import 'dart:io';

String replaceBetween(String text, String name, String body) {
  final start = '<!-- $name:start -->';
  final end = '<!-- $name:end -->';
  final s = text.indexOf(start);
  final e = text.indexOf(end);
  if (s == -1 || e == -1) {
    stderr.writeln('README.md has no $name markers.');
    exit(1);
  }
  return '${text.substring(0, s + start.length)}\n$body\n${text.substring(e)}';
}

void main(List<String> args) {
  String? valueOf(String flag) {
    final i = args.indexOf(flag);
    return i != -1 && i + 1 < args.length ? args[i + 1] : null;
  }

  final apk = valueOf('--apk');
  final recording = valueOf('--recording');
  if (apk == null && recording == null) {
    stderr.writeln('Usage: dart tool/set_release_links.dart --apk <url> [--recording <url>]');
    exit(1);
  }

  final readme = File('README.md');
  var text = readme.readAsStringSync();
  if (apk != null) {
    final note = valueOf('--apk-note');
    text = replaceBetween(
      text,
      'apk',
      '[Download the signed release APK]($apk)${note == null ? '' : '\n\n$note'}',
    );
  }
  if (recording != null) {
    final note = valueOf('--recording-note');
    text = replaceBetween(
      text,
      'recording',
      '[Watch the screen recording]($recording)${note == null ? '' : '\n\n$note'}',
    );
  }
  readme.writeAsStringSync(text);
  stdout.writeln('README.md updated.');
}
