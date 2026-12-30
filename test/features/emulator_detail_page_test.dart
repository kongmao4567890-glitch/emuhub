import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emuhub/data/database/database.dart';
import 'package:emuhub/data/models/console.dart';
import 'package:emuhub/data/models/emulator.dart';
import 'package:emuhub/data/models/emulators_config.dart';
import 'package:emuhub/data/models/version_info.dart';
import 'package:emuhub/features/emulator/emulator_detail_page.dart';
import 'package:emuhub/providers.dart';

void main() {
  const cachedUrl = 'https://github.com/gone/emu/releases/download/v1/emu.apk';

  Future<void> pumpPage(WidgetTester tester, String sourceType) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await tester.runAsync(
      () => database.cachedVersionsDao.upsertFromVersionInfo(
        const VersionInfo(
          emulatorId: 'emu-a',
          version: '1.0.0',
          downloadUrl: cachedUrl,
          isNew: false,
        ),
      ),
    );
    await tester.binding.setSurfaceSize(const Size(500, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          emulatorsConfigProvider.overrideWith(
            (ref) async => _config(sourceType),
          ),
        ],
        child: const MaterialApp(home: EmulatorDetailPage(emulatorId: 'emu-a')),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  // Drift 取消监听时会排一个零时长计时器，须在用例结束前卸载页面并让它触发。
  Future<void> disposePage(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('hides cached download links once a project is removed',
      (tester) async {
    await pumpPage(tester, 'removed');

    expect(find.textContaining('官方仓库已下架或失效'), findsOneWidget);
    expect(find.text('当前最新版'), findsNothing);
    expect(find.text('已下架'), findsWidgets);
    await disposePage(tester);
  });

  testWidgets('keeps download links for projects that are still published',
      (tester) async {
    await pumpPage(tester, 'github');

    expect(find.textContaining('官方仓库已下架或失效'), findsNothing);
    expect(find.text('当前最新版'), findsWidgets);
    await disposePage(tester);
  });
}

EmulatorsConfig _config(String sourceType) => EmulatorsConfig(
      version: '1',
      lastUpdated: '2026-12-30',
      consoles: [
        Console(
          id: 'c',
          name: 'Console',
          vendor: 'various',
          year: 2000,
          icon: 'x',
          imagePath: 'assets/consoles/zeebo.jpg',
          description: 'd',
          emulators: [
            Emulator(
              id: 'emu-a',
              name: 'Emu A',
              openSource: true,
              sourceType: sourceType,
              sourceUrl: 'https://github.com/gone/emu',
              playStoreId: '',
              website: '',
              core: '',
              compatibility: 'medium',
              minAndroid: '8.0',
              description: 'd',
            ),
          ],
        ),
      ],
    );
