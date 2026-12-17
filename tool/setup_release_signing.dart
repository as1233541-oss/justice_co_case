// Run once after `flutter create .`:   dart tool/setup_release_signing.dart
//
// 1. Creates the signing key  android/upload-keystore.jks  (with keytool).
// 2. Saves its password in  android/key.properties.
// 3. Patches android/app/build.gradle(.kts) so release builds use that key.
// Both secret files are git-ignored. Never commit them or share the password.
// If step 3 cannot be done automatically, follow docs/release/SIGNING_MANUAL.md.
import 'dart:io';

Never fail(String message) {
  stderr.writeln(message);
  exit(1);
}

String? patchGroovy(String text) {
  final debugSigning = RegExp(r'signingConfig\s*=?\s*signingConfigs\.debug');
  final androidBlock = RegExp(r'^android\s*\{', multiLine: true);
  final buildTypes = RegExp(r'^(\s*)buildTypes\s*\{', multiLine: true);
  if (!debugSigning.hasMatch(text) ||
      !androidBlock.hasMatch(text) ||
      !buildTypes.hasMatch(text)) {
    return null;
  }
  const header = '''def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

''';
  const signing = '''    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }

''';
  var out = text.replaceFirstMapped(androidBlock, (m) => '$header${m[0]}');
  out = out.replaceFirstMapped(buildTypes, (m) => '$signing${m[0]}');
  return out.replaceFirst(debugSigning, 'signingConfig = signingConfigs.release');
}

String? patchKotlin(String text) {
  final debugSigning = RegExp(r'signingConfigs\.getByName\("debug"\)');
  final androidBlock = RegExp(r'^android\s*\{', multiLine: true);
  final buildTypes = RegExp(r'^(\s*)buildTypes\s*\{', multiLine: true);
  if (!debugSigning.hasMatch(text) ||
      !androidBlock.hasMatch(text) ||
      !buildTypes.hasMatch(text)) {
    return null;
  }
  const imports = 'import java.io.FileInputStream\nimport java.util.Properties\n\n';
  const header = '''val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

''';
  const signing = '''    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { file(it as String) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

''';
  var out = text.replaceFirstMapped(androidBlock, (m) => '$header${m[0]}');
  out = out.replaceFirstMapped(buildTypes, (m) => '$signing${m[0]}');
  out = out.replaceFirst(debugSigning, 'signingConfigs.getByName("release")');
  return '$imports$out';
}

Future<void> main() async {
  if (!Directory('android/app').existsSync()) {
    fail('android/app not found. Run "flutter create ." first, from the project root.');
  }

  final keystore = File('android/upload-keystore.jks');
  final props = File('android/key.properties');

  if (keystore.existsSync()) {
    stdout.writeln('Keystore already exists, keeping it: ${keystore.path}');
  } else {
    stdout.writeln('Creating the signing key. keytool will ask you some questions.');
    stdout.writeln('Choose a strong password and REMEMBER it.');
    stdout.writeln('When it asks for the key password, just press RETURN.');
    final process = await Process.start(
      'keytool',
      [
        '-genkey', '-v',
        '-keystore', keystore.path,
        '-keyalg', 'RSA',
        '-keysize', '2048',
        '-validity', '10000',
        '-alias', 'upload',
      ],
      mode: ProcessStartMode.inheritStdio,
      runInShell: true,
    );
    final code = await process.exitCode;
    if (code != 0 || !keystore.existsSync()) {
      fail('keytool failed. Is Java installed? Android Studio ships keytool in its '
          '"jbr/bin" folder; add that folder to PATH and try again.');
    }
  }

  if (props.existsSync()) {
    stdout.writeln('key.properties already exists, keeping it.');
  } else {
    stdout.write('Type the keystore password again (saved only in android/key.properties): ');
    try {
      stdin.echoMode = false;
    } catch (_) {}
    final password = stdin.readLineSync() ?? '';
    try {
      stdin.echoMode = true;
    } catch (_) {}
    stdout.writeln();
    if (password.isEmpty) fail('No password entered.');
    props.writeAsStringSync('storePassword=$password\n'
        'keyPassword=$password\n'
        'keyAlias=upload\n'
        'storeFile=../upload-keystore.jks\n');
  }

  final groovy = File('android/app/build.gradle');
  final kotlin = File('android/app/build.gradle.kts');
  final gradle = groovy.existsSync()
      ? groovy
      : kotlin.existsSync()
          ? kotlin
          : fail('No android/app/build.gradle(.kts) found.');
  final text = gradle.readAsStringSync();

  if (text.contains('key.properties')) {
    stdout.writeln('${gradle.path} already reads key.properties. Nothing to patch.');
  } else {
    final patched =
        gradle.path.endsWith('.kts') ? patchKotlin(text) : patchGroovy(text);
    if (patched == null) {
      fail('Could not patch ${gradle.path} automatically (unexpected layout).\n'
          'Follow docs/release/SIGNING_MANUAL.md instead.');
    }
    File('${gradle.path}.bak').writeAsStringSync(text); // backup of the original
    gradle.writeAsStringSync(patched);
    stdout.writeln('Patched ${gradle.path} (backup: ${gradle.path}.bak).');
  }

  stdout.writeln('\nDone. Next:  flutter build apk --release');
}
