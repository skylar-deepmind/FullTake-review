# T-022 餐照抠图、装盘与本地存储

2026-11-29 实装。新餐照在 iPhone 上处理。通过前景完整度和餐食检查的照片按内容配圆盘、深碗、木托板或杯垫。同一餐的多个前景可用托板。判断不够稳时，用细边框呈现完整画面。详情的「看原图」和「看装盘」可来回切换。

餐照只在 FullTake 的本地容器中保存。系统分享保留 JPEG 和「存储到文件」，移除了系统的存入照片活动。待补记继续分享完整餐照。已补记时，分享图采用详情正在查看的餐照版本，并合成原有小猫、拍摄日期和餐别图标。

## 抠图验证

使用系统 Vision 生成蒙版，再检查边缘截断、主体覆盖率、画面位置、餐食类别和重叠的手。对部分贴边照片提高分析图的对比度。对于仍贴边的单主体照片，用随 App 打包的 U²-Net Portable 补救，并要求原向和镜像的蒙版重合，以及补救结果和系统检测覆盖同一主体。原照片用于最终呈现。[Apple Vision](https://developer.apple.com/documentation/vision/vngenerateforegroundinstancemaskrequest) · [U²-Net](https://github.com/xuebinqin/U-2-Net)

| 样本 | 仅使用 Vision 的装盘数 | 加入补救后的装盘数 | 目视通过 | 自动回退 |
| --- | ---: | ---: | ---: | ---: |
| 开发集 233 张 | 28 | 58 | 48 | 175 |
| 独立留出集 100 张 | 12 | 24 | 18 | 76 |
| 共 333 张 | 40 | 82 | 66 | 251 |

- 开发集含 Food-101 验证集 51 类的 204 张照片、28 张公开高分辨率照片和 1 张项目餐照。之后在相同参数下另测 Food-101 其余 50 类的 100 张照片。覆盖汤碗、盘餐、糕点、饮料、外卖、多人共享餐桌、手部入镜和餐食贴边。[Food-101](https://huggingface.co/datasets/ethz/food101) · [公开样本来源](../../DerivedData/Verification/T-022/pexels-sources.json) · [Wikimedia Commons 样本](../../DerivedData/Verification/T-022/commons-sources.json)
- 在 macOS 15.6.1 上运行 App 使用的 Vision 和 Core ML 实现，并逐张检查全部 82 个装盘结果。通过标准为主要餐食完整、配菜无明显缺失、边缘自然。16 张有配菜遗漏、手部或餐具残留、容器或主体截断等问题。综上，24.6% 的样本自动装盘，19.8% 的全体样本获得目视通过的装盘结果。照片仍可在详情打开完整画面。
- 已核对两批结合原图、系统蒙版和最终结果的输出。[开发集结果](../../DerivedData/Verification/T-022/Final-shipped/results.json) · [留出集结果](../../DerivedData/Verification/T-022/Holdout-final/results.json) · [目视判定](../../DerivedData/Verification/T-022/Audit/manual-review.csv) · [逐图对照](../../DerivedData/Verification/T-022/Audit/)

## 画质与大小

- 用全画幅照片生成最长边 2560 px 的 HEIC，质量参数为 0.88。HEIC 编码失败或文件更大时保留拍摄 JPEG。每餐仅存一份全画面和通过检查时才有的灰度 PNG 蒙版。蒙版中位数为 7.3 KiB，装盘效果和列表预览按需生成。第二个模型在安装包内占约 2.5 MiB。
- 27 张最长边至少 2800 px 的餐照，从 45.76 MiB 压到 22.23 MiB，含蒙版共减少 51.4%。将 JPEG 和 HEIC 调整到相同尺寸比较，1440 px 的 SSIM 中位数为 0.990、最低为 0.982，2560 px 的中位数为 0.982、最低为 0.967。对比过 0.82、0.88、0.93 三档参数，选用 0.88。尺寸归一后测出的 SSIM 反映编码差异，缩小后的照片仍会减少可供进一步裁切的细节。[逐张大小和画质](../../DerivedData/Verification/T-022/Storage-Quality/quality.json) · [样本对照](../../DerivedData/Verification/T-022/Storage-Quality/Quality-Comparison.jpg)
- 旧 JPEG 记录可继续读取。删除一餐会移除照片、蒙版和记录。分享临时文件会在面板结束时清理，下次启动也会清理超过一天的分享临时文件。

## App 验收

- iOS 18.6 和 26.3.1 模拟器各通过 10 项测试，跳过 1 项真机相机用例。iPhone 15 Pro Max（iOS 27.2.1）通过 11 项测试。通用 iPhone Release 构建通过，核对 App 内包含编译后的模型和许可证文件。[iOS 18.6](../../DerivedData/Verification/T-022/ios18-final.xcresult) · [iOS 26.3.1](../../DerivedData/Verification/T-022/ios26-final.xcresult) · [iPhone](../../DerivedData/Verification/T-022/device-final.xcresult) · [Release](../../DerivedData/Verification/T-022/release-final.log)
- 在真机运行两种抠图模型的餐照样本测试，覆盖前景输出和图像编码。用相机路径拍两张并完成灵动岛和应用内两条补记流程。核对系统分享仍识别 JPEG，保留「存储到文件」并移除存入相册活动。未读取系统相册库存来计数。
- 用含真实餐照的模拟器隔离样本查看圆盘、深碗、木托板、原图细框、杯垫，实测来回切换原图和装盘。核对竖向原图详情保留画面以及与时间线布局相容。[五种效果](../../DerivedData/Verification/T-022/Previews/Comparison.png) · [时间线](../../DerivedData/Verification/T-022/Previews/00-timeline.png) · [切换后原图](../../DerivedData/Verification/T-022/Previews/06-original-toggle.png)

## 重跑照片批测

在项目根目录执行。将最后一行的输入目录换成待测 JPEG 目录。

```sh
mkdir -p DerivedData/T-022-model
xcrun coremlc compile FullTake/Models/MealSubject.mlpackage DerivedData/T-022-model \
  --deployment-target 13.0 --platform macos
swiftc -O -parse-as-library FullTake/MealPhotoProcessing.swift FullTake/MealSubjectModel.swift \
  FullTake/FoodCoverageModel.swift tools/meal-photo-benchmark.swift -o DerivedData/meal-photo-benchmark
FULLTAKE_PHOTO_MODEL=DerivedData/T-022-model/MealSubject.mlmodelc \
  DerivedData/meal-photo-benchmark DerivedData/Verification/T-022/Inputs DerivedData/photo-benchmark
```

每张照片的存储格式、大小、蒙版大小和耗时写入 `results.json`。一次输出包含系统原始前景和最终蒙版，便于对照。加入 `FULLTAKE_FOOD_MODEL` 可测覆盖检查和配菜补救，省略两种模型路径可测仅使用 Vision 的方案。

## 配菜遗漏与边缘复测

2026-11-29 增加食物专用的覆盖检查。模型分别识别原向和镜像照片。通过两次识别确认的配菜逐块核对，主菜面积大时也能检出小配菜漏抠除的情况。系统有完整主体时用原蒙版。需要补救时，参考另一份前景结果恢复断开的餐食并细化边缘。照片边缘出现长直断口，或抠图边缘内外都有明显食物时，回退到完整照片。仅有食物像素的蒙版遇到明显汤饮时也回退，保留真实容器。新增 Core ML 模型来自 MIT 许可的 MobileNetV2 DeepLabV3+ 权重，量化后约 4.4 MiB。[模型来源](https://huggingface.co/mawiie/food-segmentation-mobilenet/tree/93d8c84b121ecce76ed752be538e01d72df15825) · [转换脚本](../../tools/build-food-coverage-model.py)

### 144 张新照片的同图对照

冻结规则后，从 FoodSeg103 验证集另取 144 张真实照片。采样行与此前三批带标注照片互斥。两版使用同一输入。逐图核对所有有抠图输出的 59 张，结合配料标注和目视判断。标注检查要求总食物可见面积保留至少 90%，占食物面积至少 3.5% 且超过最低像素数的独立食物区域至少保留 68%。目视复核识别裸露液面、明显桌面或盘面残留及容器截断。[FoodSeg103](https://huggingface.co/datasets/EduardoPacheco/FoodSeg103) · [采样清单](../../DerivedData/Verification/T-022/Refinement/final-audit-sources.json)

| 算法 | 抠图通过 | 误抠 | 带框原图 |
| --- | ---: | ---: | ---: |
| 优化前 `fa7542d` | 30 / 144（20.8%） | 20 / 144（13.9%） | 94 |
| 优化后 | 40 / 144（27.8%） | 7 / 144（4.9%） | 97 |

旧版误抠照片中，4 张现可正确装盘，11 张转为带框原图。另有 7 张从原图升级为完整抠图，1 张原来通过的照片转为原图。7 张现存误抠中，2 张来自旧版回退，5 张是两版均未通过的案例。拼图、夹杂的小杯饮品和截断的真实容器仍有残留问题。仅按配料像素和规则计算的通过数为 32 → 44。附上两份逐图评分，便于检查目视补充的判定。[逐图复核结果](../../DerivedData/Verification/T-022/Refinement/Review/FinalAudit-review.csv) · [像素评分](../../DerivedData/Verification/T-022/Refinement/RefinedFinalAudit-score.csv) · [典型前后对照](../../DerivedData/Verification/T-022/Refinement/Review/Examples.jpg)

### 应用和存储核验

- 两版存下的 144 份完整照片逐字节比对一致。自动装盘的蒙版中位数从 6.7 KiB 增至 9.5 KiB，仍按需生成呈现。相册和临时文件沿用本任务现有流程。
- 两台模拟器各通过 11 项测试，跳过 1 项真机相机用例。新增测试复核配菜遗漏、靠边直切和随 App 打包的专用模型推理。通用 iPhone Release 构建通过，最低版本为 iOS 17.0。配对 iPhone 当前不可连接，本轮未验证真机拍摄及耗时。[iOS 18.6](../../DerivedData/Verification/T-022/Refinement/ios18-delivery.xcresult) · [iOS 26.3.1](../../DerivedData/Verification/T-022/Refinement/ios26-delivery.xcresult) · [Release](../../DerivedData/Verification/T-022/Refinement/release-delivery.log)

重跑时使用上面的照片批测命令。先将 `FullTake/Models/FoodCoverage.mlpackage` 用 `xcrun coremlc compile` 编译为 macOS 14.0 模型，并把编译后的路径传给 `FULLTAKE_FOOD_MODEL`。保留 `FULLTAKE_PHOTO_MODEL`，并分别运行有无食物专用模型的两次批测，可复核同一输入的差异。

## 拍摄提示与拍后确认原型

2026-11-29 交付会话内可点击原型。快门上方用一句「退一点拍，把整餐和配菜都拍进去。」提示构图。快门后展示装盘结果或带框原图，两种结果都提供「重拍」和「确认保存」。重拍返回取景，确认保存后该餐才出现在日记中，状态为待补记。

- 用项目餐照与此前验证过的多盘贴边照模拟两种拍摄结果。可切换全屏预览、底部确认和原图对照三种布局。
- 已在浏览器逐版走通两种拍摄结果、重拍、关闭相机和确认保存。重拍后退出可以看到空日记，两种结果确认后均会出现待补记记录。另核对 320 px 窄视口和键盘触发快门。[窄屏预览](../../DerivedData/Verification/T-022/CapturePrototype/Narrow-original-compare.png) · [确认后的日记](../../DerivedData/Verification/T-022/CapturePrototype/Diary.png)
- 2026-12-01 将拍后操作改成两个圆形图标按钮：红底白色回转箭头重拍，绿底白色对勾确认保存。浏览器复测三种布局，图标均出现，重拍返回取景，确认后写入日记。
- 2026-12-01 选定底部确认布局。按主页的日记灰和空白页白色提供日记灰通栏、白底悬浮、白灰双层三版，两个圆按钮的图标均放大到 28 px、线宽加粗到 3.4 px。三版均可切换装盘和带框原图，重拍及确认写入日记均通过。另核对 320 px 下的带框原图和按钮。[三版对照](../../DerivedData/Verification/T-022/CapturePrototype/Bottom-comparison.png) · [窄屏带框原图](../../DerivedData/Verification/T-022/CapturePrototype/Bottom-split-narrow.png)

## 日记灰通栏实装

2026-12-01 将第 1 版接入 iPhone 相机。快门上方显示「退一点拍，把整餐和配菜都拍进去。」拍完从底部展示日记灰面板，根据处理结果显示装盘或带框原图。

- 左侧红色圆按钮用白色粗回转箭头重拍，右侧绿色圆按钮用白色粗对勾确认。按钮为 52 pt，具备独立的辅助功能标签。面板随日记使用同一浅色或深色底板。
- 预览期间只在内存中持有照片和处理结果。重拍会释放本次拍摄结果并回到相机。确认后复用已处理的照片和蒙版，在应用内保存后才返回日记并启动待补记实时活动。写入失败时留在预览，可以再次确认或重拍。
- iOS 26.3.1 模拟器全套通过 12 项，跳过真机专用用例。iOS 18.6 的 iPhone SE（第 3 代）模拟器通过深色模式下的拍后流程。两种结果都覆盖重拍后退出的空日记、确认后出现一餐、重新打开后仍保留这餐及详情出图。[浅色截图](../../DerivedData/Verification/T-022/CaptureReview/ios26-review.png) · [紧凑屏幕深色截图](../../DerivedData/Verification/T-022/CaptureReview/ios18-compact-dark.png) · [iOS 26.3.1 报告](../../DerivedData/Verification/T-022/CaptureReview/ios26.xcresult) · [iOS 18.6 报告](../../DerivedData/Verification/T-022/CaptureReview/ios18-compact.xcresult)
- iPhone 15 Pro Max 真机通过实拍、重拍、确认两餐及实时活动补记。通用 iPhone Release 构建通过，最低系统版本为 iOS 17.0。[真机报告](../../DerivedData/Verification/T-022/CaptureReview/device-final.xcresult) · [Release 构建日志](../../DerivedData/Verification/T-022/CaptureReview/release-final.log)

## 拍摄取景与确认画面对齐

- 2026-12-01 相机改为按比例显示完整取景画面，提示和快门在画面下方。确认页上方按同一构图显示完整原图，下方显示装盘结果或带框原图。[AVFoundation 取景缩放](https://developer.apple.com/documentation/avfoundation/avlayervideogravity/resizeaspect)
- iPhone 15 Pro Max（iOS 27.2.1）同一次拍摄的取景和确认原图均为竖向 3:4。统一到 600 × 800 像素后匹配了 248 个特征点，90% 的偏移小于 1 像素。真机重拍、确认两餐及实时活动补记通过。[截图位置与构图测量](../../DerivedData/Verification/T-022/Framing/frame-match.json) · [真机报告](../../DerivedData/Verification/T-022/Framing/device.xcresult)
- iOS 18.6 模拟器 12 项通过，1 项真机专用测试跳过。iPhone SE（第 3 代）深色模式下核对了装盘和原图预览，两个结果均通过重拍和保存。通用 iPhone 无签名 Release 构建通过。[模拟器报告](../../DerivedData/Verification/T-022/Framing/ios18.xcresult) · [紧凑屏幕报告](../../DerivedData/Verification/T-022/Framing/ios18-compact.xcresult) · [Release 构建日志](../../DerivedData/Verification/T-022/Framing/release.log)

## 装盘角度与盘沿对齐

2026-12-02 修复食物前景看起来悬出餐盘的问题。圆盘用盘面椭圆的宽高比投影食物前景，并把完整前景缩放到内沿。木托板按板面角度和内边距放置。深碗和杯垫保留前景比例，分别按碗口和杯垫定位。拍照与相册预览、日记、详情和已补记分享图都使用这套装盘方式，已经保存的餐照打开时也按此绘制。

- 用横、方、竖三个宽高比渲染圆盘，检查食物的位置、投影比例和盘沿留白。另目视核对三张真实圆盘餐照及木托板、深碗、杯垫的修正前后效果。带框原图的前后渲染文件逐字节一致。[圆盘前后对照](../../DerivedData/Verification/T-022/PlatePerspective/PlateComparison.png) · [其他餐具前后对照](../../DerivedData/Verification/T-022/PlatePerspective/VesselComparison.png)
- iOS 18.6 和 26.3.1 模拟器各通过 15 项测试，跳过 1 项真机专用测试。已核对装盘和带框原图确认页，重拍、确认保存、重启回看与系统分享通过。通用 iPhone 无签名 Release 构建通过，配对的 iPhone 暂不可用。[拍后装盘截图](../../DerivedData/Verification/T-022/PlatePerspective/Capture/plated.png) · [iOS 18.6 报告](../../DerivedData/Verification/T-022/PlatePerspective/ios18.xcresult) · [iOS 26.3.1 报告](../../DerivedData/Verification/T-022/PlatePerspective/ios26.xcresult) · [Release 构建日志](../../DerivedData/Verification/T-022/PlatePerspective/release.log)

## 放大圆盘食物并保留立体感

2026-12-02 抬高圆盘视角，食物前景的纵向比例从约 58% 提至 92%。沿用现有蒙版逐行量出可见轮廓，把食物放大到盘沿内。用意面、松饼和刺身实拍素材对照低视角、轻俯视和近俯视三版，实装居中的轻俯视方案。木托板、深碗、杯垫和带框原图样本的前后渲染文件逐字节一致。[修正前后](../../DerivedData/Verification/T-022/PlateVolume/BeforeAfter.png) · [三种视角对照](../../DerivedData/Verification/T-022/PlateVolume/ThreeOptions.png)

- 以同样的 324 × 240 pt 画面复核 36 张已有圆盘餐照和蒙版。前景投影面积均增加，中位数为 77%，可见轮廓均在内沿内。松饼由约 133 × 75 pt 变为 132 × 118 pt。[逐图测量](../../DerivedData/Verification/T-022/PlateVolume/plate-audit.csv)
- iOS 26.3.1 模拟器全套通过 15 项。iOS 18.6 的 4 项界面测试全部通过，同轮单元测试有一条比例断言受整数像素取整影响，改为以像素误差判定后，重跑 11 项单元测试全部通过。新增断言覆盖横、方、竖三种比例的矩形及圆形前景。真机专用用例跳过，配对 iPhone 暂不可用。通用 iPhone 无签名 Release 构建及 macOS 餐照批测工具编译通过。[拍后装盘截图](../../DerivedData/Verification/T-022/PlateVolume/Capture/plated.png) · [iOS 18.6 界面测试](../../DerivedData/Verification/T-022/PlateVolume/ios18.xcresult) · [iOS 18.6 单元复测](../../DerivedData/Verification/T-022/PlateVolume/ios18-units.xcresult) · [iOS 26.3.1 报告](../../DerivedData/Verification/T-022/PlateVolume/ios26.xcresult) · [Release 构建日志](../../DerivedData/Verification/T-022/PlateVolume/release.log)

## 装盘新版真机安装

2026-12-02 iPhone 15 Pro Max 连线后，用提交 `6fa0cb7` 构建签名 Release 1.0（Build 2），沿用原签名团队和应用标识，原位更新。安装前设备显示 Build 1，安装后查询确认是 Build 2。用户将用自己的餐照体验装盘。[签名构建](../../DerivedData/Verification/T-022/PlateVolume/Device/signed-release.log) · [安装回执](../../DerivedData/Verification/T-022/PlateVolume/Device/install.json) · [设备版本核验](../../DerivedData/Verification/T-022/PlateVolume/Device/installed-app.json)

## 拍后原图兜底方案

2026-12-04 用用户提供的两张餐照对照多碗餐食的装盘与原图。会话预览提供三种入口，分别是拍后在同一画面切换、双图并排选择，以及低把握时优先显示原图。建议采用同一画面切换，延续现有拍后确认流程。

- 选用原图后，这餐在首页桌布上显示为保持原比例的小圆角矩形，保留小猫与现有餐别位置。已保存的餐照可在详情更改显示方式。已补记的分享图跟随该餐选择，日期与小猫继续显示。
- 在浏览器核对三种选择、保存后首页更新及已保存样式回切。320 px 下拍后预览与首页纵向排列。[窄屏效果](../../DerivedData/Verification/T-022/FallbackDesign/320-preview.png)

### 拍后切换完整原型

2026-12-04 按选定的「拍后切换」串联首页、取景、拍后预览和详情。进入拍后预览先显示装盘，点「原图」可查看整张照片，确认后在首页以矩形展示。详情可更改这餐的显示方式。待补记时分享预览为完整餐照，补记后右滑分享使用这餐选定的样式，并显示日期和猫咪。

- 浏览器核对重拍、确认保存、详情回切、两类分享预览和 320 px 窄屏上的右滑操作。[拍后预览](../../DerivedData/Verification/T-022/FallbackFlow/review-original.png) · [首页原图](../../DerivedData/Verification/T-022/FallbackFlow/compact-home.png) · [补记后分享](../../DerivedData/Verification/T-022/FallbackFlow/share-original.png)

### 精简预览和切换方式

2026-12-04 移除拍后重拍、确认保存按钮的可见文字，保留红色回转箭头、绿色对勾和辅助功能名称。用同一张餐照比较点右上角缩略图、点角标、横滑翻页及两张并排点选四种方式。缩略图方案在主图之外预先展示另一种样式。

- 320 px 浏览器复测四种切换、实际横滑与分页点、图标重拍、确认保存和首页原图回写。[四种效果](../../DerivedData/Verification/T-022/CaptureReviewChoices/four-choices.png)

### 实装横滑翻页

2026-12-05 采用第三版「横滑翻页」。拍后查看单张预览，可左右翻页或点分页圆点选择装盘与原图。底部为红色重拍图标和绿色保存图标。原图按完整比例显示，首页以矩形照片直接放在桌布上。

- 首页轻点餐照进入详情。有装盘蒙版的旧餐同样可以切换。所选显示方式随餐保存，影响首页、历史缩略图、饭后补记页面和已补记分享图。对待补记餐发出的是完整照片。缺少装盘结果时直接展示原图。
- 原图和装盘蒙版沿用现有文件。选择原图只写入可选的餐照显示字段，旧记录缺少该字段时沿用原先的装盘或原图结果。单元测试核对切换、重新加载、饱腹感保留和分享成图，原照片和蒙版前后逐字节一致。
- iOS 18.6 的 18 项单元测试通过，实测拍后翻页、图标重拍、处理中反馈，以及系统分享。iPhone 15 Pro Max 以样本餐照实测保存原图、旧餐切回装盘、重启保留和浅色顶栏。构建 33 已原位更新到 FullTake Trial 并启动，更新前后三条记录的文件清单、大小和元数据一致。通用 iPhone Release 无签名构建通过，README 演示已重录。[真机验收](../../DerivedData/Verification/T-022/NativePhotoChoice/iPhone-Installed.xcresult) · [真机画面](../../DerivedData/Verification/T-022/NativePhotoChoice/iphone-comparison.png) · [模拟器验收](../../DerivedData/Verification/T-022/NativePhotoChoice/Simulator-Final.xcresult)
- 正式 App 与内部 TestFlight 沿用相同应用标识，独立 Trial 仍使用另一个容器。[换装正式版说明](../run.md#从-testflight-换到-app-store-正式版)

### 装盘不可用时保留翻页

2026-12-05 构建 33 在抠图未通过时直接展示原图，并隐藏了两页的圆点。用用户提供的多碗餐照复现，原处理流程产出完整 JPEG，蒙版为空。

- 处理完成后两页始终可达。抠图未通过时先显示原图和分页圆点。「装盘」页显示「这张照片未能装盘」，可以点「查看原图」后保存完整画面。装盘页没有可用结果时，确认按钮禁用。
- 用同一张多碗餐照走 iPhone 上的实际抠图逻辑，验证默认原图、横滑到装盘提示、点回原图、保存及首页矩形。模拟器同时通过可装盘翻页、原图兜底、处理中重拍和已保存样式回切。通用 iPhone Release 无签名构建通过，README 演示已重录。独立试用构建 34 已原位更新并启动，更新前后的两条记录文件清单一致。[真机照片](../../DerivedData/Verification/T-022/PhotoFallbackFollowup/iphone-fallback.png) · [真机测试](../../DerivedData/Verification/T-022/PhotoFallbackFollowup/iPhone-Verified.xcresult) · [模拟器测试](../../DerivedData/Verification/T-022/PhotoFallbackFollowup/Simulator.xcresult)

### 保存后收起详情入口

2026-12-05 用户确认在拍后预览确定样式。保存后的餐照按该样式显示，首页和历史日视图的餐照均无详情跳转或长按菜单。历史日视图桌布右上角的「⋯」提供分享、删除及待补记时的补记入口。

- 模拟器验证拍后切换和保存、重启读取、餐照点按与长按、饱腹感长按、系统分享以及历史视图和菜单。通用 iPhone Release 构建通过，README 历史演示已重录。[模拟器流程](../../DerivedData/Verification/T-022/SavedPhotoReadOnly/Simulator.xcresult) · [历史视图与菜单](../../DerivedData/Verification/T-022/SavedPhotoReadOnly/SimulatorArchive.xcresult)
- iPhone 15 Pro Max 的拍后确认和首页餐照操作通过。首次联合运行在进入历史前的短拉断言失败，独立测试通过历史餐照点按、长按和「⋯」分享。FullTake Trial 1.0（构建 35）已原位启动，更新前后试用应用容器内三条餐记录的路径、体积和修改时间一致。[拍后流程](../../DerivedData/Verification/T-022/SavedPhotoReadOnly/iPhone.xcresult) · [历史餐照操作](../../DerivedData/Verification/T-022/SavedPhotoReadOnly/iPhoneActions.xcresult)

### 仅在装盘成功时提供切换

2026-12-05 用户确认仅在有可用装盘结果时显示两页，默认装盘。处理完成但没有可用装盘结果时，直接呈现原图，保留重拍和保存按钮。已重录 [README 演示](../readme/record-meal.gif)。

- 模拟器 18 项单元测试和 3 项界面测试通过，通用 iPhone Release 构建通过。[模拟器验证](../../DerivedData/Verification/T-022/AvailablePhotoSwitching/Simulator.xcresult)
- iPhone 15 Pro Max 用两种样本复测了默认装盘、横滑切换、直接保存原图和处理中重拍。试用构建 36 已原位启动，三条原有记录的文件路径、大小和修改时间一致。[真机验证](../../DerivedData/Verification/T-022/AvailablePhotoSwitching/iPhone.xcresult)

### 原图矩形和桌布手势

2026-12-05 用户要求去掉原图外的圆形裁切，按确认时的方向正常显示，移除之前额外加在历史桌布右上角的「⋯」。日记原图按原比例显示为带细边框的矩形。历史日桌布沿用右滑分享和左滑删除，爪贴继续用于补记。

- 在模拟器验证首页横竖原图、首页分享与其他桌布操作、历史日月年切换与捏合。首轮历史用例选中了处于今天与历史交界的昨天，删除后回到今天，原用例在当前画面未找到撤销恢复的行。改用较早日视图的餐照后，模拟器和真机均通过照片点按、长按、右滑分享、左滑删除和撤销验证。[模拟器回归](../../DerivedData/Verification/T-022/OriginalRectAndSwipe/Simulator.xcresult) · [历史日视图复测](../../DerivedData/Verification/T-022/OriginalRectAndSwipe/SimulatorArchive.xcresult)
- 真机确认横向、纵向原图均为矩形，较早日记的原图保留四角，桌布右上角没有新增控件。通用 iPhone Release 构建通过。试用构建 37 原位启动，原有四条餐记录的文件路径、大小和修改时间一致。README 拍后和历史演示均已重录。[真机画面](../../DerivedData/Verification/T-022/OriginalRectAndSwipe/phone-rectangles.jpg) · [真机手势](../../DerivedData/Verification/T-022/OriginalRectAndSwipe/iPhoneArchive.xcresult)
