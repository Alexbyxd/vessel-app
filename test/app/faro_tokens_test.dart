import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

void main() {
  group('Faro Pastel tokens contract (app/DESIGN.md)', () {
    late String design;
    late Map<String, String> declaredColors;

    setUpAll(() {
      design = _findDesignMd().readAsStringSync();
      final frontMatter = RegExp(
        r'^---\s*\n([\s\S]*?)\n---\s*(?:\n|$)',
        multiLine: true,
      ).firstMatch(design);
      expect(frontMatter, isNotNull, reason: 'DESIGN.md must start with frontmatter');

      final colorsBlock = RegExp(
        r'^colors:\s*\n((?:[ \t]+[^\n]*\n?)*)',
        multiLine: true,
      ).firstMatch(frontMatter!.group(1)!);
      expect(colorsBlock, isNotNull, reason: 'frontmatter must declare a colors: block');

      declaredColors = <String, String>{};
      final entryPattern = RegExp(
        r"^\s+([a-z0-9-]+):\s*(.+?)\s*$",
        multiLine: true,
      );
      for (final match in entryPattern.allMatches(colorsBlock!.group(1)!)) {
        final rawValue = match.group(2)!.trim();
        final value = rawValue.replaceAll("'", '').replaceAll('"', '');
        declaredColors[match.group(1)!] = value;
      }
      expect(declaredColors, isNotEmpty);
    });

    test('every declared hex exists in FaroColors.all with the exact value', () {
      final hexPattern = RegExp(r'^#[0-9a-fA-F]{6}$');
      final declaredHex = <String, int>{};

      for (final entry in declaredColors.entries) {
        if (entry.key == 'on-surface-strong') continue;
        expect(
          hexPattern.hasMatch(entry.value),
          isTrue,
          reason: '${entry.key} must be a #rrggbb hex (got ${entry.value})',
        );
        expect(
          FaroColors.all,
          contains(entry.key),
          reason: 'FaroColors.all is missing ${entry.key} declared in DESIGN.md',
        );
        final argb = 0xFF000000 | int.parse(entry.value.substring(1), radix: 16);
        declaredHex[entry.key] = argb;
        expect(
          FaroColors.all[entry.key]!.toARGB32(),
          argb,
          reason: '${entry.key} differs from DESIGN.md ${entry.value}',
        );
      }

      expect(declaredHex, isNotEmpty);
    });

    test('FaroColors.all has no color missing from DESIGN.md', () {
      final extraDeclared = declaredColors.keys
          .toSet()
          .difference(FaroColors.all.keys.toSet());
      expect(
        extraDeclared,
        <String>{'on-surface-strong'},
        reason: 'only the rgba alpha token may sit outside FaroColors.all',
      );

      final missingInDesign = FaroColors.all.keys
          .toSet()
          .difference(declaredColors.keys.toSet());
      expect(
        missingInDesign,
        isEmpty,
        reason: 'FaroColors.all has colors not declared in DESIGN.md',
      );
    });

    test('spot-checks palette, typography, radii, glass and motion tokens', () {
      expect(FaroColors.surface, const Color(0xFFFCFEE8));
      expect(FaroColors.ink, const Color(0xFF2B2C31));
      expect(FaroColors.purple, const Color(0xFF7A83C3));
      expect(FaroColors.lavenderDeep, const Color(0xFF807FD5));
      expect(FaroColors.mintInk, const Color(0xFF1F6B50));

      expect(FaroText.displayScore.fontSize, 78);
      expect(FaroText.displayScore.fontWeight, FontWeight.w900);

      expect(FaroRadii.hero, 38);
      expect(FaroGlass.blur, 26);

      expect(FaroMotion.container, const Duration(milliseconds: 480));
      expect(FaroMotion.press, const Duration(milliseconds: 140));
    });

    test('motion tokens sheet and spring match DESIGN.md', () {
      String motionRow(String token) {
        final match = RegExp(
          '^\\| `$token` \\|\\s*([^|]+)\\|',
          multiLine: true,
        ).firstMatch(design);
        expect(
          match,
          isNotNull,
          reason: 'DESIGN.md must declare the motion token $token',
        );
        return match!.group(1)!;
      }

      final sheetRow = motionRow('sheet');
      expect(sheetRow, contains('420 ms'));
      expect(sheetRow, contains('cubic-bezier(.05,.7,.1,1)'));

      final springRow = motionRow('spring');
      expect(springRow, contains('520 ms'));
      expect(springRow, contains('cubic-bezier(.3,1.28,.52,1)'));

      final sheetCloseRow = motionRow('sheet-close');
      expect(sheetCloseRow, contains('260 ms'));

      expect(FaroMotion.sheet, const Duration(milliseconds: 420));
      expect(FaroMotion.sheetClose, const Duration(milliseconds: 260));
      expect(FaroMotion.sheetCurve, const Cubic(0.05, 0.7, 0.1, 1));
      expect(FaroMotion.spring, const Duration(milliseconds: 520));
      expect(FaroMotion.springCurve, const Cubic(0.3, 1.28, 0.52, 1));
    });
  });
}

File _findDesignMd() {
  final candidates = <File>[
    File('DESIGN.md'),
    File('../app/DESIGN.md'),
    File('app/DESIGN.md'),
  ];
  for (final candidate in candidates) {
    if (candidate.existsSync()) return candidate;
  }
  throw StateError(
    'Could not locate app/DESIGN.md from ${Directory.current.path}',
  );
}
