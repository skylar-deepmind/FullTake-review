const screen = document.querySelector("#screen");
const surface = document.querySelector("#surface");
const island = document.querySelector("#island");
const stage = document.querySelector("#stage");
const controls = document.querySelector(".controls");
const notice = document.querySelector("#notice");
const motion = matchMedia("(prefers-reduced-motion: reduce)");

const cats = [
  { id: "hungry", name: "还饿", large: 58, small: 46 },
  { id: "right", name: "刚刚好", large: 57, small: 45 },
  { id: "full", name: "很撑", large: 33, small: 26 },
];
const presets = [
  { name: "当前", values: { x: 18, y: -6, scale: 112, pitch: 78 } },
  { name: "靠左紧凑", values: { x: -16, y: 4, scale: 94, pitch: 53 } },
  { name: "放大拉开", values: { x: 14, y: 3, scale: 120, pitch: 74 } },
];
const sliders = [
  { id: "x", name: "左右位置", min: -22, max: 30, suffix: " pt" },
  { id: "y", name: "上下位置", min: -14, max: 13, suffix: " pt" },
  { id: "scale", name: "猫咪大小", min: 70, max: 130, suffix: "%" },
  { id: "pitch", name: "猫咪间距", min: 48, max: 78, suffix: " pt" },
];
const time = "12:42";
const checkmark = '<svg aria-hidden="true" viewBox="0 0 18 18" fill="none"><path d="m4.7 9.3 2.8 2.8 5.6-6" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></svg>';
const back = '<svg aria-hidden="true" viewBox="0 0 24 24" fill="none"><path d="m15 5-7 7 7 7" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>';

let settings = { ...presets[0].values };
let view = "home";
let mode = "expanded";
let meal = { fullness: null };
let position = 0;
let timer;
let hold;
let drag;
let ignoreClickUntil = 0;

const catAt = ordinal => cats[((ordinal % cats.length) + cats.length) % cats.length];
const photo = className => '<img class="' + className + '" src="./assets/meal.jpg" alt="餐照">';
const button = (command, content, className = "", attributes = "") =>
  '<button type="button" class="' + className + '" data-tuning-action="' + command + '" ' + attributes + '>' + content + '</button>';

document.querySelector(".workbench").classList.add("tuning-workbench");
controls.classList.add("tuning-controls");
controls.setAttribute("aria-label", "灵动岛调试");
controls.innerHTML = `
  <header><div class="wordmark">FullTake<span></span></div><h1>灵动岛 · 猫咪</h1></header>
  <div class="tuning-presets" role="group" aria-label="布局预设">
    ${presets.map((preset, index) => '<button type="button" data-preset="' + index + '" aria-pressed="false">' + preset.name + '</button>').join("")}
  </div>
  <div class="tuning-sliders">
    ${sliders.map(({ id, name, min, max }) => `
      <div class="tuning-slider">
        <label for="cat-${id}">${name}</label><output for="cat-${id}" id="value-${id}"></output>
        <input id="cat-${id}" type="range" min="${min}" max="${max}" step="1" data-setting="${id}">
      </div>`).join("")}
  </div>
  <div class="tuning-entry">
    ${button("preview", "展开灵动岛")}
    ${button("restart", "从拍照开始")}
  </div>
  <p class="instruction" id="tuning-hint"></p>
  <footer class="dimensions">iPhone 15 Pro Max <span>430 × 932 pt · <output id="zoom"></output></span></footer>`;

function syncSettings() {
  island.querySelector(".tuning-carousel")?.classList.remove("sliding");
  for (const { id, suffix } of sliders) {
    const value = settings[id];
    const text = ((id === "x" || id === "y") && value > 0 ? "+" : "") + value + suffix;
    const input = controls.querySelector("#cat-" + id);
    input.value = value;
    input.setAttribute("aria-valuetext", text);
    controls.querySelector("#value-" + id).value = text;
  }
  for (const [index, preset] of presets.entries()) {
    const selected = sliders.every(({ id }) => settings[id] === preset.values[id]);
    controls.querySelector('[data-preset="' + index + '"]').setAttribute("aria-pressed", String(selected));
  }
  island.style.setProperty("--cat-x", settings.x + "px");
  island.style.setProperty("--cat-y", settings.y + "px");
  island.style.setProperty("--cat-scale", String(settings.scale / 100));
  island.style.setProperty("--cat-pitch", settings.pitch + "px");
}

function carousel() {
  return '<div class="tuning-carousel" role="group" aria-label="选择饱腹感">' +
    '<div class="tuning-art" aria-hidden="true"></div>' +
    [-1, 0, 1].map(slot => button(slot === 0 ? "save" : "shift", "", "tuning-cat-target",
      'data-slot="' + slot + '" style="--slot:' + slot + '"')).join("") + '</div>';
}

function updateCarousel(track, animate = false) {
  if (!track) return;
  track.classList.toggle("sliding", animate);
  const art = track.querySelector(".tuning-art");
  const first = position - 2;
  const last = position + 2;
  const images = new Map([...art.children].map(image => [Number(image.dataset.ordinal), image]));
  for (const [ordinal, image] of images) {
    if (ordinal < first || ordinal > last) image.remove();
  }
  for (let ordinal = first; ordinal <= last; ordinal++) {
    const cat = catAt(ordinal);
    const slot = ordinal - position;
    let image = images.get(ordinal);
    if (!image) {
      image = new Image();
      image.src = "./assets/" + cat.id + ".png";
      image.alt = "";
      image.dataset.ordinal = ordinal;
      art.append(image);
    }
    image.style.setProperty("--slot", slot);
    image.style.setProperty("--art-height", (slot === 0 ? cat.large : cat.small) + "px");
    image.style.setProperty("--visibility", Math.abs(slot) === 2 ? 0 : slot === 0 ? 1 : .6);
  }
  track.querySelectorAll("[data-slot]").forEach(target => {
    const slot = Number(target.dataset.slot);
    target.setAttribute("aria-label", (slot === 0 ? "保存：" : "切换到") + catAt(position + slot).name);
  });
  if (view === "follow-up") {
    surface.querySelector(".tuning-current").textContent = catAt(position).name;
    surface.querySelectorAll(".tuning-dots span").forEach((dot, index) => {
      dot.classList.toggle("selected", cats[index] === catAt(position));
    });
  }
}

function renderIsland() {
  const closingReceipt = mode === "finishing" && island.dataset.mode === "success";
  island.dataset.mode = mode;
  if (closingReceipt) return;
  const aperture = '<span class="island-aperture" aria-hidden="true"></span>';
  if (mode === "compact") {
    island.innerHTML = aperture + button("compact", '<img src="./assets/icon.png" alt=""><span>待补记</span>', "compact",
      'aria-label="饭后待补记，长按展开，轻点打开应用"');
  } else if (mode === "expanded" || mode === "success" || mode === "finishing") {
    const contents = mode === "expanded" ? carousel() :
      '<div class="tuning-receipt"><img alt="" src="./assets/' + meal.fullness.id +
      '.png"><span aria-hidden="true">' + checkmark + '</span></div>';
    island.innerHTML = aperture + '<section class="tuning-island" aria-label="灵动岛饭后补记">' +
      '<header><strong>饭后补记</strong><time>' + time + '</time></header>' + photo("tuning-island-photo") + contents + '</section>';
    updateCarousel(island.querySelector(".tuning-carousel"));
  } else {
    island.innerHTML = aperture;
  }
}

function renderApp() {
  if (view === "home") {
    surface.innerHTML = '<div class="wallpaper" aria-hidden="true"></div>' +
      button("launch", '<img src="./assets/icon.png" alt=""><span>FullTake</span>', "launcher");
  } else if (view === "camera") {
    surface.innerHTML = '<section class="camera" aria-label="拍照">' + photo("camera-preview") +
      '<div class="camera-top">' + button("launch", "×", "round", 'aria-label="关闭相机"') + "</div>" +
      button("capture", "", "shutter", 'aria-label="拍照保存"') + "</section>";
  } else if (view === "follow-up" || view === "detail") {
    const pending = view === "follow-up";
    surface.innerHTML = '<section class="tuning-app"><nav>' +
      button("launch", back, "", 'aria-label="返回日记"') + "<h2>" + (pending ? "饭后补记" : meal.fullness.name) +
      '</h2></nav>' + photo("tuning-detail-photo") + '<div class="tuning-meta"><strong>午餐</strong><time>' + time +
      '</time></div>' + (pending ? carousel() + '<strong class="tuning-current"></strong>' +
      '<div class="tuning-dots" aria-hidden="true"><span></span><span></span><span></span></div>' : "") + "</section>";
    updateCarousel(surface.querySelector(".tuning-carousel"));
  } else {
    const summary = meal?.fullness
      ? '<span>' + meal.fullness.name + '</span><img src="./assets/' + meal.fullness.id + '.png" alt="">'
      : '<span class="tuning-pending">饭后补记</span>';
    surface.innerHTML = '<section class="tuning-diary" aria-label="日记"><img class="tuning-diary-cat" alt="" src="./assets/sleeping.png">' +
      (meal ? '<div class="tuning-day"><h2>今天</h2>' + button("open-meal",
        photo("tuning-diary-photo") + '<div><time>' + time + '</time><div class="tuning-meal-summary">' + summary + '</div></div>',
        "tuning-row") + '</div>' : '<img class="empty-plate" alt="" src="./assets/plate.webp">') +
      '<div class="phone-footer">' + button("camera", "记一餐", "primary black") + '</div></section>';
  }
}

function render() {
  screen.dataset.view = view;
  document.querySelector("#time").textContent = time;
  renderApp();
  renderIsland();
  controls.querySelector("#tuning-hint").textContent = {
    expanded: "点两侧猫切换，点中间猫保存。",
    compact: "长按灵动岛展开，轻点打开补记。",
    success: "已保存，灵动岛正在收起。",
    finishing: "已保存，灵动岛正在收起。",
  }[mode] ?? (view === "home" ? "点 FullTake 查看记录。" : view === "follow-up"
    ? "左右滑动选猫，点中间猫保存。"
    : meal && !meal.fullness ? "点餐照补记，或用底部横条退出应用。" : "");
}

function openApp() {
  clearTimeout(timer);
  mode = "idle";
  view = "diary";
  render();
}

function openMeal() {
  if (!meal) return;
  position = 0;
  mode = "idle";
  view = meal.fullness ? "detail" : "follow-up";
  render();
}

function expand() {
  clearTimeout(timer);
  if (!meal || meal.fullness) meal = { fullness: null };
  if (mode !== "expanded") position = 0;
  mode = "expanded";
  view = "home";
  render();
}

function save() {
  if (!meal || meal.fullness) return;
  meal.fullness = catAt(position);
  notice.textContent = "已补记，" + meal.fullness.name;
  if (view !== "home") {
    openApp();
    return;
  }
  mode = "success";
  render();
  timer = setTimeout(() => {
    mode = "finishing";
    render();
    timer = setTimeout(() => { mode = "idle"; render(); }, motion.matches ? 0 : 420);
  }, 850);
}

function shift(direction) {
  position += direction;
  updateCarousel((view === "home" ? island : surface).querySelector(".tuning-carousel"), true);
}

controls.addEventListener("input", event => {
  const input = event.target;
  if (!input.dataset.setting) return;
  settings[input.dataset.setting] = input.valueAsNumber;
  syncSettings();
});

document.addEventListener("click", event => {
  const preset = event.target.closest("[data-preset]");
  if (preset) {
    settings = { ...presets[Number(preset.dataset.preset)].values };
    syncSettings();
    return;
  }
  const target = event.target.closest("[data-tuning-action], .home-gesture");
  if (!target || (event.detail > 0 && performance.now() < ignoreClickUntil)) return;
  switch (target.dataset.tuningAction ?? "home") {
    case "preview": expand(); break;
    case "restart": meal = null; openApp(); break;
    case "launch": openApp(); break;
    case "open-meal": openMeal(); break;
    case "compact": event.detail ? openMeal() : expand(); break;
    case "camera": view = "camera"; render(); break;
    case "capture": meal = { fullness: null }; openApp(); break;
    case "shift": shift(Number(target.dataset.slot)); break;
    case "save": save(); break;
    case "home":
      if (view === "home") break;
      view = "home";
      mode = meal && !meal.fullness ? "compact" : "idle";
      render();
      break;
  }
});

island.addEventListener("pointerdown", event => {
  if (!event.isPrimary || event.button !== 0 || !event.target.closest(".compact")) return;
  hold = setTimeout(() => {
    expand();
    ignoreClickUntil = performance.now() + 320;
  }, 460);
});
for (const type of ["pointerup", "pointercancel"]) {
  document.addEventListener(type, () => clearTimeout(hold));
}
island.addEventListener("contextmenu", event => event.preventDefault());
surface.addEventListener("pointerdown", event => {
  if (view === "home" && mode === "expanded" && !event.target.closest(".launcher")) {
    mode = "compact";
    render();
    return;
  }
  if (view === "follow-up" && event.target.closest(".tuning-carousel")) drag = event.clientX;
});
document.addEventListener("pointerup", event => {
  if (drag === undefined) return;
  const distance = event.clientX - drag;
  drag = undefined;
  if (Math.abs(distance) < 24 || view !== "follow-up") return;
  ignoreClickUntil = performance.now() + 250;
  shift(distance < 0 ? 1 : -1);
});
document.addEventListener("pointercancel", () => { drag = undefined; });
document.addEventListener("keydown", event => {
  if (event.key !== "Escape") return;
  if (mode === "expanded") { mode = "compact"; render(); }
  else if (view === "follow-up" || view === "detail" || view === "camera") openApp();
});

new ResizeObserver(() => {
  const scale = Math.max(.18, Math.min(stage.clientWidth / 446, stage.clientHeight / 948, 1));
  stage.style.setProperty("--scale", String(scale));
  controls.querySelector("#zoom").value = Math.round(scale * 100) + "%";
}).observe(stage);

syncSettings();
render();
