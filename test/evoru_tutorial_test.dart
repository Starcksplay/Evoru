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
      'signIn',
      'optional',
      'step1Title',
      'step1Item1Title',
      'step1Item1Body',
      'step1Item2Title',
      'step1Item2Body',
      'step2Title',
      'step2Item1Title',
      'step2Item1Body',
      'step2Item2Title',
      'step2Item2Body',
      'step3Title',
      'step3Body',
      'step4Title',
      'step4Body',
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

    test('every exit path marks it as seen', () {
      // Skip, "Sign in", "Optional", and the Android back
      // button/gesture (PopScope) all store the seen value, so the
      // tutorial never reappears automatically after any of them.
      for (final exit in EvoruTutorialExit.values) {
        expect(
          evoruShouldShowTutorial(evoruTutorialSeenValueAfter(exit)),
          isFalse,
          reason: '$exit must mark the tutorial as seen',
        );
      }
    });
  });
}
