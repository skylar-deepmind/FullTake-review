# 产品意图

当前范围状态为 **Confirmed**。初始需求来自用户于 2026-11-28 提供的简报。当日用户明确确认完整首版范围，实施要求见[项目提示词](project-prompt.md)。

界面和交互以[应用设计定稿](../AGENTS.md#设计参照)为准。

## 初始需求

- 面向习惯饭前拍照记录的人，以及希望通过控制饭量管理体重的人。
- 用户可以拍摄餐食照片，通过选择不同饱腹状态的小猫形态，定性记录自己的饱腹感。
- 界面简单。用户可以把图片分享给其他人，也可以通过简单的历史记录回顾。

## Meal photo presentation

For new captures and imports, show one recommended presentation alongside the original before saving. Keep the whole scene in a taped print for shared meals, pots and uncertain cutouts. Use the blue and white bowl for eligible noodle soups and retain conventional plating for other suitable dishes. Respect the saved choice in the diary and share image. See [photo styles](decisions/2026-12-20-D-001-meal-photo-styles.md).

## 首版范围

- **平台和保存**仅面向 iOS，首版以 iPhone 为目标设备。照片和记录存本机，无需注册。iCloud 同步留待后续版本评估。见 `Q-002`、`Q-006`。
- **记录一餐**饭前拍照后可预览并确认保存，或重拍。餐别按拍摄时段自动确定为早、午或晚餐。长按首页餐旁的小猫或待补记爪贴，在原位展开饱腹感选择，按住左右滑动，换档时提供触感，松手保存。见 `Q-001`、`Q-003`、`Q-007`。
- **回顾记录**首页优先显示今天，最新一餐在底部。今天和昨天交界处有阻尼和触感，继续往前翻可进入历史。连续跟随时间浏览最多覆盖最近七个自然日。历史回顾仍可查看单餐。右上角用地球、月亮和太阳切换日、月、年视图，月份可进入月内周记录。见 `Q-005`。
- **分享和删除**今天的餐可删除。完成饱腹感补记后，可通过 iOS 系统分享一张合成图，包含餐照、对应小猫、拍摄日期和无文字餐别图标。昨天和更早的餐仍可查看和记录饱腹感。见 `Q-004`。

逐项选择及完整范围的确认见[决策记录](decisions.md)。

## 成功标准

- 用户能在 iPhone 上饭前拍照并保存，饭后找到同一餐补记饱腹感，也能删除今天的餐。
- 用户能从今天翻到昨天及历史回顾，按拍摄时间由旧到新查看最近一周。左右滑动切换仅限天体模型区域，历史回顾也支持双指缩放。点击月份可展开月内周记录。各层级都能识别饱腹感，重新打开应用后仍能找到本机保存的记录。
- 用户能识别小猫状态之间的差异，并选出符合自己当下感受的状态。
- 用户能查看按拍摄时段判定的餐别。分享图使用保存的餐别图标。
- 今天已补记的餐可发送合成图，今天待补记的餐仅可删除。昨天和更早的餐无分享与删除入口。合成图包含正确的餐照、小猫、拍摄日期和餐别图标。
