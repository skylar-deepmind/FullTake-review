const states = [
  { id: "hungry", name: "还饿" },
  { id: "right", name: "刚刚好" },
  { id: "full", name: "很撑" },
];
const mealKinds = ["早餐", "午餐", "晚餐"];
const captureTime = "12:18";
const date = "11月28日";
const holdDuration = 460;
const icons = {
  camera: '<rect x="3" y="6" width="18" height="14" rx="3"/><path d="m7 6 2-3h6l2 3"/><circle cx="12" cy="13" r="3"/>',
  next: '<path d="m9 5 7 7-7 7"/>',
  back: '<path d="m15 5-7 7 7 7"/>',
  close: '<path d="m6 6 12 12M18 6 6 18"/>',
  check: '<path d="m4 12 5 5L20 6"/>',
};

const screen = document.querySelector("#screen");
const surface = document.querySelector("#surface");
const island = document.querySelector("#island");
const stage = document.querySelector("#stage");
const instruction = document.querySelector("#instruction");
const notice = document.querySelector("#notice");
const motion = window.matchMedia("(prefers-reduced-motion: reduce)");
let variant = "a";
let view = "diary";
let islandMode = "idle";
let meal = null;
let draft = null;
let draftKind = "";
let sheet = false;
let filter = "all";
let toast = "";
let revision = 0;
let feedbackTimer;
let pressTimer;
let captured = false;

function icon(name) {
  return '<svg class="icon" aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">' + icons[name] + "</svg>";
}

function cat(value) {
  return '<img src="./assets/' + value.id + '.png" alt="">';
}

function action(id, label, className = "", extra = "") {
  return '<button type="button" class="' + className + '" data-action="' + id + '" ' + extra + ">" + label + "</button>";
}

function food(className = "") {
  return '<img class="' + className + '" src="./assets/meal.jpg" alt="炒饭与配菜的餐照">';
}

function newMeal() {
  return { kind: "午餐", fullness: null };
}

function reset(nextView = "diary") {
  revision++;
  clearTimeout(feedbackTimer);
  clearTimeout(pressTimer);
  view = nextView;
  meal = nextView === "diary" ? null : newMeal();
  islandMode = nextView === "home" ? "compact" : "idle";
  draft = null;
  draftKind = meal?.kind ?? "";
  filter = "all";
  sheet = false;
  captured = false;
  toast = "";
  notice.textContent = "";
  if (nextView === "detail") view = variant === "b" ? "detail" : "diary";
  render();
}

function openEditor() {
  if (!meal) return;
  draft = meal.fullness;
  draftKind = meal.kind;
  islandMode = "idle";
  view = variant === "b" || meal.fullness ? "detail" : "diary";
  sheet = view === "diary";
  render();
  surface.querySelector("[data-action='close-editor']")?.focus({ preventScroll: true });
}

function options(app = true) {
  return states.map(value => action(
    "select",
    (app || variant !== "c" ? cat(value) : "") + "<span>" + value.name + "</span>",
    app ? "app-choice" : "island-choice",
    'data-state="' + value.id + '" aria-pressed="' + (draft === value) + '"'
  )).join("");
}

function editorOptions() {
  const layout = variant === "c" ? " vertical" : "";
  return '<h3>饱腹感</h3><div class="app-choices' + layout + '" role="group" aria-label="饱腹感">' +
    options() + '</div><h3>餐别</h3><div class="kind-row" role="group" aria-label="餐别">' +
    mealKinds.map(kind => action("kind", kind, "", 'data-kind="' + kind + '" aria-pressed="' + (draftKind === kind) + '"')).join("") + "</div>";
}

function editorSave() {
  const disabled = !draft || (draft === meal.fullness && draftKind === meal.kind);
  return action("save-app", meal.fullness ? "保存修改" : "保存补记", "primary", disabled ? "disabled" : "");
}

function mealCard() {
  const status = meal.fullness;
  const label = status ? "查看" + meal.kind + "，" + status.name : "补记" + meal.kind;
  return action("open-editor", food() +
    '<div class="meal-summary"><div><strong>' + meal.kind + "</strong><small>" + captureTime +
    '</small></div><span class="meal-action">' + (status ? cat(status) + status.name : "待补记") + icon("next") + "</span></div>",
    "meal-card " + variant, 'aria-label="' + label + '"');
}

function renderDiary() {
  const journal = meal ? '<div class="diary-main"><div class="dayline"><h3>今天</h3>' +
      (variant === "c" ? "" : '<span class="count">' + (meal.fullness ? "1 餐" : "1 餐待补记") + "</span>") + "</div>" +
      (variant === "c" ? '<div class="filter-bar" role="group" aria-label="筛选记录">' +
        action("filter-all", "全部", "", 'aria-pressed="' + (filter === "all") + '"') +
        action("filter-pending", meal.fullness ? "待补记" : "待补记 1", "", 'aria-pressed="' + (filter === "pending") + '"') +
        "</div>" : "") +
      (filter === "pending" && meal.fullness ? '<p class="empty-filter">没有待补记的餐</p>' : mealCard()) + "</div>"
    : '<img class="empty-plate" src="./assets/plate.webp" alt="">';
  const footer = meal
    ? meal.fullness ? "" : '<div class="phone-footer">' + action("home", "回到手机桌面", "secondary") + "</div>"
    : '<div class="phone-footer">' + action("camera", icon("camera") + "记一餐", "primary black") + "</div>";
  const editor = sheet
    ? '<div class="overlay"><button type="button" class="veil" data-action="close-editor" tabindex="-1" aria-label="关闭补记"></button>' +
      '<div class="sheet editor" role="dialog" aria-modal="true" aria-label="饭后补记"><div class="editor-head"><h2>饭后补记</h2>' +
      action("close-editor", icon("close"), "round", 'aria-label="关闭"') +
      '</div><div class="meal-meta">' + food() + "<div><strong>" + meal.kind + "</strong><small>" + date + " · " + captureTime +
      "</small></div></div>" + editorOptions() + editorSave() + "</div></div>" : "";
  return '<section class="diary" aria-label="日记"' + (sheet ? " inert" : "") +
    '><header class="diary-header">' + (meal ? "<h2>日记</h2>" : '<img src="./assets/sleeping.png" alt="FullTake">') +
    "</header>" + journal + footer + (toast ? '<div class="toast">' + icon("check") + toast + "</div>" : "") + "</section>" + editor;
}

function renderDetail() {
  const editing = !meal.fullness || draft !== null;
  const body = editing ? editorOptions() : '<div class="saved-visual">' + cat(meal.fullness) + "<strong>" + meal.fullness.name + "</strong></div>";
  const footer = editing ? editorSave() : action("edit", "修改饱腹感", "secondary");
  return '<section class="detail editor" aria-label="单餐详情"><nav class="detail-nav">' +
    action("close-editor", icon("back") + "日记", "", 'aria-label="返回日记"') +
    '<strong>' + (editing ? "饭后补记" : "单餐详情") + '</strong></nav><div class="detail-body">' +
    food("detail-photo") + '<div class="detail-meta"><strong>' + meal.kind + "</strong><span>" + date + " · " +
    captureTime + '</span></div>' + body + '</div><div class="phone-footer">' + footer + "</div></section>";
}

function renderHome() {
  return '<div class="wallpaper" aria-hidden="true"></div>' +
    action("launch", '<img src="./assets/icon.png" alt=""><span>FullTake</span>', "launcher");
}

function renderCamera() {
  return '<section class="camera' + (captured ? " flash" : "") + '" aria-label="拍照">' + food("camera-preview") +
    '<div class="camera-top">' + action("camera-cancel", icon("close"), "round", 'aria-label="关闭相机"') +
    '<span>模拟相机</span></div><p class="camera-note">拍下餐照</p>' +
    action("capture", "", "shutter", 'aria-label="拍照保存"' + (captured ? " disabled" : "")) + "</section>";
}

function renderIsland() {
  const aperture = '<span class="island-aperture" aria-hidden="true"></span>';
  island.dataset.mode = islandMode;
  if (islandMode === "compact") {
    island.innerHTML = aperture + action("compact", '<img src="./assets/icon.png" alt=""><span>待补记</span>', "compact",
      'aria-label="饭后待补记，长按展开，轻点打开应用" aria-keyshortcuts="Enter Space"');
  } else if (islandMode === "expanded") {
    const review = variant === "c" && draft;
    const heading = '<div class="island-caption"><strong>饭后补记</strong><small>' + meal.kind + " · " + captureTime + "</small></div>";
    const confirm = action("confirm-island", "确认", "island-confirm", draft ? "" : "disabled");
    const panel = review
      ? '<div class="island-review">' + cat(draft) + "<strong>" + draft.name + "</strong></div>"
      : '<div class="island-choices" role="group" aria-label="选择饱腹感">' + options(false) + "</div>";
    island.innerHTML = aperture + '<div class="island-inner ' + variant + '" role="group" aria-label="灵动岛饭后补记">' +
      '<div class="island-head">' + (review ? action("island-back", icon("back") + "重选", "island-back") : heading) +
      (variant === "c" && !review ? "" : confirm) + "</div>" + panel + "</div>";
  } else if (islandMode === "success") {
    island.innerHTML = aperture + '<div class="island-inner"><div class="island-head"><div class="island-caption"><strong>' +
      meal.kind + "</strong><small>" + captureTime + '</small></div></div><div class="island-success">' + cat(meal.fullness) +
      "<div><strong>" + icon("check") + "已补记</strong><p>" + meal.fullness.name + "</p></div></div></div>";
  } else if (islandMode === "finishing") {
    island.innerHTML = aperture + '<span class="finish-dot">' + icon("check") + "</span>";
  } else {
    island.innerHTML = aperture;
  }
}

function renderHint() {
  if (view === "home") {
    instruction.textContent = {
      compact: "长按灵动岛展开。轻点可打开应用补记。",
      expanded: "点一个饱腹状态，再点「确认」。",
      success: "已保存。灵动岛正在收起。",
      finishing: "已保存。灵动岛正在收起。",
      idle: "点 FullTake 核对同一餐的补记。",
    }[islandMode];
  } else if (sheet || view === "detail") {
    instruction.textContent = "在应用内补记时，也可以修改餐别。";
  } else if (view === "camera") {
    instruction.textContent = "按快门将示例餐照保存为待补记。";
  } else if (meal) {
    instruction.textContent = meal.fullness ? "补记已保存，点餐卡查看。" : "点底部横条回到手机桌面，或点餐卡手动补记。";
  } else {
    instruction.textContent = "点「记一餐」，从饭前拍照开始。";
  }
}

function render() {
  screen.dataset.view = view;
  screen.dataset.variant = variant;
  document.querySelector("#time").textContent = view === "home" ? "12:46" : captureTime;
  const views = { diary: renderDiary, home: renderHome, camera: renderCamera, detail: renderDetail };
  surface.innerHTML = views[view]();
  renderIsland();
  renderHint();
}

function expandIsland() {
  if (islandMode !== "compact") return;
  draft = null;
  islandMode = "expanded";
  renderIsland();
  renderHint();
  island.querySelector("[data-state]")?.focus({ preventScroll: true });
}

function closeIsland() {
  if (islandMode !== "expanded") return;
  draft = null;
  islandMode = "compact";
  renderIsland();
  renderHint();
}

function save(fromIsland) {
  if (!draft || !meal) return;
  meal.fullness = draft;
  if (!fromIsland) meal.kind = draftKind;
  draft = null;
  filter = "all";
  sheet = false;
  notice.textContent = "已补记，" + meal.fullness.name;
  const token = revision;
  if (fromIsland) {
    islandMode = "success";
    renderIsland();
    renderHint();
    setTimeout(() => {
      if (token !== revision || islandMode !== "success") return;
      islandMode = "finishing";
      renderIsland();
      setTimeout(() => {
        if (token !== revision || islandMode !== "finishing") return;
        islandMode = "idle";
        renderIsland();
        renderHint();
      }, motion.matches ? 0 : 390);
    }, motion.matches ? 420 : 850);
  } else {
    islandMode = "idle";
    clearTimeout(feedbackTimer);
    toast = "已补记";
    render();
    feedbackTimer = setTimeout(() => {
      toast = "";
      surface.querySelector(".toast")?.remove();
    }, 1600);
  }
}

document.addEventListener("click", event => {
  const variantButton = event.target.closest("[data-variant][aria-pressed]");
  if (variantButton) {
    variant = variantButton.dataset.variant;
    document.querySelectorAll("[data-variant][aria-pressed]").forEach(button => {
      button.setAttribute("aria-pressed", String(button === variantButton));
    });
    if (view === "home") {
      draft = null;
      render();
    } else if (meal) {
      if (view === "detail" || sheet) openEditor();
      else render();
    } else render();
    return;
  }
  const button = event.target.closest("[data-action]");
  if (!button || button.disabled) return;
  const command = button.dataset.action;
  if (command === "reset") return reset();
  if (command === "demo-island") return reset("home");
  if (command === "demo-app") {
    reset("detail");
    if (variant === "c") filter = "pending";
    return render();
  }
  if (command === "camera") {
    revision++;
    captured = false;
    view = "camera";
    return render();
  }
  if (command === "camera-cancel") {
    view = "diary";
    return render();
  }
  if (command === "capture") {
    captured = true;
    render();
    const token = revision;
    setTimeout(() => {
      if (token !== revision || view !== "camera") return;
      meal = newMeal();
      view = "diary";
      captured = false;
      toast = "餐照已保存";
      notice.textContent = "餐照已保存，饭后可补记";
      render();
      feedbackTimer = setTimeout(() => {
        toast = "";
        surface.querySelector(".toast")?.remove();
      }, 1600);
    }, motion.matches ? 0 : 170);
    return;
  }
  if (command === "home" && view !== "home") {
    captured = false;
    view = "home";
    sheet = false;
    draft = null;
    islandMode = meal && !meal.fullness ? "compact" : "idle";
    return render();
  }
  if (command === "launch") {
    view = "diary";
    draft = null;
    islandMode = "idle";
    return render();
  }
  if (command === "compact") {
    if (event.detail === 0) return expandIsland();
    if (islandMode === "compact") return openEditor();
  }
  if (command === "open-editor") {
    if (meal.fullness) {
      view = "detail";
      draft = null;
      return render();
    }
    return openEditor();
  }
  if (command === "edit") return openEditor();
  if (command === "close-editor") {
    sheet = false;
    draft = null;
    view = "diary";
    render();
    return surface.querySelector("[data-action='open-editor']")?.focus({ preventScroll: true });
  }
  if (command === "select") {
    draft = states.find(value => value.id === button.dataset.state);
    if (view === "home" && variant === "c") {
      renderIsland();
      return island.querySelector("[data-action='confirm-island']")?.focus({ preventScroll: true });
    }
    button.parentElement.querySelectorAll("[data-state]").forEach(choice => {
      choice.setAttribute("aria-pressed", String(choice === button));
    });
    const saveButton = (view === "home" ? island : surface).querySelector(view === "home" ? "[data-action='confirm-island']" : "[data-action='save-app']");
    saveButton.disabled = view !== "home" && draft === meal.fullness && draftKind === meal.kind;
    return;
  }
  if (command === "kind") {
    draftKind = button.dataset.kind;
    button.parentElement.querySelectorAll("[data-kind]").forEach(choice => {
      choice.setAttribute("aria-pressed", String(choice === button));
    });
    surface.querySelector("[data-action='save-app']").disabled = !draft || (draft === meal.fullness && draftKind === meal.kind);
    return;
  }
  if (command === "island-back") {
    draft = null;
    renderIsland();
    return island.querySelector("[data-state]")?.focus({ preventScroll: true });
  }
  if (command === "confirm-island") return save(true);
  if (command === "save-app") return save(false);
  if (command === "filter-all" || command === "filter-pending") {
    filter = command === "filter-all" ? "all" : "pending";
    render();
  }
});

island.addEventListener("pointerdown", event => {
  const button = event.target.closest(".compact");
  if (!button || !event.isPrimary || event.button !== 0) return;
  button.setPointerCapture(event.pointerId);
  button.classList.add("pressing");
  pressTimer = setTimeout(expandIsland, holdDuration);
});
for (const type of ["pointerup", "pointercancel", "lostpointercapture"]) {
  island.addEventListener(type, event => {
    if (!event.isPrimary) return;
    clearTimeout(pressTimer);
    event.target.closest(".compact")?.classList.remove("pressing");
  });
}
island.addEventListener("contextmenu", event => event.preventDefault());
surface.addEventListener("pointerdown", event => {
  if (view === "home" && !event.target.closest(".launcher")) closeIsland();
});
document.addEventListener("keydown", event => {
  if (event.key !== "Escape") return;
  if (islandMode === "expanded") {
    closeIsland();
    island.querySelector(".compact")?.focus();
  } else if (sheet || view === "detail") {
    surface.querySelector("[data-action='close-editor']")?.click();
  } else if (view === "camera") {
    surface.querySelector("[data-action='camera-cancel']")?.click();
  }
});

const gesture = document.querySelector(".home-gesture");
let touchStart;
gesture.addEventListener("pointerdown", event => {
  if (!event.isPrimary || event.button !== 0) return;
  touchStart = event.clientY;
  gesture.setPointerCapture(event.pointerId);
});
gesture.addEventListener("pointerup", event => {
  if (!event.isPrimary) return;
  if (touchStart - event.clientY > 12 && view !== "home") gesture.click();
  touchStart = undefined;
});
gesture.addEventListener("pointercancel", () => { touchStart = undefined; });

new ResizeObserver(() => {
  const scale = Math.max(.18, Math.min(stage.clientWidth / 446, stage.clientHeight / 948, 1));
  stage.style.setProperty("--scale", String(scale));
  document.querySelector("#zoom").value = Math.round(scale * 100) + "%";
}).observe(stage);

render();
