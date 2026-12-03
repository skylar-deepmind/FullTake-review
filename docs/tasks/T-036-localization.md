# T-036 App 与支持网站的语言切换

## 语言选择

- App 随 iPhone 首选语言切换，也支持在 iOS 设置里单独选语言。简体中文、繁体中文和英文覆盖首页、用餐回顾、相机权限和提示、补记、分享、VoiceOver 文案、灵动岛和离线隐私政策。历史和分享图日期依 App 语言显示，既有记录、时区和文件名格式保留。
- 网站按浏览器的语言优先级匹配。简中、繁中含有对应地区偏好的用户都会看到相应语言，无法匹配时使用英文。用户可切换语言并留在当前页面。App 中打开网页时，先显示 App 当前使用的语言。
- 公开隐私和支持网址沿用原地址。站点更新时可用 `python3 tools/render-support-site.py <站点静态目录>` 以 `docs/app-store/` 下的文案重新生成页面。各语言的网页隐私政策与离线版共用源文件。[技术支持](https://fulltake-support.invalid/) · [隐私政策](https://fulltake-support.invalid/privacy/)
- 商店资料补齐简体中文、繁体中文和英文文案。上传和真机验收沿用 T-035。[商店资料](../app-store/Listing.md) · [首发准备](T-035-app-store-prep.md)

## 验证

- iOS 18.6 通过 14 项单元测试和 9 项界面测试，另有 3 项需要新版系统或真机。三个语言版本的首页、餐别与待补记文案、隐私入口和离线政策分别核对。[模拟器回归](../../DerivedData/Verification/T-036/simulator.xcresult) · [本地化专项](../../DerivedData/Verification/T-036/language-final.xcresult)
- iOS 26.3 通过灵动岛切换及保存专项，截图核对英文标题和时间完整显示。无签名 Release 归档中验证了 App 和扩展的三份文案资源、相机授权及离线政策。[灵动岛专项](../../DerivedData/Verification/T-036/island.xcresult) · [归档日志](../../DerivedData/Verification/T-036/archive.log)
- 浏览器核对简中、台湾和香港繁中、英文、其他语言回退、显式选择优先级，以及手动切换后在支持与隐私页间跳转。390 px 宽下页面无横向溢出。Sites 第 2 版已公开发布，两个入口、语言选择脚本及六个语言页面均通过免登录访问核对。[繁中手机预览](../../DerivedData/Verification/T-036/privacy-mobile.png)
- README 重录了日期显示有变化的历史回顾 GIF。四段合计 1,695,395 字节，链接和体积检查通过。[录制验证](../../DerivedData/Verification/T-036/history-demo.xcresult)
