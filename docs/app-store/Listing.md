# FullTake 1.0 · App Store 首发资料

## 下次送审的副标题

These subtitles shipped in [1.2 (52)](2026-12-25-REL-052-release-1-2.md). The original approval and launch copy follow.

2026-12-11 用户确认以下文案。三种语言的 App 名称均为 **FullTake**，副标题随下一版送审录入。下方首发资料保留发布时的文案。App Store Connect · App 信息

| 本地化 | 副标题 |
| --- | --- |
| 简体中文 | 餐照日记 |
| 繁体中文 | 餐點日記 |
| 英语（美国） | Meal Photo Diary |

## 商店文案

| 字段 | 草稿 |
| --- | --- |
| 名称 | FullTake |
| 副标题 | 拍下每一餐，饭后选只猫 |
| 主语言 | 简体中文，添加繁体中文和英语（美国）商店本地化 |
| 主类别 | 美食佳饮（Food & Drink） |
| 关键词 | 餐食日记,拍照记录,美食日历,饱腹感,猫咪,餐照,早餐,午餐,晚餐,灵动岛 |
| 技术支持网址 | [FullTake 技术支持](https://fulltake-support.pages.dev/) |
| 隐私政策网址 | [FullTake 隐私政策](https://fulltake-support.pages.dev/privacy/) |

### 描述

拍下这一餐，吃完再选一只小猫。还饿、刚刚好，或是很撑，一眼就能想起那顿饭吃得怎么样。

- 拍照或从相册选一张。FullTake 会根据照片的时间把它放进早餐、午餐或晚餐。
- 吃完再补记。长按日记里的爪贴，左右滑动来选猫咪。支持灵动岛的 iPhone 也可以从实时活动补记。
- 从「今天」往下拉，按日、月或年翻看以前的餐照。
- 想把这一餐发给朋友，右滑就能预览并分享。补记后可以分享带日期和小猫的餐照。

无需注册，照片和记录保存在你的设备上。适用于 iOS 17 或更新版本的 iPhone。

## 审核备注

FullTake is a meal photo journal for iPhone. It follows the device or per-app language setting and supports English, Simplified Chinese, and Traditional Chinese. No account or login is required. Meal records and image processing stay on the device.

1. On the Today screen, tap Log a Meal (记一餐). Take a photo or use the album icon next to the shutter to choose a photo. The photo picker is also available if camera access is denied. Tap the green checkmark to save.
2. Press and hold the paw next to the saved meal. Slide left or right while holding, then release to save a fullness state. On a compatible iPhone with Live Activities enabled, you can also expand the Dynamic Island activity, choose a cat and tap the center to save.
3. Swipe right on the meal to open sharing. Pull down from the top of the Today journal to see history once there are past records. To see it on a fresh installation, import a photo taken on an earlier date.
4. Tap the information button in the top-right corner of Today to view the privacy policy. The in-app policy is available offline.

## English (U.S.) listing

- Subtitle · A photo journal for meals
- Keywords · meal journal,food diary,meal photos,fullness,cat,breakfast,lunch,dinner,live activity

Take a photo of your meal, then pick a cat when you’re done eating. From still hungry to just right or stuffed, each cat helps you remember how that meal felt.

- Take a photo or pick one from your library. FullTake sorts it into breakfast, lunch, or dinner based on when you took it.
- Touch and hold the paw in your journal and slide sideways to pick a cat. On compatible iPhones, you can also check in from the Dynamic Island.
- Pull down from Today to browse your journal by day, month, or year.
- Swipe right to share a meal. After checking in, you can share a meal photo with its date and cat.

No account needed. Photos and records stay on your device. For iPhone with iOS 17 or later.

## 繁體中文商店文案

- 副標題 · 拍下每一餐，飯後選隻貓
- 關鍵字 · 餐點日記,拍照記錄,美食日曆,飽足感,貓咪,餐點照片,早餐,午餐,晚餐,動態島

拍下這一餐，吃完再選一隻貓咪。還餓、剛剛好，或是很撐，一眼就能想起那頓飯吃得怎麼樣。

- 拍照或從相簿選一張。FullTake 會依照片的拍攝時間，把它放進早餐、午餐或晚餐。
- 吃完再補記。按住日記裡的爪印，左右滑動來選貓咪。支援動態島的 iPhone 也能從即時動態補記。
- 從「今天」往下拉，按日、月或年翻看以前的餐點照片。
- 想把這一餐分享給朋友，往右滑就能預覽並分享。補記後可分享附上日期和貓咪的餐點照片。

不需要註冊，照片和記錄儲存在你的裝置上。適用於 iOS 17 或更新版本的 iPhone。

## App Store Connect 配置

- 沿用现有签名团队，按 `com.fulltake.app` 查找现有应用记录，再决定是否新建。核对名称可用性、协议状态、审核联系人和版权持有人。审核联系人是 Apple 私下联系的人，需填写可用的姓名、电话和邮箱。
- 首发定为免费，排除中国大陆。先通过内部 TestFlight 跑真机流程，正式版本选择审核通过后手动发布。其他地区随账户和当地要求确认。
- App 隐私拟填「未收集数据」。餐照和模型处理留在设备上，用户自行通过系统分享。年龄分级据实际功能答题，由 App Store Connect 给出结果。出口合规据最终二进制和 Apple 问卷填写。
- 欧盟分发需要在 App Store Connect 按实际情况确认经营者身份。如果适用，Apple 会验证并展示相关联系资料。公开支持邮箱和审核联系人独立填写。[Apple 的欧盟经营者要求](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/)
- 三种语言各使用四张 iPhone 截图，顺序为「今天」「照片预览」「历史回顾」「分享预览」。在 iPhone 17 Pro Max 模拟器采集 1320 × 2868 像素原图，并导出 1206 × 2622 像素中屏版本。[大屏截图](../../DerivedData/Verification/T-037/AppStoreScreenshots/) · [中屏截图](../../DerivedData/Verification/T-037/AppStoreScreenshots-medium/) · [Apple 截图规格](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
