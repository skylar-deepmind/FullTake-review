# T-023 从相册导入餐照

2026-12-01 在取景页快门左侧加入相册图标。系统相册一次选择一张照片，沿用装盘或原图预览。确认后保存为待补记的一餐，日记滚动到这条记录。预览中的回转箭头可重新打开相册。

导入优先保留照片内的原拍摄时间与时区。缺少时区时使用当前时区，缺少拍摄时间时使用导入时间。

## 验证

- iPhone 16 Pro（iOS 18.6）和 iPhone 17 Pro（iOS 26.3.1）各通过 14 项，跳过真机相机用例。覆盖快门与相册位置、打开和取消相册、拍照重拍、HEIC 和 PNG 存储格式以及拍摄时间与时区。[iOS 18.6](../../DerivedData/Verification/T-023/iOS18-delivery.xcresult) · [iOS 26.3.1](../../DerivedData/Verification/T-023/iOS26.xcresult)
- iPhone SE（第 3 代，iOS 18.6）用系统相册验证取消、重新选择、再次选中同一张照片并保存。旧 HEIC 餐照以原日期和时区归档，补记结果重启后保留。缺少拍摄时间的 PNG 餐照按导入日期归档。[入口截图](../../DerivedData/Verification/T-023/shutter-album.png) · [相册流程报告](../../DerivedData/Verification/T-023/album-flow-final.xcresult)
- 通用 iPhone 无签名 Release 构建通过，产物最低系统版本为 iOS 17.0。[Release 构建日志](../../DerivedData/Verification/T-023/release.log)

## 真机验收

- 2026-12-01 在 iPhone 15 Pro Max（iOS 27.2.1）通过两项验收。用隔离的测试日记核对相册入口在快门左侧，取消后返回拍摄页，再关闭相机时日记仍为空。[入口与取消报告](../../DerivedData/Verification/T-023/Device/entry.xcresult)
- 通过系统相册导入 HEIC 测试餐照。预览中的回转箭头可再次选中同一张照片，确认后只新增一餐并滚动到该条记录。原拍摄时间为 2001 年 2 月 3 日 22:40（UTC−03:30），归档为当天晚餐。补记「刚刚好」后完全退出再打开，餐照和饱腹状态均保留。[完整流程报告](../../DerivedData/Verification/T-023/Device/album-acceptance.xcresult) · [预览](../../DerivedData/Verification/T-023/Device/import-preview.png) · [归档](../../DerivedData/Verification/T-023/Device/imported-date.png)
- 初次验收的照片在相册中的日期与嵌入文件的原拍摄日期不同。iOS 将相册日期写入交给应用的图片数据，原日期断言失败。两处日期一致的旧照片复测通过。[初次验收日志](../../DerivedData/Verification/T-023/Device/album-flow.log)
- 两张测试照片已从系统图库移除，选图器排序已恢复。已在同一台 iPhone 重新安装并启动正常构建。[清理报告](../../DerivedData/Verification/T-023/Device/cleanup.xcresult) · [安装日志](../../DerivedData/Verification/T-023/Device/restore-app.log)
