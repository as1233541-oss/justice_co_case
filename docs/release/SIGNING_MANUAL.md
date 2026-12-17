# Manual signing steps (if `tool/setup_release_signing.dart` cannot patch Gradle)

1. Create the key (keytool is inside your JDK or Android Studio's `jbr/bin`):
   ```bash
   keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   Press RETURN when it asks for the key password.
2. Create `android/key.properties` (it is git-ignored):
   ```properties
   storePassword=<the password you chose>
   keyPassword=<the same password>
   keyAlias=upload
   storeFile=../upload-keystore.jks
   ```
3. Edit `android/app/build.gradle` (Groovy) or `android/app/build.gradle.kts` (Kotlin).

   **Groovy.** Above `android {` add:
   ```groovy
   def keystoreProperties = new Properties()
   def keystorePropertiesFile = rootProject.file('key.properties')
   if (keystorePropertiesFile.exists()) {
       keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
   }
   ```
   Inside `android {`, above `buildTypes {`, add:
   ```groovy
   signingConfigs {
       release {
           keyAlias keystoreProperties['keyAlias']
           keyPassword keystoreProperties['keyPassword']
           storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
           storePassword keystoreProperties['storePassword']
       }
   }
   ```
   In `buildTypes { release { ... } }` replace `signingConfig = signingConfigs.debug` with
   `signingConfig = signingConfigs.release`.

   **Kotlin.** At the very top of the file add `import java.io.FileInputStream` and
   `import java.util.Properties`. Above `android {` add:
   ```kotlin
   val keystoreProperties = Properties()
   val keystorePropertiesFile = rootProject.file("key.properties")
   if (keystorePropertiesFile.exists()) {
       keystoreProperties.load(FileInputStream(keystorePropertiesFile))
   }
   ```
   Inside `android {`, above `buildTypes {`, add:
   ```kotlin
   signingConfigs {
       create("release") {
           keyAlias = keystoreProperties["keyAlias"] as String?
           keyPassword = keystoreProperties["keyPassword"] as String?
           storeFile = keystoreProperties["storeFile"]?.let { file(it as String) }
           storePassword = keystoreProperties["storePassword"] as String?
       }
   }
   ```
   In the release build type use `signingConfig = signingConfigs.getByName("release")`.
4. `flutter build apk --release`.
