# T-051 英文历史页图例间距

用户在全屏交互原型中选定额外下移 `7 pt`。英文月视图和年视图的饱腹图例下移 `7 pt`，页头为图例留出空间，记录区下移 `6 pt`。天体和标题保留原位，中文与日视图沿用原布局。[调整前英文画面](../../DerivedData/Verification/T-051/reference.png)

## 验收

- iOS 26.3.1 的 iPhone 17 Pro 和 iOS 18.6 的 iPhone SE 模拟器均量测英文、简体和繁体的月、年页头。英文图例相对天体下移 `7 pt`，简繁中文保持原始坐标。天体原位，切回日视图时记录区恢复原位置。连续返回历史、天体循环和日期下钻的相关用例共通过 5 项。[iOS 26.3.1](../../DerivedData/Verification/T-051/Spacing-iOS26.xcresult) · [iOS 18.6](../../DerivedData/Verification/T-051/Spacing-Compact.xcresult) · [实装后的英文月、年视图](../../DerivedData/Verification/T-051/legend-plus7.png)
- 通用 iPhone Release 无签名构建通过。README 历史演示使用简体中文，已核对链接和体积。[构建](../../DerivedData/Verification/T-051/release-spacing.log)

Figma 历史回顾定稿已加入英文月、年两个可编辑页头。复核图例纵坐标为页头内 `51 pt`，天体纵坐标为 `0 pt`，对应本地构建 `1.0（1）` 和源码 `cd98e68`。英文样张使用 Inter 近似原生系统字体，实装坐标以模拟器量测为准。[Figma 英文页头](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=489-2158)

2026-12-07 签名 Release `1.1（44）` 已从 `1.1（43）` 原位更新至 iPhone 15 Pro Max 并启动。签名构建检出 `373127c`，应用源码对应 `cd98e68`。安装前后 8 条餐记录和 23 个餐照及记录文件匹配，核对了路径、大小和修改时间。英文间距以两台模拟器量测验收，本轮真机核对安装、启动与记录保留。[签名构建](../../DerivedData/Verification/T-051/Device/signed-build.log) · [安装与记录核对](../../DerivedData/Verification/T-051/Device/install-verification.txt)

Figma 编辑器恢复后，定稿页首与英文月、年页头已标记 `1.1（44）`，已打开对应命名版本确认保存。[Figma 命名版本](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=489-2158&version-id=2430152978366284628)
