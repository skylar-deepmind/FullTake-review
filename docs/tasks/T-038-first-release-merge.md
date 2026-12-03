# T-038 首版合并与收工推送

2026-12-03，用户确认收工推送并将首版合入 GitHub 默认分支 `master`。合并范围包括首版源码、定稿素材、语言支持、README、TestFlight 真机验收和 1.0（22）的送审记录。本轮仅更新发布记录及未推送历史，App 与扩展源码和资源均与送审版本一致。

- 发现三个未推送的历史快照仍包含已关闭的临时站点地址。用保留域名 `.invalid` 替换历史中的账号地址，核对 11 个提交的顺序、说明和文件树。清理前版本保留在本地归档分支，之前已在 GitHub 的提交依旧可快进。[本地提交映射](../../DerivedData/Verification/T-038/commit-map.txt)
- 核对整段新增提交及其 Git 对象。未发现待上传的临时地址、审核联系电话、凭据、构建文件或待归档的大文件，通过仓库的推送检查。
- README 与本次应用源码匹配。抽查相册、灵动岛、历史回顾和分享四段 GIF，共 1,695,395 字节，链接和体积检查通过。正式支持与隐私页面均返回 HTTP 200。[演示复核](../../DerivedData/Verification/T-038/readme-contact-sheet.jpg)
- 在 iOS 18.6 的 iPhone 16 Pro 模拟器上重新运行 14 项单元测试，全部通过。[测试结果](../../DerivedData/Verification/T-038/unit.xcresult)
