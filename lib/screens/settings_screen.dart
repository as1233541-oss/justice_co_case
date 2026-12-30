// Settings: the language switch (English / اردو). The choice is saved in Hive.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../providers/language_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final locale = ref.watch(languageProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            margin: EdgeInsets.zero,
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.languageTitle,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment<String>(value: 'en', label: Text('English')),
                        ButtonSegment<String>(value: 'ur', label: Text('اردو')),
                      ],
                      selected: {locale.languageCode},
                      onSelectionChanged: (selection) => ref
                          .read(languageProvider.notifier)
                          .setLanguage(selection.first),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.languageHelp,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF6B7785)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
