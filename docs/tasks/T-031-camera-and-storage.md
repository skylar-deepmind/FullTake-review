# T-031 发版前核查拍照等待与餐照占用

## 两段等待

- 打开取景页时，首次使用先等待系统授权。打开后在相机队列配置后置广角输入、拍照输出并启动 AVFoundation 会话，然后启用取景与快门。[相机启动](../../FullTake/Camera.swift) · [Apple 会话启动](https://developer.apple.com/documentation/avfoundation/avcapturesession/startrunning())
- 按下快门后，若刚调整曝光，快门等待最新补偿生效，再取回系统拍出的 JPEG。进入预览前，应用依次缩放并尝试 HEIC 编码、运行 Vision 前景分割、用 Core ML 复核餐食覆盖范围，必要时尝试补救蒙版，最后生成预览。两个 Core ML 模型按需初始化。相机拍照路径的这些步骤均在本机运行，确认时才写入记录。[拍后流程](../../FullTake/Camera.swift) · [餐照处理](../../FullTake/MealPhotoProcessing.swift)
- 从先前 iPhone 15 Pro Max 自动化日志的快门事件到首次探测到预览按钮，三次约为 1.4、3.4、4.4 秒，包含自动化轮询，只能作为端到端观察。这次核查依据代码辨识各阶段，未对真机逐段打点。[两次曝光测试](../../DerivedData/Verification/T-026/device-final.log) · [拍摄返回测试](../../DerivedData/Verification/T-030/Return/iphone.log)

## 存放位置与占用

- 确认保存时，每餐在 FullTake 容器的 `Library/Application Support/Meals/<餐记录 ID>/` 写入一张 HEIC 或 JPEG、一份记录 JSON，以及装盘通过时的小 PNG 蒙版。装盘和缩略图按需生成。相册入口读取选中的照片，拍摄与保存路径只写应用容器。系统分享排除了「存储图像」。[保存代码](../../FullTake/MealStore.swift) · [分享代码](../../FullTake/ShareImage.swift)
- 2026-12-03 读取 iPhone 15 Pro Max 上构建 10 的文件清单。6 张 HEIC 共 4,387,221 字节，3 张旧 JPEG 共 6,186,114 字节，3 个蒙版共 14,785 字节，9 个 JSON 共 1,566 字节。文件内容共 10,589,686 字节，未计安装包、文件系统分配空间和临时文件。[真机文件清单](../../DerivedData/Verification/T-031/device-storage.json)

## 新餐照压缩

- 新拍或导入的照片优先编码为最长边 1920 px 的 HEIC，保留质量参数 0.88。JPEG、HEIC 输入已有更小文件时可原样保存。已有记录继续按原文件读取，分享旧 HEIC 的 JPEG 转换仍允许 2560 px。模型仍用 1024 px 的分析图。
- 在 macOS 用相同 27 张高分辨率餐照比较当前和新参数，均保留「取更小的可用文件」策略。照片本身由 23.23 MB 降至 12.93 MB，减少 44.3%，平均约 0.48 MB。按 1440 px 的详情查看尺寸和同一参考图比较，SSIM 中位数分别为 0.978 和 0.984。抽查两档差异最大的三张对照。数值受缩放方式影响，1920 px 的照片用于继续放大或裁切时保留的细节更少。[逐图大小与画质](../../DerivedData/Verification/T-031/quality/ssim.json) · [三张对照](../../DerivedData/Verification/T-031/comparison.jpg)
- 用两版应用处理代码和随附模型复跑同一批照片，确认 27 张的装盘判断完全一致，8 张带装盘的照片合计 76,036 字节的蒙版逐字节一致。[旧版处理结果](../../DerivedData/Verification/T-031/prepared-baseline.json) · [新版处理结果](../../DerivedData/Verification/T-031/prepared-current.json)

## 构建与回归

- iOS 18.6 模拟器 21 项通过，2 项只适用于真机的用例跳过。新增测试确认导入 1800 × 2400 px 的照片得到 1440 × 1920 px 的存储文件，回归覆盖拍后重拍、确认、重启、分享和日期归档。通用 iPhone 无签名 Release 构建通过。iPhone 上的构建 10 用于文件核查，未原位更新压缩改动。[模拟器回归](../../DerivedData/Verification/T-031/simulator.xcresult) · [构建日志](../../DerivedData/Verification/T-031/release.log)

## 缩短拍后等待

- 拿到照片后，先解码完整画面的预览并进入现有确认页，这时即可重拍或重选。压缩、装盘判断和预览合成继续在后台完成，结果出来后才启用确认保存。重拍会取消上一张的处理，只有当前预览可以保存。相机启动和系统拍摄仍遵循原有权限、曝光和画质流程。[拍照确认](../../FullTake/Camera.swift)
- 装盘补救依原有顺序检查全实例、扩边、备用模型。当某一路已经通过餐食覆盖与装盘条件，后面的补救不再计算。应用取消处理时在编码和补救的边界提前退出。[餐照处理](../../FullTake/MealPhotoProcessing.swift)
- iPhone 15 Pro Max 的隔离测试版记录了三次实拍。快门到确认页出现分别为 724、766、801 ms，快门到可保存分别为 2881、981、1145 ms。计时来自应用内部阶段，覆盖对焦与曝光重拍、确认保存和返回今天。正式安装的构建 10 保持原状。[真机阶段计时](../../DerivedData/Verification/T-031/FastPreview/capture-timing-final.tsv) · [真机报告](../../DerivedData/Verification/T-031/FastPreview/iphone.xcresult)
- 使用 144 张餐照比对改动前后的处理结果。47 张通过装盘，全部样本的装盘判断、蒙版、格式和照片大小一致。Mac 批测中位耗时均为约 64 ms。[处理前](../../DerivedData/Verification/T-031/FastPreview/prepared-baseline.json) · [处理后](../../DerivedData/Verification/T-031/FastPreview/prepared-current.json)
- iOS 18.6 模拟器通过 22 项、跳过 2 项真机用例。新增慢处理用例验证照片已显示、保存仍停用、可直接重拍，最终只保存第二张。另在紧凑屏幕重选并保存一张 HEIC，复核重启后的文件和拍摄时间。通用 iPhone 无签名 Release 构建通过，真机的临时验证应用已清理，构建 10 的餐照目录清单一致。[模拟器回归](../../DerivedData/Verification/T-031/FastPreview/simulator.xcresult) · [处理中的确认页](../../DerivedData/Verification/T-031/FastPreview/pending-preview.png) · [相册回归](../../DerivedData/Verification/T-031/FastPreview/album-final.xcresult) · [构建日志](../../DerivedData/Verification/T-031/FastPreview/release.log)

## 详情入口核查

**Historical behavior** — The 2026-12-05 [T-022 revision](T-022-meal-photo-processing.md#保存后收起详情入口) superseded the decision below to retain photo details. See [Q-005](../decisions.md#q-005-历史记录) for saved photos and [Q-004](../decisions.md#q-004-分享图片) for current actions.

- 首页样式的今天和昨天桌布使用滑动操作，点照片不跳转。历史回顾的单日桌布另有单餐入口，昨天经月视图选日期进入单日回顾时也能点开。同一餐的入口行为取决于所在视图，与有没有装盘无关。[日记入口](../../FullTake/HistoryView.swift) · [单日桌布](../../FullTake/JournalArchive.swift)
- 详情可放大查看单张餐照、看确切时间和餐别，以及查看或补记饱腹感。装盘餐照多一个原图和装盘切换按钮。历史桌布长按即有分享和删除，详情本身不承担这两项操作。保留详情入口，待有独立照片预览承接原图和时间时再考虑合并页面。`85666bc:FullTake/MealDetailView.swift`

## 签名真机更新

- 2026-12-03 用户确认首版保留详情页，并要求将拍照提速和照片压缩一起更新到 iPhone。以 `25d2f12` 构建签名 Release 1.0（构建 11），核对 App、实时活动扩展的签名和版本以及两套随包模型。[签名构建](../../DerivedData/Verification/T-031/Installed/signed.log)
- 在 iPhone 15 Pro Max 将构建 10 原位更新为构建 11，并启动确认进程仍在运行。更新前已有 10 条记录，24 个既有文件的路径、大小和修改时间均保留。安装后把应用留给用户实拍。[安装日志](../../DerivedData/Verification/T-031/Installed/install.log) · [启动日志](../../DerivedData/Verification/T-031/Installed/launch.log) · [记录核对](../../DerivedData/Verification/T-031/Installed/verification.txt)

## 继续优化取景和拍后响应

- 已授权时在首页准备相机会话，点「记一餐」时开始取景，可与页面转场重叠。取景一可用即可拍摄。快门按下后保留取景，快门暂时变暗以显示已接收操作，拿到第一张预览图就切换到确认页。首次授权、不可用和拍摄失败仍有对应反馈。相册导入保留进度和取消入口。[相机代码](../../FullTake/Camera.swift) · [Apple 拍摄资源准备接口](https://developer.apple.com/documentation/avfoundation/avcapturephotooutput/setpreparedphotosettingsarray(_:completionhandler:))
- 打开拍摄页时，在后台预热 Vision 前景请求和食物覆盖模型。拍后让 HEIC 压缩和装盘判断并行。从相册选取的照片使用相同处理路径。确认仍保存画面对应的装盘或完整原图。144 张照片的存储文件、装盘判断和蒙版逐字节一致，其中 47 张有装盘结果。在 Mac 上用相同照片对照，处理耗时中位数从 54.6 ms 降到 46.0 ms。[顺序处理数据](../../DerivedData/Verification/T-031/Response/batch-baseline.json) · [并行处理数据](../../DerivedData/Verification/T-031/Response/batch-candidate.json)
- iPhone 15 Pro Max 上两版隔离 Debug 包各实拍 9 次。快门到预览的中位数为 825 → 796 ms，多数耗时在系统交回照片前。预览到可确认中位数为 228 → 176 ms，范围为 211–1843 → 169–184 ms。快门到可确认中位数为 1045 → 980 ms。旧版首轮首次授权与缓存条件有差异，长尾数据用于描述各自观察到的范围。已授权的冷进程首次打开相机到会话就绪，旧版两次为 450–453 ms，新版三次为 416–431 ms。同一进程内重新打开，旧版为 345–355 ms，新版为 390–410 ms。取景计时以会话可用为准，未逐帧测量显示时刻。[阶段数据](../../DerivedData/Verification/T-031/Response/summary.txt)
- iOS 18.6 模拟器 22 项通过、3 项真机或新系统用例按预期跳过。紧凑屏幕复核了相册重选、保存和重启，按原照片时区存下唯一一张 HEIC。iPhone 15 Pro Max 通过多轮开关相机、拍摄、重拍和确认，复核点按对焦、拖动曝光和确认后返回今天。[模拟器回归](../../DerivedData/Verification/T-031/Response/simulator.xcresult) · [相册复测](../../DerivedData/Verification/T-031/Response/album-final.xcresult) · [照片时间和文件](../../DerivedData/Verification/T-031/Response/album-verified.txt) · [真机对照用例](../../DerivedData/Verification/T-031/Response/baseline.xcresult) · [真机新版用例](../../DerivedData/Verification/T-031/Response/candidate.xcresult)
- 签名 Release 1.0（构建 16）已原位更新 iPhone 15 Pro Max 上的构建 15，并启动确认进程在运行。安装前后 12 条餐记录和 28 个文件的路径、大小和修改时间一致。用于计时的隔离包已清理。[签名构建](../../DerivedData/Verification/T-031/Response/signed16.log) · [安装核对](../../DerivedData/Verification/T-031/Response/install-verification.txt)
