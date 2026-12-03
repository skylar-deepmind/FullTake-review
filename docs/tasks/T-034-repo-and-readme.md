# T-034 清理推送素材并完善 README

## 清理待推送历史

- 核对了 GitHub 两条现有分支。发布分支停在 `29c4878`。保留已发布的历史，仅清理之后的 27 个本地提交。
- 将 T-033 的 10 张高清原稿归档到工作区外的 `FullTake-Design-Archive/T-033/`，逐张核对文件并保存 SHA-256 清单和清理前的 Git bundle。原稿约 18.30 MiB。项目记录继续保留原文件名、提示词和选稿结论，应用与实时活动扩展继续使用各自的定稿资源。
- 在隔离检出逐个比较清理前后的提交。27 个提交的说明、作者、提交次序和归档目录之外的文件树一致，待推送对象里没有这十张原稿。发布分支仍可从 `29c4878` 快进。[验证摘要](../../DerivedData/Verification/T-034/history-verification.txt) · [本地提交映射](../../DerivedData/Verification/T-034/commit-map.txt)
- 新增本地推送检查，对照远端现有对象检查整段新增历史。构建产物和超过检查阈值的非运行资源会列出并阻止推送，正式应用素材和模型仍可正常提交。使用本地模拟远端核对清理前会拦下十张原稿，清理后通过。[清理前](../../DerivedData/Verification/T-034/pre-push-original.log) · [清理后](../../DerivedData/Verification/T-034/pre-push-cleaned.log)
- 本地推送试验确认，一个超过 1 MiB 的原稿即使在下一次提交删除，仍会在推出时被拦截。当前检出已启用仓库钩子。[历史文件拦截](../../DerivedData/Verification/T-034/pre-push-deleted-blob.log)

## README 与合并检查

- 新增中文 [README](../../README.md)，用当前应用界面演示相册记餐、灵动岛补记、历史回顾和分享。录屏使用 iOS 26.3.1 模拟器和仓库示例餐照，经裁切等待段、缩放及色板压缩，四个 GIF 合计 2,117,296 字节。逐段检查了切换、保存反馈、文字可读性与循环端点。只提交压好的 GIF。[录屏流程测试](../../DerivedData/Verification/T-034/demo-actual.xcresult)
- 用户可见变化在同一次合并里同步 README。每次合并前对照实际应用；PR 的自动流程核对确认项、链接及 GIF 体积。模拟已勾选和未勾选的 PR 事件分别通过和报错。GitHub 分支保护与工作流运行等待正常推送后核对。iOS 18.6 的 14 项单元测试通过。[单元测试](../../DerivedData/Verification/T-034/unit.xcresult)
