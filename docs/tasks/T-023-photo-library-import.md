# T-023 从相册导入餐照

2026-12-01 在取景页快门左侧加入相册图标。系统相册一次选择一张照片，沿用装盘或原图预览。确认后保存为待补记的一餐，日记滚动到这条记录。预览中的回转箭头可重新打开相册。

导入优先保留照片内的原拍摄时间与时区。缺少时区时使用当前时区，缺少拍摄时间时使用导入时间。

## 验证

- iPhone 16 Pro（iOS 18.6）和 iPhone 17 Pro（iOS 26.3.1）各通过 14 项，跳过真机相机用例。覆盖快门与相册位置、打开和取消相册、拍照重拍、HEIC 和 PNG 存储格式以及拍摄时间与时区。[iOS 18.6](../../DerivedData/Verification/T-023/iOS18-delivery.xcresult) · [iOS 26.3.1](../../DerivedData/Verification/T-023/iOS26.xcresult)
- iPhone SE（第 3 代，iOS 18.6）用系统相册验证取消、重新选择、再次选中同一张照片并保存。旧 HEIC 餐照以原日期和时区归档，补记结果重启后保留。缺少拍摄时间的 PNG 餐照按导入日期归档。[入口截图](../../DerivedData/Verification/T-023/shutter-album.png) · [相册流程报告](../../DerivedData/Verification/T-023/album-flow-final.xcresult)
- 通用 iPhone 无签名 Release 构建通过，产物最低系统版本为 iOS 17.0。配对 iPhone 在测试时离线，真机验收待复核。[Release 构建日志](../../DerivedData/Verification/T-023/release.log) · [真机连接日志](../../DerivedData/Verification/T-023/iphone-entry.log)
