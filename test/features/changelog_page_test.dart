import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emuhub/features/settings/changelog_page.dart';

void main() {
  test('CHANGELOG.md is dated, newest first and never empty', () {
    final sections = parseChangelog(File('CHANGELOG.md').readAsStringSync());
    expect(sections, isNotEmpty);

    final dates = <String>[];
    for (final section in sections) {
      final match = RegExp(r'^(\d{4}-\d{2}-\d{2}) \S').firstMatch(section.title);
      expect(match, isNotNull, reason: section.title);
      expect(section.items, isNotEmpty, reason: section.title);
      dates.add(match!.group(1)!);
    }
    expect(dates, [...dates]..sort((a, b) => b.compareTo(a)));
    // 发布脚本按标题判断哪些小节是新增的，标题重复会漏掉更新内容。
    expect(sections.map((s) => s.title).toSet().length, sections.length);
  });

  testWidgets('shows the bundled changelog', (tester) async {
    final newest =
        parseChangelog(File('CHANGELOG.md').readAsStringSync()).first;
    await tester.pumpWidget(const MaterialApp(home: ChangelogPage()));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(find.text(newest.title), findsOneWidget);
    expect(find.text(newest.items.first), findsOneWidget);
  });
}
