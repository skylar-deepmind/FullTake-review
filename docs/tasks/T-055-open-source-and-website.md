# T-055 开源评审、官网首页和 1.1 视频

2026-12-10，用户提出公开课堂项目的开发过程，供老师和同学点评。用户确认先脱敏历史，自有代码使用 MIT，品牌和第三方素材保留原有权利。

## README 与仓库简介

- 英文为默认 README，顶部依次显示标志、用途、三个徽章和官方 App Store 徽章，再提供简体中文和繁体中文入口。移除了课堂评审介绍、官网链接和两个视频入口。仓库 About 使用一句话说明它是一个 iPhone 用餐日记。
- 五项功能每项只放一张 152 px 宽的预览。装盘、补记、历史和分享复用 1.1 的三语实录，设置用对应语言截图。GitHub Markdown 渲染核对通过，三份 README 合计 12 张 GIF，小于 3 MiB。
- 2026-12-10 将 README 同步至两个仓库，核对三个文件的 Git 对象一致。通过 GitHub 实际页面验证英语、简体中文、繁体中文可来回切换，各页加载对应语言的预览与官方 App Store 徽章。两个仓库的 About 已更新，官网地址通过仓库侧栏访问。[页面核验](../../DerivedData/Verification/T-055/ReadmeRefresh/Previews/github-readme-verification.json)
- 公开主分支用脱敏副本快进更新。同步检查覆盖 201 个历史提交、131 个历史图片对象及本轮待推送的 23 个视频对象，未发现私人邮箱、后台地址、常见凭证或个人媒体元数据。

## 公开评审

- 初次公开时 README 提供 App Store、官网与课堂评审入口。当前 README 和官网入口以本页「README 与仓库简介」一节为准。GitHub Issues 用于收集评审意见。
- 检查 Git 作者与提交者邮箱、后台管理链接、个人账户流程记录、常见凭证及媒体元数据。脱敏保留产品决定、实施过程、验证结论、提交顺序和分支关系。
- 保留第三方模型的 Apache 2.0 和 MIT 许可，单列品牌、设计素材和示例餐照的授权范围。
- 原始检查覆盖 195 个可达提交与 68 个历史图片对象。未匹配常见凭证或选定的敏感图片元数据。脱敏副本用 GitHub noreply 地址重算提交哈希，保留公开支持邮箱、App Store 标识和三条远端分支的历史。
- 用户选择用新名称 [FullTake-review](https://github.com/skylar-deepmind/FullTake-review) 公开脱敏历史，原 FullTake 继续私有开发。后续按[公开同步流程](../task-workflow.md#同步公开评审仓库)在用户要求时更新。两个仓库共用三语 README 和 App Store 下载入口，About 侧栏指向同一官网。
- 2026-12-10 发布评审仓库，包含 `master`、`codex/first-release` 和 `codex/app-store-submission`。核对公开历史与私有来源的提交关系和应用源码，脱敏扫描通过。三张早期图标方案图在公开历史中使用压缩预览，原图保存在私有历史。匿名核对仓库可访问、默认为 `master`、MIT 可识别、Issues 已开启、README 与准备的副本一致。另核对原 FullTake 为私有，两个 GitHub 仓库的官网地址一致。[公开仓库](https://github.com/skylar-deepmind/FullTake-review) · [评审入口](https://github.com/skylar-deepmind/FullTake-review/issues)

## 官网与视频

- Hero 参考 LexiCue 的居中标题与真实应用界面，采用 FullTake 原有配色和三语 1.1 截图。方案对比为居中双屏、左文右双屏和左单屏右文。首选居中双屏。支持移至 `/support/`，原来的隐私与更新日志地址保留，根路径仍有直接支持入口。
- 发布范围是网站与仓库说明。沿用 [1.1（45）验收记录](T-053-app-store-1.1.md#正式构建)。视频从初版概念的拍照、选猫和回顾延伸到 1.1 的装盘与原图切换、灵动岛、历史和分享。
- 使用 1.1（45）对应的隔离 iPhone 17 Pro 模拟器（iOS 26.3）录制示例餐照。保存与灵动岛专项各通过 1 项。操作演示约 33 秒，宣传片 34 秒、1920 × 1080、30 fps。核对解码、逐镜画面和宣传片配乐。[操作演示](https://fulltake-support.pages.dev/media/demo.mp4) · [宣传片](https://fulltake-support.pages.dev/zh-hans/#demo-zh-hans) · [视频工程](../../DerivedData/Verification/T-055/Film/SPEC.md)
- 2026-12-10 部署至现有 Cloudflare Pages 生产环境。公网匿名核对 30 个路径与发布包逐字节一致，移动端验证已部署宣传片可播放。站内核对 320 px 和 390 px、简繁英切换及支持、隐私和更新日志。[生产核验](../../DerivedData/Verification/T-055/website-production-verification.json)

现行首页布局见[全屏开场与滚动功能展示](T-056-single-screen-homepage.md)。宣传片和操作演示可通过独立视频地址打开。
