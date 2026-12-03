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
