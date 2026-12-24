class ReleaseSection {
  const ReleaseSection(this.title, this.items);
  final String title;
  final List<String> items;
}

const releaseFreeNotice = '**本项目完全免费，请勿购买所谓付费版、激活码或解锁服务。**';
const releaseSponsorLink = '☕ [请我喝杯咖啡 · 爱发电](https://afdian.com/a/mikufoxxx)';
const releaseOrbisHighlight =
    '欢迎体验作者的全新作品 **[Orbis](https://orbis.4-ox.com/)** —— 延续同款奶白玻璃美学与立体交互，打造一站式个人 **书 / 漫 / 影 / 音** 空间，在此前架构基础上完成了全面升级：';
const releaseOrbisPerf =
    '**全面性能与流畅度优化**：重构渲染管线与 120Hz 动态高刷调度，显著提升页面切换跟手度与大书库流畅度，大幅降低长时间阅读的内存、存储与功耗开销。';
const releaseOrbisLocal =
    '**更强的本地功能与自定义源**：支持自定义页眉页脚、高亮规则、EPUB 原书样式优先、书签批量清理、更稳定的 iOS/Android 体验，以及自定义书源与开放连接器扩展；此前反馈中的诸多深度问题与需求均已得到完整解决。';
const releaseOrbisLinks =
    '实机演示 [Bilibili 视频](https://www.bilibili.com/video/BV1Z6SxzyEtm/) · 官网 [orbis.4-ox.com](https://orbis.4-ox.com/) · 下载 [GitHub Releases](https://github.com/Hi-Orbis/orbis-releases/releases/latest) · 文档 [Orbis SDK](https://hi-orbis.github.io/orbis-connector-starter/)';
const releaseMaintenanceNotice = releaseOrbisHighlight;
const _epubEmptyCss =
    '修复部分本地 EPUB 因样式表包含空值声明（如 font-weight: ;）导致整本书导入失败的问题。';
const _bookmarks =
    '修复本地书合订本拆分后书签重复翻倍的问题；书签页与阅读器书签面板新增单条删除、批量多选及一键「勾选重复」。';
const _readerPapers =
    '修复阅读器切换夜间后重启恢复日间时无法记忆原配色的问题，并新增 OLED 纯黑阅读背景。';
const _verticalDash =
    '修复竖排阅读本地 EPUB 时，部分破折号（如「─」）未随竖排旋转而横躺显示的问题。';
const _changes = [_epubEmptyCss, _bookmarks, _readerPapers, _verticalDash];
const _androidInstall = '**Android**：直接覆盖更新，不要先卸载旧版。';
const _iosInstall = '**iOS**：提供未签名包，主应用与小组件均需自行签名。';
const _harmonyInstall = '**HarmonyOS**：提供未签名包，需自行签名后安装。';
const _legacyInstall = '**iOS／HarmonyOS 0.5.0 用户**：请先手动更新一次。';
const _backup = '升级、整理存储或同步前，请先备份重要书籍和阅读记录。';
const _footerNote =
    '> 本项目完全免费，$releaseSponsorLink（自愿赞助）。完整说明见应用内「关于 → 重要说明」。';
const publicReleaseNotes =
    '''
### 作者的新项目 · Orbis

$releaseOrbisHighlight

- $releaseOrbisPerf
- $releaseOrbisLocal
- 实机演示：[Bilibili 视频](https://www.bilibili.com/video/BV1Z6SxzyEtm/)
- 官网与介绍：[orbis.4-ox.com](https://orbis.4-ox.com/)
- 最新版本下载：[GitHub Releases](https://github.com/Hi-Orbis/orbis-releases/releases/latest)
- 自定义源与开放连接器文档：[Orbis Connector SDK](https://hi-orbis.github.io/orbis-connector-starter/)

### 本次更新

- $_epubEmptyCss
- $_bookmarks
- $_readerPapers
- $_verticalDash

### 安装说明

- $_androidInstall
- $_iosInstall
- $_harmonyInstall
- $_legacyInstall

$_backup

$_footerNote
''';
const currentReleaseNotes = publicReleaseNotes;
const currentReleaseSummary = [
  releaseOrbisHighlight,
  releaseOrbisPerf,
  releaseOrbisLocal,
  releaseOrbisLinks,
  ..._changes,
  releaseSponsorLink,
];
const currentReleaseSections = [
  ReleaseSection('作者的新项目 · Orbis', [
    releaseOrbisHighlight,
    releaseOrbisPerf,
    releaseOrbisLocal,
    releaseOrbisLinks,
  ]),
  ReleaseSection('本次更新与安装说明', [
    ..._changes,
    _androidInstall,
    _iosInstall,
    _harmonyInstall,
    _legacyInstall,
    _backup,
  ]),
];
