@TestOn('linux || mac-os || windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/data/evoru_updater.dart';
import 'package:saber/data/saber_version.dart';
import 'package:saber/data/version.dart';

void main() {
  test('pubspec.yaml version matches lib/data/version.dart', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*(\S+)\s*$',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(match, isNotNull, reason: 'version field must exist in pubspec.yaml');
    expect(match!.group(1), '$buildName+$buildNumber');
  });

  test('Evoru buildName parses as valid SemVer and buildNumber is positive', () {
    final parsed = EvoruSemVer.tryParse(buildName);
    expect(parsed, isNotNull, reason: 'buildName=$buildName must be valid SemVer');
    expect(buildNumber, greaterThan(0));
  });

  test('Check that metainfo <release> tags are in the right place', () async {
    final flatpakMetadata = File('flatpak/com.adilhanney.saber.metainfo.xml');
    expect(flatpakMetadata.existsSync(), true);
    final flatpakMetadataContents = await flatpakMetadata.readAsString();

    final releaseParentTag = flatpakMetadataContents.indexOf('<releases');
    expect(
      releaseParentTag,
      isNot(-1),
      reason: 'No <releases> tag found in Flatpak metainfo',
    );
    final releaseTag = flatpakMetadataContents.indexOf('<release ');
    expect(
      releaseTag,
      isNot(-1),
      reason: 'No <release> tag found in Flatpak metainfo',
    );

    expect(
      releaseTag,
      greaterThan(releaseParentTag),
      reason: '<release> tag is not inside <releases> tag',
    );
  });

  group('SaberVersion class', () {
    test('getters', () {
      final version = SaberVersion.fromNumber(127018);
      expect(version.buildName, '1.27.1');
      expect(version.buildNameWithCommas, '1,27,1');
      expect(version.buildNumber, 127018);
      expect(version.buildNumberWithoutRevision, 127010);
      expect(version.copyWith(revision: 5).buildNumber, 127015);
    });
    test('Equality', () {
      final version = SaberVersion.fromNumber(127018);

      final sameVersion = SaberVersion.fromNumber(127018);
      expect(version == sameVersion, true);
      final sameVersionRevised = SaberVersion.fromNumber(127019);
      expect(version == sameVersionRevised, true);

      final previousVersion = SaberVersion.fromNumber(127000);
      expect(version == previousVersion, false);
      final nextVersion = SaberVersion.fromNumber(127020);
      expect(version == nextVersion, false);
    });
    test('Object overrides', () {
      final version = SaberVersion.fromNumber(127018);
      expect(version.toString(), '1.27.1');
      expect(version.hashCode, Object.hash(1, 27, 1));
    });
    test('bumpMajor', () {
      final version = SaberVersion.fromNumber(127018);
      final bumped = version.bumpMajor();
      expect(bumped.buildName, '2.0.0');
    });
    test('bumpMinor', () {
      final version = SaberVersion.fromNumber(127018);
      final bumped = version.bumpMinor();
      expect(bumped.buildName, '1.28.0');
    });
    test('bumpPatch', () {
      final version = SaberVersion.fromNumber(127018);
      final bumped = version.bumpPatch();
      expect(bumped.buildName, '1.27.2');
    });
  });
}
