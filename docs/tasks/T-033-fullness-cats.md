# T-033 重绘两档饱腹感猫咪

- 以实装的三只橘猫为共同参考，沿用细彩铅毛流、浅奶油色口鼻和暖橘条纹。旧版「撑趴了」取自 `ef9b703`，作为身体重心和神态的参考。
- 上排从左到右为「还饿」A 抬爪讨一口、B 探头闻香、C 站起来够。下排为「吃撑了」A 摊开趴平、B 侧倒露肚、C 扶地坐瘫。六张为独立透明 PNG，供选稿。
- 逐张检查全身轮廓、前后肢、神态和间距，在暖白及深色底上检查边缘，并缩至约 62 px 核对姿态。B 的背景光晕经一次透明背景修订。修订稿与其余五张均按生成输出原样保存。

## 生成提示词

使用内置 ImageGen，开启透明背景。参考图 1–3 依次为实装「还饿」「刚刚好」「很撑」；只有「吃撑了」三稿另输入旧版姿态参考。

### 共用提示词

Create one transparent full-body character illustration for FullTake, a meal diary app. Use input images 1, 2, and 3 as strict references for the exact same ginger tabby kitten and the CURRENT rendering style. Match the present short delicate colored-pencil fur strokes and subtle warm watercolor underpainting, delicate individual hair at silhouette, pale butter-cream cheeks, muzzle, bib and toes, honey-orange with darker ginger tabby M forehead mark, pink nose/inner ears, fine whiskers, rounded kitten proportions, amber eyes where open. Match the existing palette, visual softness, and illustrated anatomy as closely as possible. Simple isolated silhouette designed to read at 40–60 pt; one kitten only. Entire silhouette including ears, paws and tail within frame with about 8 percent padding. Transparent background; no cast ground shadow, scenery, kitchen, dishes, food, marks, floating symbols, text, white backing or sticker outline. Distinct physical posture carries the emotion. Soft, storybook warmth and feathery colored pencil, no glossy 3D, thick vector outlines, brown sepia wash, airbrushed photorealism or enlarged cartoon/anime eyes.

### 各稿追加提示词

- [hungry-a](../design/T-033-fullness-cats/hungry-a.png)
  Portrait-leaning centered composition, front three-quarter view. Hungry, gently asking for another bite. Sitting forward with its weight on one front paw and lifting the other small curved paw toward the viewer as if asking, ears angled forward, wide softly expectant amber eyes looking up toward a person, small slightly open mouth, a tiny rose tongue barely visible as the kitten moistens a lip. Tail on the ground curves to one side. Read as a polite, insistent request, with open eyes and paw different from reference 2's calm satisfied sit.
- [hungry-b](../design/T-033-fullness-cats/hungry-b.png)
  Horizontal full-body three-quarter side composition. Hungry kitten scenting the next bite. On its paws, hips up and back, reaching forward with lowered shoulders and a long extended neck as it sniffs low in front of itself. Eyes alert and fixed ahead, nose and whiskers reaching forward, one forepaw stepping out, tail lifted upright in a soft hook. Weight clearly on the feet and body tense with anticipation. The kitten seems to lean right out toward the smell. No visible target or dish.
- [hungry-c](../design/T-033-fullness-cats/hungry-c.png)
  Portrait-leaning frontal composition. Hungry kitten reaching up to see if there is more. It has risen briefly just on its hind paws, with two small forepaws lifted together at different heights close to its chest like a real kitten trying to reach up and peek at food above it. Full body including stable hind-paw footing and tail angled down for balance. Alert ears, chin tipped up, bright amber eyes fixed upward, little tongue touching the upper lip. Compact eager vertical silhouette and natural kitten anatomy.
- [full-a](../design/T-033-fullness-cats/full-a.png)
  Input image 4 is an OLDER cat to reference only for the feeling of gravity and fed-up eyes, keep all drawing and character from inputs 1–3. Wide, squat silhouette. Drowsily overstuffed kitten in a low three-quarter frontal belly-down sprawl, its big soft visible belly spreading out sideways, chin sunk completely to floor level slightly turned toward viewer, one front paw relaxed far forward and the other lying diagonally beside the cheek, rear paws relaxed at the sides and tail limp. Uneven half-open amber eyes, tiny relaxed downturned mouth, a funny 'one bite too many' look, comfortable and heavy. Avoid duplicating input 4's pose precisely.
- [full-b](../design/T-033-fullness-cats/full-b.png)
  Input image 4 is an OLDER posture/mood reference for the weight of the body, keep the exact drawing and character from inputs 1–3. A wide side-flopped overstuffed kitten, hip and shoulder fully on the ground, soft round cream belly visible raised sideways, hind legs resting forward and loosely apart, both small forepaws loosely resting against belly, one floppy paw opening out. Head low and turned toward viewer, one eye half open, the other gently squinting, cheeks slack and breathing out a small sigh with lightly parted lips. Tail lies flat at the back. Heavy and amused, natural cat anatomy, no pain or illness.
- [full-c](../design/T-033-fullness-cats/full-c.png)
  Input image 4 is an OLDER mood reference only, keep drawing and character from inputs 1–3. A three-quarter frontal semi-reclining slumped kitten after one bite too many. Low weight-heavy haunches gently rolled sideways, hind paws relaxed and pointing forward on the ground, broad rounded creamy abdomen visible, shoulder a little low, one naturally bent front paw lying lightly over the belly and the other foreleg out to the side as a prop. Eyes softly squinted and eyebrows relaxed, small closed wry mouth. Tail lies limp curving behind the rump. A clearly seated slouch with a wide low silhouette, real relaxed kitten anatomy.

### 还饿 B 的透明背景修订

Precise background extraction for a PNG app character asset. Image 1 is the edit target: keep its kitten, its exact stretching-and-sniffing body, amber eye, striped orange fur, all its pencils strokes, paws, tail, whiskers, pose, coloring and face as faithfully as possible. Image 2 is a reference only for how clean the cutout's transparent surround and its fine furry edge should be. Remove the entire diffuse gray or warm hazy halo, shadow, vignette and stray partly transparent background pixels around the kitten in image 1, including around the lifted tail, behind the shoulders, below all paws, around the right cheek, in the gaps between legs and under the body. The fur boundary should end naturally and sharply, with fine crisp hair strokes. Set every pixel outside the actual silhouette and fine whiskers to zero alpha. No gradient into the background and no new shadow or stickers. Keep the entire full-body artwork with generous transparent margin at top, bottom and both sides. Output an isolated transparent PNG.
