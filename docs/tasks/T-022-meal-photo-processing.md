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
  tools/meal-photo-benchmark.swift -o DerivedData/meal-photo-benchmark
FULLTAKE_PHOTO_MODEL=DerivedData/T-022-model/MealSubject.mlmodelc \
  DerivedData/meal-photo-benchmark DerivedData/Verification/T-022/Inputs DerivedData/photo-benchmark
```

每张照片的存储格式、大小、蒙版大小和耗时写入 `results.json`。一次输出包含系统原始前景和最终蒙版，便于对照。省略 `FULLTAKE_PHOTO_MODEL` 可测仅使用 Vision 的方案。
