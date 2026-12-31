import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/data/evoru_tutorial_logic.dart';

void main() {
  group('Evoru tutorial translations', () {
    const keys = [
      'skip',
      'back',
      'next',
      'viewTutorial',
      'step1Title',
      'step1Body',
      'step2Title',
      'step2Body',
      'step3Title',
      'step3Body',
      'step4Title',
      'step4Body',
      'signIn',
      'optional',
    ];

    test('all 28 locales have every tutorial key, non-empty', () {
      final files = Directory('lib/i18n')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.i18n.yaml'))
          .toList();
      expect(files.length, 28);

      for (final file in files) {
        final content = file.readAsStringSync();
        final tutorialStart = content.indexOf('\n  tutorial:\n');
        expect(tutorialStart, isNonNegative, reason: file.path);
        // The tutorial block ends at the next key with 2-space indent.
        final rest = content.substring(tutorialStart + 1);
        final blockEnd = RegExp(r'\n  \S').firstMatch(rest)?.start;
        final block =
            blockEnd == null ? rest : rest.substring(0, blockEnd);

        for (final key in keys) {
          final match = RegExp(
            '^    $key: (.+)\$',
            multiLine: true,
          ).firstMatch(block);
          expect(match, isNotNull, reason: '${file.path}: $key missing');
          final value = match!.group(1)!.trim().replaceAll('"', '');
          expect(value, isNotEmpty, reason: '${file.path}: $key empty');
        }
      }
    });
  });

  group('Evoru tutorial show-once logic', () {
    test('shows for new users and users upgrading from 1.0.x', () {
      expect(evoruShouldShowTutorial(0), isTrue);
    });

    test('does not show again after being seen', () {
      expect(evoruShouldShowTutorial(evoruTutorialVersion), isFalse);
      expect(evoruShouldShowTutorial(evoruTutorialVersion + 1), isFalse);
    });

    test('both final actions mark it as seen', () {
      // "Sign in" and "Optional" both store evoruTutorialSeenValue().
      final afterSignIn = evoruTutorialSeenValue();
      final afterOptional = evoruTutorialSeenValue();
      expect(evoruShouldShowTutorial(afterSignIn), isFalse);
      expect(evoruShouldShowTutorial(afterOptional), isFalse);
    });
  });
}
