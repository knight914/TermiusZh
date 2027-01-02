# TermiusZh — Termius iOS 简体中文汉化插件

基于开源项目 [emmaforge/TermiusChinese](https://github.com/emmaforge/TermiusChinese) 的 UIKit 运行时汉化方案与词典（词典上游来自 [ArcSurge/Termius-Pro-zh_CN](https://github.com/ArcSurge/Termius-Pro-zh_CN) 桌面汉化规则），并针对 Termius iOS 8.3.1 增加 SwiftUI 文字渲染层拦截和 iOS 实机词条补充。

- Bundle ID：`com.knight914.termiuszh`
- 注入目标：`com.crystalnix.ServerAuditor`（Termius）
- 版本：见 `control`（当前 0.0.7）
- 支持：rootless / roothide 双环境分别构建（macOS GitHub Actions）
- 设备实测：iPhone 14 Pro，iOS 16.4.1，RootHide，Termius 8.3.1

## 原理

- UIKit：swizzle `UILabel`、`UIButton`、`UITextField` placeholder、`UISearchBar`、`UINavigationItem`、`UITabBarItem`、`UIBarButtonItem`、`UISegmentedControl`、`UIAlertController`、`UIAlertAction`、`NSBundle localizedStringForKey:`。
- SwiftUI：Termius 8.x 大量使用 SwiftUI 文本，最终走 UIFoundation `NSCoreTypesetter -_stringDrawingCoreTextEngineWithOriginalString:...`；在该入口替换 `originalString`，同时影响测量与绘制，中文能正常布局。
- 词典编译进 dylib（`zh_dict.h`），无外部资源依赖。
- 整句全匹配（首尾空格除外），不做子串替换；不 hook 终端输出和输入框正文。

## 词条

- 上游桌面版规则转换词典：1278 条
- iOS 8.3.1 实测补充：`zh_additions.json`（设置页、空状态、按钮、Connections 页等）
- 合并生成：`python3 tools/gen_dict.py` → `zh_dict.json` / `zh_dict.h`

## 构建

本机交叉编译仅作降级验证；正式产物使用 GitHub Actions（`.github/workflows/build.yml`，macOS runner，rootless/roothide 独立 job）。

```bash
# 本地验证编译（需 Theos 与工具链）
make package FINALPACKAGE=1
```

## 安装与卸载

- Sileo / Filza 安装对应环境 deb 后，重启 Termius（或 `killall -9 Termius`）。
- 无越狱/TrollStore 方案：CI artifact 同时产出 `TermiusZh-<版本>-<环境>-universal.dylib`，可用 TrollFools 注入 Termius 后彻底杀后台重开。
- 卸载：Sileo/Filza 移除 `com.knight914.termiuszh`，或在 TrollFools 中移除注入；不修改 Termius 应用本体。

## 已知边界

- 终端会话内容、命令输入、主机名/用户名/路径不翻译。
- 带变量插值的动态文案（如带数字的服务状态）只有整句命中词典才翻译。
- 词典为书面常用译法，部分术语与桌面版一致（如 Vaults → 保管库）。

## 版本记录

- 0.0.1：本地尝试编译失败（链接器问题），无产物，不发布。
- 0.0.2：补齐 iOS 实测词条与 SwiftUI 层 hook 后首个 CI 构建版本；macOS runner 缺 ldid，构建失败（无产物）。
- 0.0.3：CI 安装 ldid 后编译成功，但校验步骤因 macOS 无 dpkg-deb 失败（无产物）。
- 0.0.4：编译成功并产出 deb；校验脚本假定 data.tar.gz 而 rootless 包是 data.tar.lzma，校验失败（无产物）。
- 0.0.5：校验修复；rootless deb + universal dylib 成功，roothide job 在 macOS runner 排队 15 分钟被取消。
- 0.0.6：roothide/rootless 0.0.6 构建成功；但独立 universal.dylib 从中间产物 lipo，未带 LC_CODE_SIGNATURE，TrollFools 注入失败。
- 0.0.7：独立 dylib 改为复制 Theos 合并+ldid 签名后的 .theos/obj/TermiusZh.dylib。
