import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emuhub/data/models/emulator.dart';
import 'package:emuhub/data/models/emulators_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled emulator configuration is valid and has unique ids', () async {
    final raw = await rootBundle.loadString('assets/emulators.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final config = EmulatorsConfig.fromJson(decoded);

    expect(config.consoles, isNotEmpty);
    expect(config.lastUpdated, isNotEmpty);

    final consoleIds = <String>{};
    final emulatorIds = <String>{};
    const supportedSources = {
      'github',
      'gitlab',
      'forgejo',
      'playstore',
      'website',
      'source',
      'removed',
    };
    const supportedPlatforms = {
      'android',
      'windows',
      'linux',
      'macos',
    };
    const supportedCompatibility = {
      'perfect',
      'high',
      'good',
      'medium',
      'low',
    };

    for (final console in config.consoles) {
      expect(consoleIds.add(console.id), isTrue, reason: console.id);
      expect(console.name, isNotEmpty, reason: console.id);
      expect(console.imagePath, isNotEmpty, reason: console.id);
      final consoleImage = await rootBundle.load(console.imagePath);
      expect(
        consoleImage.lengthInBytes,
        greaterThan(0),
        reason: console.id,
      );

      for (final emulator in console.emulators) {
        expect(emulatorIds.add(emulator.id), isTrue, reason: emulator.id);
        expect(emulator.name, isNotEmpty, reason: emulator.id);
        expect(
          supportedSources,
          contains(emulator.sourceType),
          reason: emulator.id,
        );
        expect(
          supportedCompatibility,
          contains(emulator.compatibility),
          reason: emulator.id,
        );
        expect(emulator.platforms, isNotEmpty, reason: emulator.id);
        expect(
          emulator.platforms.toSet().length,
          emulator.platforms.length,
          reason: emulator.id,
        );
        for (final platform in emulator.platforms) {
          expect(supportedPlatforms, contains(platform), reason: emulator.id);
        }
        if (emulator.supportsPlatform('android')) {
          expect(emulator.minAndroid, isNotEmpty, reason: emulator.id);
        }
        if (emulator.supportsDesktop) {
          expect(emulator.desktopRequirements, isNotEmpty,
              reason: emulator.id);
        }
        if (emulator.releaseTagPattern.isNotEmpty) {
          expect(emulator.releaseTagFilter, isNotNull, reason: emulator.id);
        }

        for (final url in [
          emulator.sourceUrl,
          emulator.website,
          emulator.downloadUrl,
          emulator.devUrl,
          emulator.nightlyUrl,
        ]) {
          if (url.isEmpty) continue;
          final uri = Uri.tryParse(url);
          expect(uri, isNotNull, reason: '${emulator.id}: $url');
          expect(
            uri!.scheme == 'https' || uri.scheme == 'http',
            isTrue,
            reason: '${emulator.id}: $url',
          );
        }

        if (emulator.playStoreId.isNotEmpty) {
          expect(
            RegExp(
              r'^[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*)+$',
            ).hasMatch(emulator.playStoreId),
            isTrue,
            reason: '${emulator.id}: ${emulator.playStoreId}',
          );
        }

        if (emulator.sourceType == 'playstore') {
          if (emulator.playStoreId.isEmpty) {
            expect(emulator.downloadUrl, isEmpty, reason: emulator.id);
          } else {
            expect(
              emulator.downloadUrl,
              'https://play.google.com/store/apps/details?id=${emulator.playStoreId}',
              reason: emulator.id,
            );
          }
        }

        // 固定资产名会在项目发布新版本并修改文件名后立即变成 404。
        // GitHub 适配器会在检查更新时动态取得当前 Release 的实际资产。
        expect(
          emulator.downloadUrl.contains('/releases/latest/download/'),
          isFalse,
          reason: emulator.id,
        );

        if (emulator.downloadUrl.contains(
          'play.google.com/store/apps/details',
        )) {
          expect(emulator.sourceType, 'playstore', reason: emulator.id);
          expect(emulator.playStoreId, isNotEmpty, reason: emulator.id);
        }
      }
    }

    final armsx1 = config.consoles
        .expand((console) => console.emulators)
        .singleWhere(
          (emulator) => emulator.id == 'armsx1',
        );
    expect(armsx1.sourceType, 'github');
    expect(armsx1.iconPath, 'assets/emulators/armsx1.png');
    final armsx1Icon = await rootBundle.load(armsx1.iconPath);
    expect(armsx1Icon.lengthInBytes, greaterThan(0));

    final ryubing = config.consoles
        .expand((console) => console.emulators)
        .singleWhere((emulator) => emulator.id == 'ryubing_pc');
    expect(ryubing.sourceType, 'forgejo');
    expect(
      ryubing.downloadUrl,
      'https://git.ryujinx.app/projects/Ryubing/releases',
    );
    expect(
      ryubing.nightlyUrl,
      'https://git.ryujinx.app/Ryubing/Canary/releases',
    );

    // 本轮从官方 Releases 页面确认存在 prerelease/nightly 的项目。
    // 防止后续目录整理时误删对应渠道，导致列表只剩稳定版。
    const auditedDevelopmentIds = {
      'cemu_pc',
      'dosbox_staging_pc',
      'padforge',
      'mupen64plus_ae',
      'rpcs3_android',
      'ruffle_android',
      'coffee_gb_pc',
      'duckstation_gpl',
      'gamenative',
      'xenios',
      'rpcs3_pc',
    };
    const auditedNightlyIds = {
      'ares_pc',
      'bsnes_pc',
      'cxbx_r',
      'virtual_jaguar_core',
      'pcsx2_pc',
      'ruffle_pc',
      'ymir_pc',
    };
    final allEmulators = config.consoles
        .expand((console) => console.emulators)
        .toList();
    for (final id in auditedDevelopmentIds) {
      expect(
        allEmulators.singleWhere((emulator) => emulator.id == id).devUrl,
        isNotEmpty,
        reason: id,
      );
    }
    for (final id in auditedNightlyIds) {
      expect(
        allEmulators.singleWhere((emulator) => emulator.id == id).nightlyUrl,
        isNotEmpty,
        reason: id,
      );
    }

    final rpcs3 = allEmulators.singleWhere(
      (emulator) => emulator.id == 'rpcs3_pc',
    );
    expect(rpcs3.devUrl, 'https://rpcs3.net/download');
    expect(rpcs3.nightlyUrl, 'https://rpcs3.net/builds');

    // 运行平台以官方 README 与当前 Release 构建资产为依据。对同时发布
    // APK 和桌面包的项目保留全部平台，防止 Windows/Linux/macOS 标签
    // 在目录维护时再次退化成仅 Android。
    const auditedPlatformLabels = <String, Set<String>>{
      'eden': {'android', 'windows', 'linux', 'macos'},
      'citron_neo': {'android', 'windows', 'linux', 'macos'},
      'armsx1': {'android', 'windows', 'linux', 'macos'},
      'armsx2': {'android', 'windows', 'linux', 'macos'},
      'azahar_plus': {'android', 'windows', 'linux'},
      'gearsystem': {'android', 'windows', 'linux', 'macos'},
      'kytyps5_pc': {'windows', 'linux', 'macos'},
      'firebird': {'android', 'windows', 'linux', 'macos'},
      'ymir_pc': {'windows', 'linux', 'macos'},
      'erings_pc': {'windows', 'linux', 'macos'},
      'duckstation_gpl': {'android', 'windows', 'linux', 'macos'},
      'vita3k_plus': {'android', 'windows'},
      'vita3k_pc': {'android', 'windows', 'linux', 'macos'},
      'xenios': {'macos'},
    };
    for (final entry in auditedPlatformLabels.entries) {
      final emulator = allEmulators.singleWhere(
        (emulator) => emulator.id == entry.key,
      );
      expect(emulator.platforms.toSet(), entry.value, reason: entry.key);
    }

    expect(consoleIds.length, 137);
    expect(emulatorIds.length, 470);

    final bachataS4 = config.consoles
        .singleWhere((console) => console.id == 'ps4')
        .emulators
        .singleWhere((emulator) => emulator.id == 'bachata_s4');
    expect(bachataS4.sourceType, 'github');
    expect(
      bachataS4.sourceUrl,
      'https://github.com/JICA98/Bachata-S4',
    );
    expect(bachataS4.playStoreId, 'com.bachatas4.android');
    expect(bachataS4.minAndroid, '12.0');
    expect(bachataS4.platforms, ['android']);
    final bachataS4Icon = await rootBundle.load(bachataS4.iconPath);
    expect(bachataS4Icon.lengthInBytes, greaterThan(0));

    // melonDualDS 在 0.7.0 正式更名为 WatermelonDS。保留原 id 可避免
    // 已有收藏和版本缓存丢失，但所有用户可见信息必须指向新项目身份。
    final watermelonDS = config.consoles
        .singleWhere((console) => console.id == 'nds')
        .emulators
        .singleWhere((emulator) => emulator.id == 'melondualds');
    expect(watermelonDS.name, 'WatermelonDS');
    expect(
      watermelonDS.sourceUrl,
      'https://github.com/SapphireRhodonite/WatermelonDS',
    );
    expect(
      watermelonDS.downloadUrl,
      'https://github.com/SapphireRhodonite/WatermelonDS/releases',
    );
    expect(watermelonDS.minAndroid, '7.0');
    expect(watermelonDS.platforms, ['android']);
    final watermelonDSIcon = await rootBundle.load(watermelonDS.iconPath);
    expect(watermelonDSIcon.lengthInBytes, greaterThan(0));

    final vita3kPlus = config.consoles
        .singleWhere((console) => console.id == 'psvita')
        .emulators
        .singleWhere((emulator) => emulator.id == 'vita3k_plus');
    expect(vita3kPlus.name, 'Vita3K+');
    expect(vita3kPlus.openSource, isTrue);
    expect(vita3kPlus.sourceType, 'github');
    expect(
      vita3kPlus.sourceUrl,
      'https://github.com/nckstwrt/Vita3K-Plus',
    );
    expect(
      vita3kPlus.downloadUrl,
      'https://github.com/nckstwrt/Vita3K-Plus/releases',
    );
    expect(vita3kPlus.core, 'Vita3K');
    expect(vita3kPlus.compatibility, 'medium');
    expect(vita3kPlus.minAndroid, '9.0');
    expect(vita3kPlus.platforms, ['android', 'windows']);
    final vita3kPlusIcon = await rootBundle.load(vita3kPlus.iconPath);
    expect(vita3kPlusIcon.lengthInBytes, greaterThan(0));

    final erings = config.consoles
        .singleWhere((console) => console.id == 'saturn')
        .emulators
        .singleWhere((emulator) => emulator.id == 'erings_pc');
    expect(erings.name, 'erings');
    expect(erings.openSource, isTrue);
    expect(erings.sourceType, 'github');
    expect(erings.sourceUrl, 'https://github.com/user-none/erings');
    expect(
      erings.downloadUrl,
      'https://github.com/user-none/erings/releases',
    );
    expect(erings.compatibility, 'medium');
    expect(erings.minAndroid, isEmpty);
    expect(erings.platforms, ['windows', 'linux', 'macos']);
    final eringsIcon = await rootBundle.load(erings.iconPath);
    expect(eringsIcon.lengthInBytes, greaterThan(0));

    final armsx3 = config.consoles
        .singleWhere((console) => console.id == 'ps3')
        .emulators
        .singleWhere((emulator) => emulator.id == 'armsx3');
    expect(armsx3.sourceType, 'github');
    expect(armsx3.sourceUrl, 'https://github.com/ARMSX2/ARMSX3');
    expect(armsx3.downloadUrl, 'https://github.com/ARMSX2/ARMSX3/releases');
    expect(armsx3.core, 'RPCS3');
    expect(armsx3.compatibility, 'low');
    expect(armsx3.minAndroid, '10.0');
    expect(armsx3.platforms, ['android']);
    final armsx3Icon = await rootBundle.load(armsx3.iconPath);
    expect(armsx3Icon.lengthInBytes, greaterThan(0));

    final xenraOg = config.consoles
        .singleWhere((console) => console.id == 'xbox')
        .emulators
        .singleWhere((emulator) => emulator.id == 'xenra_og');
    final xenra360 = config.consoles
        .singleWhere((console) => console.id == 'xbox_360')
        .emulators
        .singleWhere((emulator) => emulator.id == 'xenra_360');
    for (final xenra in [xenraOg, xenra360]) {
      expect(xenra.name, 'Xenra');
      expect(xenra.openSource, isTrue);
      expect(xenra.sourceType, 'github');
      expect(xenra.sourceUrl, 'https://github.com/Yebot32/xenra');
      expect(
        xenra.downloadUrl,
        'https://github.com/Yebot32/xenra/releases',
      );
      expect(xenra.core, 'x1 box / XenDroid');
      expect(xenra.compatibility, 'low');
      expect(xenra.minAndroid, '10.0');
      expect(xenra.platforms, ['android']);
      final xenraIcon = await rootBundle.load(xenra.iconPath);
      expect(xenraIcon.lengthInBytes, greaterThan(0));
    }

    final purpleTurnip = config.consoles
        .singleWhere((console) => console.id == 'gpu_drivers')
        .emulators
        .singleWhere((emulator) => emulator.id == 'purple_turnip');
    expect(
      purpleTurnip.sourceUrl,
      'https://github.com/MrPurple666/purple-turnip',
    );
    expect(
      purpleTurnip.downloadUrl,
      'https://github.com/MrPurple666/purple-turnip/releases/latest',
    );
    expect(purpleTurnip.minAndroid, '11.0');
    expect(purpleTurnip.platforms, ['android']);
    final purpleTurnipIcon = await rootBundle.load(purpleTurnip.iconPath);
    expect(purpleTurnipIcon.lengthInBytes, greaterThan(0));

    final whitebelyashTurnip = config.consoles
        .singleWhere((console) => console.id == 'gpu_drivers')
        .emulators
        .singleWhere((emulator) => emulator.id == 'whitebelyash_turnip');
    expect(
      whitebelyashTurnip.sourceUrl,
      'https://github.com/whitebelyash/AdrenoToolsDrivers',
    );
    expect(
      whitebelyashTurnip.downloadUrl,
      'https://github.com/whitebelyash/AdrenoToolsDrivers/releases',
    );
    expect(whitebelyashTurnip.core, 'Mesa Turnip / Freedreno');
    expect(whitebelyashTurnip.compatibility, 'medium');
    expect(whitebelyashTurnip.minAndroid, '10.0');
    expect(whitebelyashTurnip.platforms, ['android']);
    final whitebelyashTurnipIcon =
        await rootBundle.load(whitebelyashTurnip.iconPath);
    expect(whitebelyashTurnipIcon.lengthInBytes, greaterThan(0));

    final swiff = config.consoles
        .singleWhere((console) => console.id == 'flash')
        .emulators
        .singleWhere((emulator) => emulator.id == 'swiff');
    expect(swiff.openSource, isFalse);
    expect(swiff.sourceType, 'github');
    expect(swiff.sourceUrl, 'https://github.com/NaviVani-dev/Swiff');
    expect(swiff.downloadUrl, 'https://github.com/NaviVani-dev/Swiff/releases');
    expect(swiff.core, 'Ruffle / AwayFL');
    expect(swiff.minAndroid, '8.0');
    expect(swiff.platforms, ['android']);
    final swiffIcon = await rootBundle.load(swiff.iconPath);
    expect(swiffIcon.lengthInBytes, greaterThan(0));

    final winNative = config.consoles
        .singleWhere((console) => console.id == 'dos')
        .emulators
        .singleWhere((emulator) => emulator.id == 'winnative');
    expect(winNative.openSource, isTrue);
    // 官方 GitHub 组织已消失，条目保留说明但不再提供下载。
    expect(winNative.isRemoved, isTrue);
    expect(winNative.downloadUrl, isEmpty);
    expect(winNative.core, 'Wine / Box64 / FEX');
    expect(winNative.compatibility, 'medium');
    expect(winNative.minAndroid, '8.0');
    expect(winNative.platforms, ['android']);
    final winNativeIcon = await rootBundle.load(winNative.iconPath);
    expect(winNativeIcon.lengthInBytes, greaterThan(0));

    final netherSx2Lsfg = config.consoles
        .singleWhere((console) => console.id == 'ps2')
        .emulators
        .singleWhere((emulator) => emulator.id == 'nethersx2_lsfg');
    expect(netherSx2Lsfg.openSource, isFalse);
    expect(netherSx2Lsfg.sourceType, 'github');
    expect(
      netherSx2Lsfg.sourceUrl,
      'https://github.com/slushiimusic/NetherSX2-Slushii-Turnip-Fix',
    );
    expect(netherSx2Lsfg.core, 'AetherSX2 4248 / LSFG');
    expect(netherSx2Lsfg.compatibility, 'medium');
    expect(netherSx2Lsfg.minAndroid, '8.0');
    expect(netherSx2Lsfg.platforms, ['android']);
    final netherSx2LsfgIcon = await rootBundle.load(netherSx2Lsfg.iconPath);
    expect(netherSx2LsfgIcon.lengthInBytes, greaterThan(0));

    final winlator = config.consoles
        .singleWhere((console) => console.id == 'dos')
        .emulators
        .singleWhere((emulator) => emulator.id == 'winlator');
    expect(winlator.openSource, isTrue);
    expect(winlator.sourceType, 'github');
    expect(winlator.sourceUrl, 'https://github.com/brunodev85/winlator');
    expect(winlator.core, 'Wine / Box86 / Box64');
    expect(winlator.compatibility, 'high');
    expect(winlator.minAndroid, '8.0');
    expect(winlator.platforms, ['android']);
    final winlatorIcon = await rootBundle.load(winlator.iconPath);
    expect(winlatorIcon.lengthInBytes, greaterThan(0));

    final joiPlay = config.consoles
        .singleWhere((console) => console.id == 'rpgmaker')
        .emulators
        .singleWhere((emulator) => emulator.id == 'joiplay');
    expect(joiPlay.openSource, isFalse);
    expect(joiPlay.sourceType, 'website');
    expect(
      joiPlay.sourceUrl,
      'https://joiplay.net/assets/json/downloads.json',
    );
    expect(joiPlay.website, 'https://joiplay.net/');
    expect(joiPlay.core, 'RPG Maker / Ren\'Py / Ruffle / Godot');
    expect(joiPlay.minAndroid, '5.0');
    expect(joiPlay.platforms, ['android']);
    final joiPlayIcon = await rootBundle.load(joiPlay.iconPath);
    expect(joiPlayIcon.lengthInBytes, greaterThan(0));

    expect(
      consoleIds,
      containsAll({
        'ps5',
        'sharp_mz',
        'emulation_tools',
        'switch_2',
        'iphone_os',
        'fantasy_console',
        'nuon',
        'power_mac',
        'xbox_one',
        'playdate',
        'zeebo',
        'windows_mobile',
        'neogeo_cd',
      }),
    );
    expect(
      emulatorIds,
      containsAll({
        'mesence_pc',
        'pcsx_redux_pc',
        'coffee_gb_pc',
        'noods',
        'sharpemu_pc',
        'steam_rom_manager',
        'retrobat',
        'padforge',
        'adamp_pc',
        'sidplaywx',
        'nesd',
        'gearboy_pc',
        'luna_project64_pc',
        'nexium_pc',
        'ngpcraft_pc',
        'copperline_pc',
        'winuae_pc',
        'hbmame_pc',
        'kat5200',
        'winarcadia_pc',
        'gameex',
        'pinballx',
        'gse_speedrun',
        'panda3ds',
        'pcsx2x6_arcade',
        'supermodel_ponmi',
        'negamame_pc',
        'pcbox_pc',
        'xenia_edge_pc',
        'pcfxemu_pc',
        's4w_scanlines',
        'romvault',
        'xenia_manager',
        'gameplay_frontend',
        'bachata_s4',
        'armsx3',
        'whitebelyash_turnip',
        'swiff',
        'winnative',
        'nethersx2_lsfg',
        'winlator',
        'joiplay',
        'vita3k_plus',
        'xenra_og',
        'xenra_360',
        'erings_pc',
        'shadlix_pc',
        'shadps4_qtlauncher',
        'fpps4_pc',
        'kyty_pc',
        'kytyplus_pc',
        'kyty_ps5_pc',
        'anyps5_pc',
        'xenia_canary_pc',
        'citra_mmj',
        'gopher64',
        'fceux_pc',
        'nestopia_ue_pc',
        'punes_pc',
        'skyemu',
        'nanoboyadvance_pc',
        'desmume_pc',
        'clownmdemu_pc',
        'bizhawk_pc',
        'openemu_mac',
        'supermodel_pc',
        'teknoparrot_pc',
        'stella_pc',
        'applewin_pc',
        'snow_pc',
        '86box_pc',
        'winlator_cmod',
        'emudeck',
        'retrodeck',
        'pegasus_frontend',
        'daijishou',
        'obtainium',
        'eglantine_pc',
        'oboromi_pc',
        'touchhle',
        'tic80',
        'fake08',
        'nuance_pc',
        'dingusppc',
        'geargrafx_pc',
        'geargrafx_sgx_pc',
        'gearlynx_pc',
        'jgenesis_pc',
        'amiberry_pc',
        'vamiga_mac',
        'virtualc64_mac',
        'vice_pc',
        'gopher2600_pc',
        'clock_signal_mac',
        'tsugaru_pc',
        'b2_bbc_pc',
        'vcc_coco_pc',
        'freej2me_plus',
        'lightspark_pc',
        'tetanes_pc',
        'ample_mac',
        'lemon_android',
        'hakux',
        'x1box',
        'ps3native',
        'winlator_ludashi',
        'flycast_dojo_pc',
        'primehack_pc',
        'slippi_pc',
        'dsperate',
        'k11mch1_drivers',
        'vbam_pc',
        'hades_pc',
        'hydra_mac',
        'mandarine',
        'threebeans_pc',
        'rokuyon_pc',
        'melonds_ds',
        'hypseus_pc',
        'lindbergh_loader',
        'felix_pc',
        'mariani_mac',
        'cannoli',
        'ludo_pc',
        'bochs_pc',
        'martypc',
        'vircon32',
        'windurango_pc',
        'cranked_pc',
        'zeebx',
        'pockethle',
        'neocd_core',
        'geolith_core',
        'geartowns_pc',
        'rmg_k_pc',
        'nxemu',
        'play_ps2',
        'dosbox_pure',
        'super_zsnes',
        'xbased_pc',
        'iron_lemon',
        'azahar_rf',
        'hollycast',
        'retrogbm',
        'joey64',
        'seedlessds',
        'dolphinxr_pc',
        'watermelonu',
        'peanuts_native',
        'dukeps3',
        'keisho',
        'odin',
        'model3_vulkan_pc',
        'xemu_chihiro_pc',
        'arcadeduck_pc',
        'visual_pinball_x',
        'fivedo_pc',
        'vboycolor',
        'geardox_pc',
        'bannerlator',
        'droiddeck',
        'driver_driver',
        'chonkystation4_pc',
        'neost',
        'test7800_pc',
        'pom2_pc',
        'opencdi_pc',
        'vdream',
        'kirikiroid2',
        'vbear_pc',
        'mil_capivaras_pc',
        'cub_spiele',
        'pc6001vx_pc',
        'nova5_pc',
        'novas_android',
        'novas_pc',
        'hyperhle_reborn',
        'appemulon_pc',
        'pico8_android',
        'mezcal_pc',
        'pockethle_reborn',
        'playdiaemu_pc',
        'oceanblast_pc',
        'dingoopie_pc',
        'nc2000_pc',
        'ember_pc',
        'ogplay',
        'spmp8000emu_pc',
        'neostation',
        'cocoon_fe',
      }),
    );

    // PS4 / PS5 是次世代模拟的重点机种，保证每个机种至少收录多个
    // 独立来源的项目，避免目录整理时只剩单一模拟器。
    final ps4Ids = config.consoles
        .singleWhere((console) => console.id == 'ps4')
        .emulators
        .map((emulator) => emulator.id)
        .toSet();
    expect(
      ps4Ids,
      containsAll({
        'bachata_s4',
        'shadps4_android',
        'shadlix_pc',
        'shadps4_qtlauncher',
        'fpps4_pc',
        'kyty_pc',
      }),
    );
    final ps5Ids = config.consoles
        .singleWhere((console) => console.id == 'ps5')
        .emulators
        .map((emulator) => emulator.id)
        .toSet();
    expect(
      ps5Ids,
      containsAll({
        'sharpemu_pc',
        'kytyps5_pc',
        'kytyplus_pc',
        'kyty_ps5_pc',
        'anyps5_pc',
      }),
    );

    // Switch 2 模拟仍处于早期阶段，保留多个独立来源（PC 与 Android）。
    final switch2Ids = config.consoles
        .singleWhere((console) => console.id == 'switch_2')
        .emulators
        .map((emulator) => emulator.id)
        .toSet();
    expect(
      switch2Ids,
      containsAll({
        'eglantine_pc',
        'oboromi_pc',
        'eden_nx2_pc',
        'eden_sx2a',
        'banana_native',
        'eglantine_zortos_pc',
        'eden_ns2_pc',
      }),
    );

    // 仅源码条目不参与更新检查，必须能直接打开源码仓库。
    for (final emulator in config.consoles.expand((c) => c.emulators)) {
      if (!emulator.isSourceOnly) continue;
      expect(emulator.sourceUrl, isNotEmpty, reason: emulator.id);
      expect(emulator.devUrl, isEmpty, reason: emulator.id);
      expect(emulator.nightlyUrl, isEmpty, reason: emulator.id);
    }

    // 已下架条目不能留下任何会打开失效页面的下载入口。
    final removedIds = <String>{};
    for (final emulator in config.consoles.expand((c) => c.emulators)) {
      if (!emulator.isRemoved) continue;
      removedIds.add(emulator.id);
      expect(emulator.tracksUpdates, isFalse, reason: emulator.id);
      expect(emulator.downloadUrl, isEmpty, reason: emulator.id);
      expect(emulator.devUrl, isEmpty, reason: emulator.id);
      expect(emulator.nightlyUrl, isEmpty, reason: emulator.id);
      expect(emulator.playStoreId, isEmpty, reason: emulator.id);
      expect(emulator.description, isNotEmpty, reason: emulator.id);
    }
    expect(
      removedIds,
      containsAll({'citron_neo', 'winnative', 'ps3native', 'mandarine'}),
    );

    // NovaS 的 Windows 版与 Android 版共用仓库，靠标签前缀区分。
    final novasPc = allEmulators.singleWhere((e) => e.id == 'novas_pc');
    final novasAndroid =
        allEmulators.singleWhere((e) => e.id == 'novas_android');
    expect(novasPc.releaseTagFilter!.hasMatch('v0.2.3'), isTrue);
    expect(novasPc.releaseTagFilter!.hasMatch('android-0.1.2'), isFalse);
    expect(novasAndroid.releaseTagFilter!.hasMatch('android-0.1.2'), isTrue);
    expect(novasAndroid.releaseTagFilter!.hasMatch('v0.2.3'), isFalse);

    // WatermelonU 的仓库里还留有旧的 “CEMU Android” 0.x 发布。
    final watermelonU = allEmulators.singleWhere((e) => e.id == 'watermelonu');
    expect(
      watermelonU.releaseTagFilter!.hasMatch('2.6.097020d-0.0.1'),
      isTrue,
    );
    expect(watermelonU.releaseTagFilter!.hasMatch('0.5'), isFalse);

    // Bannerlator 的仓库还发布 Mali 驱动等组件，只认数字版本标签。
    final bannerlator = allEmulators.singleWhere((e) => e.id == 'bannerlator');
    expect(bannerlator.releaseTagFilter!.hasMatch('3.5.0-pre2'), isTrue);
    expect(bannerlator.releaseTagFilter!.hasMatch('mali-v6'), isFalse);

    // Lemon 与 Iron Lemon 共用同一仓库，必须靠标签过滤区分各自的版本。
    final lemon = allEmulators.singleWhere((e) => e.id == 'lemon_android');
    final ironLemon = allEmulators.singleWhere((e) => e.id == 'iron_lemon');
    expect(lemon.sourceUrl, ironLemon.sourceUrl);
    expect(lemon.releaseTagFilter!.hasMatch('v1.5.0'), isTrue);
    expect(lemon.releaseTagFilter!.hasMatch('ironlemon-v0.2.0'), isFalse);
    expect(ironLemon.releaseTagFilter!.hasMatch('ironlemon-v0.2.0'), isTrue);
    expect(ironLemon.releaseTagFilter!.hasMatch('v1.5.0'), isFalse);

    // Azahar RF 的仓库同时发布模拟器与 Turnip 驱动，只认提交哈希标签。
    final azaharRf = allEmulators.singleWhere((e) => e.id == 'azahar_rf');
    expect(azaharRf.releaseTagFilter!.hasMatch('333d9c782'), isTrue);
    expect(azaharRf.releaseTagFilter!.hasMatch('b4888ba34-rc'), isTrue);
    expect(azaharRf.releaseTagFilter!.hasMatch('turnip-v51'), isFalse);

    final pcEmulators = config.consoles
        .expand((console) => console.emulators)
        .where((emulator) => emulator.supportsDesktop)
        .toList();
    expect(pcEmulators.length, greaterThanOrEqualTo(130));
    expect(pcEmulators.any((emulator) => emulator.id == 'pcsx2_pc'), isTrue);
    expect(pcEmulators.any((emulator) => emulator.id == 'rpcs3_pc'), isTrue);
    expect(pcEmulators.any((emulator) => emulator.id == 'xenia_pc'), isTrue);
    expect(pcEmulators.any((emulator) => emulator.id == 'cemu_pc'), isTrue);
    expect(pcEmulators.any((emulator) => emulator.id == 'ryubing_pc'), isTrue);

    for (final emulator in pcEmulators) {
      expect(emulator.iconPath, isNotEmpty, reason: emulator.id);
      final icon = await rootBundle.load(emulator.iconPath);
      expect(icon.lengthInBytes, greaterThan(0), reason: emulator.id);
    }

    for (final console in config.consoles) {
      if (console.id == 'gpu_drivers') continue;
      expect(
        console.emulators.any((emulator) => emulator.supportsDesktop),
        isTrue,
        reason: '${console.id} 缺少 PC 平台模拟器',
      );
    }
  });
}
