import 'package:freezed_annotation/freezed_annotation.dart';

part 'emulator.freezed.dart';
part 'emulator.g.dart';

/// 单个模拟器条目，对应 emulators.json 中某个机种下的一个模拟器。
///
/// 字段说明：
/// - [sourceType] 取值为 `github` / `gitlab` / `forgejo` / `playstore` / `website` /
///   `source` / `removed`，决定更新来源抓取策略；`source` 表示仅公开源码、没有
///   可下载的发布版本，`removed` 表示官方仓库已消失，两者都不参与更新检查。
/// - [downloadUrl] 稳定版直接下载 APK 链接（动态指向最新版本），为空时回退到 Releases 页面。
/// - [devUrl] 最新开发版/预览版下载链接，为空表示无独立开发版渠道。
/// - [nightlyUrl] 每夜版/持续构建版下载链接，为空表示无每夜版渠道。
/// - [compatibility] 取值为 `perfect` / `high` / `good` / `medium` / `low`。
/// - [platforms] 表示可运行平台：`android` / `windows` / `linux` / `macos`。
@freezed
class Emulator with _$Emulator {
  const factory Emulator({
    required String id,
    required String name,
    required bool openSource,
    required String sourceType, // github / gitlab / forgejo / playstore / website / source / removed
    required String sourceUrl,
    required String playStoreId,
    required String website,
    required String core,
    required String compatibility, // perfect/high/good/medium/low
    required String minAndroid,
    required String description,
    @Default('') String downloadUrl,
    @Default('') String devUrl,
    @Default('') String nightlyUrl,
    @Default(<String>['android']) List<String> platforms,
    /// PC 版的最低系统或架构要求；空字符串表示请查看官方说明。
    @Default('') String desktopRequirements,
    /// 模拟器官方图标资源路径（如 assets/emulators/dolphin.png）。
    /// 为空时回退到通用手柄图标。
    @Default('') String iconPath,
    /// 发布标签过滤正则。同一仓库发布多个产品（如 Lemon 与 Iron Lemon）时，
    /// 只把标签匹配的 Release 视为本条目的版本；空字符串表示不过滤。
    @Default('') String releaseTagPattern,
  }) = _Emulator;

  factory Emulator.fromJson(Map<String, dynamic> json) =>
      _$EmulatorFromJson(json);
}

extension EmulatorPlatformInfo on Emulator {
  bool supportsPlatform(String platform) => platforms.contains(platform);

  /// 仅公开源码、没有发布版本的条目（需自行编译），不参与更新检查。
  bool get isSourceOnly => sourceType == 'source';

  /// 官方仓库与下载页均已下架或失效的条目。保留条目是为了让已收藏的用户
  /// 看到原因与替代项目，但不再检查更新，也不展示任何下载入口。
  bool get isRemoved => sourceType == 'removed';

  /// 是否存在可供检查更新的官方发布渠道。
  bool get tracksUpdates => !isSourceOnly && !isRemoved;

  /// [releaseTagPattern] 编译后的正则；未配置或格式无效时为 `null`。
  RegExp? get releaseTagFilter {
    if (releaseTagPattern.isEmpty) return null;
    try {
      return RegExp(releaseTagPattern);
    } on FormatException {
      return null;
    }
  }

  bool get supportsDesktop =>
      supportsPlatform('windows') ||
      supportsPlatform('linux') ||
      supportsPlatform('macos');

  String get platformLabel => platforms.map((platform) {
        switch (platform) {
          case 'android':
            return 'Android';
          case 'windows':
            return 'Windows';
          case 'linux':
            return 'Linux';
          case 'macos':
            return 'macOS';
          default:
            return platform;
        }
      }).join(' / ');
}
