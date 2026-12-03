# T-033 重绘两档饱腹感猫咪

- 以实装的三只橘猫为共同参考，沿用细彩铅毛流、浅奶油色口鼻和暖橘条纹。旧版「撑趴了」取自 `ef9b703`，作为身体重心和神态的参考。
- 上排从左到右为「还饿」A 抬爪讨一口、B 探头闻香、C 站起来够。下排为「吃撑了」A 摊开趴平、B 侧倒露肚、C 扶地坐瘫。六张为独立透明 PNG，供选稿。
- 逐张检查全身轮廓、前后肢、神态和间距，在暖白及深色底上检查边缘，并缩至约 62 px 核对姿态。B 的背景光晕经一次透明背景修订。修订稿与其余五张均按生成输出原样保存。

高清选稿和备选原图已移至仓库外的 `FullTake-Design-Archive/T-033/`，以下保留原文件名。三张定稿的应用用图在 [App 资源目录](../../FullTake/Assets.xcassets)，灵动岛用图在 [实时活动资源目录](../../FullTakeActivity/Assets.xcassets)。

## 生成提示词

使用内置 ImageGen，开启透明背景。参考图 1–3 依次为实装「还饿」「刚刚好」「很撑」；只有「吃撑了」三稿另输入旧版姿态参考。

### 共用提示词

Create one transparent full-body character illustration for FullTake, a meal diary app. Use input images 1, 2, and 3 as strict references for the exact same ginger tabby kitten and the CURRENT rendering style. Match the present short delicate colored-pencil fur strokes and subtle warm watercolor underpainting, delicate individual hair at silhouette, pale butter-cream cheeks, muzzle, bib and toes, honey-orange with darker ginger tabby M forehead mark, pink nose/inner ears, fine whiskers, rounded kitten proportions, amber eyes where open. Match the existing palette, visual softness, and illustrated anatomy as closely as possible. Simple isolated silhouette designed to read at 40–60 pt; one kitten only. Entire silhouette including ears, paws and tail within frame with about 8 percent padding. Transparent background; no cast ground shadow, scenery, kitchen, dishes, food, marks, floating symbols, text, white backing or sticker outline. Distinct physical posture carries the emotion. Soft, storybook warmth and feathery colored pencil, no glossy 3D, thick vector outlines, brown sepia wash, airbrushed photorealism or enlarged cartoon/anime eyes.

### 各稿追加提示词

- hungry-a（`hungry-a.png`）
  Portrait-leaning centered composition, front three-quarter view. Hungry, gently asking for another bite. Sitting forward with its weight on one front paw and lifting the other small curved paw toward the viewer as if asking, ears angled forward, wide softly expectant amber eyes looking up toward a person, small slightly open mouth, a tiny rose tongue barely visible as the kitten moistens a lip. Tail on the ground curves to one side. Read as a polite, insistent request, with open eyes and paw different from reference 2's calm satisfied sit.
- hungry-b（`hungry-b.png`）
  Horizontal full-body three-quarter side composition. Hungry kitten scenting the next bite. On its paws, hips up and back, reaching forward with lowered shoulders and a long extended neck as it sniffs low in front of itself. Eyes alert and fixed ahead, nose and whiskers reaching forward, one forepaw stepping out, tail lifted upright in a soft hook. Weight clearly on the feet and body tense with anticipation. The kitten seems to lean right out toward the smell. No visible target or dish.
- hungry-c（`hungry-c.png`）
  Portrait-leaning frontal composition. Hungry kitten reaching up to see if there is more. It has risen briefly just on its hind paws, with two small forepaws lifted together at different heights close to its chest like a real kitten trying to reach up and peek at food above it. Full body including stable hind-paw footing and tail angled down for balance. Alert ears, chin tipped up, bright amber eyes fixed upward, little tongue touching the upper lip. Compact eager vertical silhouette and natural kitten anatomy.
- full-a（`full-a.png`）
  Input image 4 is an OLDER cat to reference only for the feeling of gravity and fed-up eyes, keep all drawing and character from inputs 1–3. Wide, squat silhouette. Drowsily overstuffed kitten in a low three-quarter frontal belly-down sprawl, its big soft visible belly spreading out sideways, chin sunk completely to floor level slightly turned toward viewer, one front paw relaxed far forward and the other lying diagonally beside the cheek, rear paws relaxed at the sides and tail limp. Uneven half-open amber eyes, tiny relaxed downturned mouth, a funny 'one bite too many' look, comfortable and heavy. Avoid duplicating input 4's pose precisely.
- full-b（`full-b.png`）
  Input image 4 is an OLDER posture/mood reference for the weight of the body, keep the exact drawing and character from inputs 1–3. A wide side-flopped overstuffed kitten, hip and shoulder fully on the ground, soft round cream belly visible raised sideways, hind legs resting forward and loosely apart, both small forepaws loosely resting against belly, one floppy paw opening out. Head low and turned toward viewer, one eye half open, the other gently squinting, cheeks slack and breathing out a small sigh with lightly parted lips. Tail lies flat at the back. Heavy and amused, natural cat anatomy, no pain or illness.
- full-c（`full-c.png`）
  Input image 4 is an OLDER mood reference only, keep drawing and character from inputs 1–3. A three-quarter frontal semi-reclining slumped kitten after one bite too many. Low weight-heavy haunches gently rolled sideways, hind paws relaxed and pointing forward on the ground, broad rounded creamy abdomen visible, shoulder a little low, one naturally bent front paw lying lightly over the belly and the other foreleg out to the side as a prop. Eyes softly squinted and eyebrows relaxed, small closed wry mouth. Tail lies limp curving behind the rump. A clearly seated slouch with a wide low silhouette, real relaxed kitten anatomy.

### 还饿 B 的透明背景修订

Precise background extraction for a PNG app character asset. Image 1 is the edit target: keep its kitten, its exact stretching-and-sniffing body, amber eye, striped orange fur, all its pencils strokes, paws, tail, whiskers, pose, coloring and face as faithfully as possible. Image 2 is a reference only for how clean the cutout's transparent surround and its fine furry edge should be. Remove the entire diffuse gray or warm hazy halo, shadow, vignette and stray partly transparent background pixels around the kitten in image 1, including around the lifted tail, behind the shoulders, below all paws, around the right cheek, in the gaps between legs and under the body. The fur boundary should end naturally and sharply, with fine crisp hair strokes. Set every pixel outside the actual silhouette and fine whiskers to zero alpha. No gradient into the background and no new shadow or stickers. Keep the entire full-body artwork with generous transparent margin at top, bottom and both sides. Output an isolated transparent PNG.

## 选定两端状态并补画「刚刚好」

- 用户选定「还饿」A 抬爪讨一口（`hungry-a.png`）和「吃撑了」A 摊开趴平（`full-a.png`）。以这两张作为三组并排预览的两端。
- 「刚刚好」新增 A 侧坐回头（`just-right-a.png`）、B 收爪伏卧（`just-right-b.png`）和 C 四脚轻站（`just-right-c.png`）。在暖白底和深色底检查透明轮廓，并缩至约 62 px 逐组对照两端猫咪。本轮交付选稿素材及三档对照。

### 「刚刚好」生成提示词

使用内置 ImageGen，开启透明背景。A 和 C 的参考图 1–3 依次为选定的「还饿」A、「吃撑了」A 和实装「刚刚好」。

Create one new transparent full-body illustrated ginger tabby kitten for the middle meal-diary feeling ‘just right’: settled, at ease, pleasantly satisfied, visibly awake and relaxed. Input images 1 and 2 are the two approved sibling illustrations for hungry and overfull, and STRICT artist-style and character-identity references. Input image 3 is the original middle state, reference only for the gently closed smiling eyes and content feeling. Match exactly the delicate short layered colored-pencil fur strokes, subtle watercolor pencil shading, honey-ginger tabby stripes and M forehead marking, pale cream muzzle/chest/toe tips, soft pink triangle nose and inner ears, round head and short kitten limbs, subtle long whiskers. Use the same muted natural warmth, rich fine hand-drawn texture and softly rounded anatomy. Design a materially new silhouette readable next to input 1's hungry lifted paw and upward open eyes and input 2's tired flat sprawl and half-lidded eyes. Keep eyes gently curved closed or softly squinting in a relaxed smile, mouth fully closed, relaxed ears. One kitten only, no props, food, text, signs, backdrop, lighting halo, platform, outline or cast shadow. Full body, keep all ears, paws and tail in the frame with 8–10% outside padding. Isolated true clean transparent PNG with zero alpha outside the silhouette and whiskers, with crisp natural furry edge, no semi-transparent gray or orange haze. Readable at 48–62 pt.

- `just-right-a`
  Three-quarter back/side view of the kitten sitting and glancing softly back over its left shoulder toward the viewer, content with the meal. The rounded stripey back and flank are the large visible shape, head turned far enough that the near cheek and the contours of the closed smiling eyes are visible looking a little downward. Body faces partly away, all visible paws rest naturally at floor level, tail curls loosely around the side and along its feet. Relaxed shoulders and softly lowered chin make this a quiet 'I'm good' gesture. Compact rounded vertical silhouette. Anatomically natural head turn. Avoid front facing sit or raising a paw.
- `just-right-c`
  A natural softly standing kitten in a gentle side profile facing left, looking slightly downward with a soft closed-mouth smile and relaxed closed eyes. All four paws comfortably grounded, shoulders easy, normal softly curved standing spine, no stretching or arched-back gesture. The long soft tail hangs back near ankle height with a small relaxed curled tip and open negative space between tail and body. A distinct horizontally balanced but clearly standing silhouette, with enough clearance under the belly that the feet read at small size. Avoid glancing upward, lifting a paw, or begging, keep emotion pleasantly satisfied and calm.

B 的定稿修改用「吃撑了」A 和本轮「刚刚好」C 作为参考。

A single ginger tabby kitten in a true cat-loaf pose, horizontal body physically lying low on its belly with all four paws hidden and folded underneath it. This is a new pose. The kitten's silhouette is a rounded horizontal loaf shape, as wide as two of its heads, not a vertical seated cat. Three-quarter front view with round head upright at the left-front end of the loaf shape, and the short oblong relaxed rounded torso extends from the head toward the right along the ground. Straight down side silhouette to a broad horizontal resting baseline, no long forelegs visible, no paws projecting, no upright seated torso, no feet holding the chest up, no chin on the ground. A short curving striped tail tucked neatly along its right flank, two softly upright ears, curved closed eyes and a tiny closed-mouth smile. Mood: a comfortable kitten that has just eaten exactly enough, alert at ease. Pose is low to the ground but its head is upright, cheeks clearly up off the ground. Image 1 is a reference only for the exact finely penciled warm ginger fur rendering and kitten identity, image 2 is style and coat continuity only: use the exact same honey-orange striped coat, fine layered colored pencil on watercolor, light cream muzzle, blush ears and pink nose, natural short wet whiskers and fluffy edge details. Body position and composition are given by this prompt. Clean cutout around the exact fur and whiskers. Genuine transparent background and margins around the entire silhouette. Zero background shadow, no halo, no ground wash, no floor or props, text, stickers, doodles, border, graphics.

## 三档最终选稿

- 用户截图选定刚刚好 · 并爪坐姿（`just-right-selected.png`）。根据耳朵角度、双前爪和尾巴位置核对，截图对应上一轮首批生成的坐姿。原始透明 PNG 为 1085 × 1450 px，已逐字节核对归档文件。
- 最终组合为还饿 · 抬爪讨一口（`hungry-a.png`）、刚刚好 · 并爪坐姿（`just-right-selected.png`）、吃撑了 · 摊开趴平（`full-a.png`）。

所选坐姿由内置 ImageGen 使用上一节 A、C 共用提示词和同一组参考，追加以下姿态提示词。

Compact proud sphinx pose with both short aligned front paws naturally tucked against the body and visible as two tiny cream toes, elbows touching the ground, rear legs folded beneath the torso, tail curled beside the rump. Kitten's chest and neck are held conspicuously upright, with its head clearly above the cream toes, ears relaxed and symmetrical, whiskers gently outward, eyes gently closed and small content smile. Angle three-quarter to viewer, vertically substantial oval silhouette with rounded back and minimal horizontal spread. Looks quietly content and balanced. Place the head above upright chest, never resting on the ground; front-to-back footprint is short and tidy.

## 替换应用素材

- 将三张定稿裁去多余透明边缘，保留少量透明留边。应用内使用最长边 600 px 的版本，覆盖日记、详情、补记和分享图。初次实测中灵动岛将两张较大的图显示为灰色占位。实时活动扩展改用自己的资源目录，保留原素材名称，以同一套定稿导出最长边 240 px 的版本。[初测截图](../../DerivedData/Verification/T-033/island-preview.png) · [Apple 实时活动图像尺寸说明](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities)
- 真机隔离版复测确认三只猫都完整显示。左右切换、连点时的保存保护和最终回写通过。iOS 18.6 模拟器应用回归通过 22 项，3 项真机或新系统用例跳过，日记截图核对了并爪坐姿和摊趴图。签名 Release 包核对了应用与扩展内的两种资源尺寸。[真机结果](../../DerivedData/Verification/T-033/iphone-final.xcresult) · [灵动岛截图](../../DerivedData/Verification/T-033/island-final-1.png) · [模拟器回归](../../DerivedData/Verification/T-033/regression.xcresult) · [日记截图](../../DerivedData/Verification/T-033/journal-preview.png) · [应用资源](../../DerivedData/Verification/T-033/app-assets.json) · [扩展资源](../../DerivedData/Verification/T-033/island-assets.json)
- 签名 Release 1.0（构建 17）已在 iPhone 15 Pro Max 上原位更新并启动。更新前后的 11 条餐记录、26 个文件的路径、大小与修改时间一致，真机隔离验证包已清理。[签名构建](../../DerivedData/Verification/T-033/signed17-final.log) · [安装核对](../../DerivedData/Verification/T-033/install-verification.txt)
