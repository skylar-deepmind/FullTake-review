const assetCatalog = "../../../FullTake/Assets.xcassets";
const cats = {
  hungry: { label: "还饿", path: "CatStillHungry.imageset/Cat.png" },
  right: { label: "刚刚好", path: "CatJustRight.imageset/Cat.png" },
  full: { label: "很撑", path: "CatTooFull.imageset/Cat.png" }
};

const portrait = "../T-016-after-meal/assets/meal.jpg";
const days = [
  {
    title: "昨天", date: "12月1日",
    meals: [
      { kind: "午餐", time: "12:48", status: "hungry", image: "assets/dinner.webp", width: 600, height: 900 },
      {
        kind: "晚餐", time: "18:42", status: "full",
        image: "assets/pancakes-plated.webp", width: 648, height: 480,
        original: "assets/pancakes-original.webp"
      }
    ]
  },
  {
    title: "今天", date: "12月2日",
    meals: [
      { kind: "早餐", time: "08:12", status: "right", image: "assets/breakfast.webp", width: 900, height: 506 },
      { kind: "午餐", time: "11:21", status: null, image: portrait, width: 880, height: 1100 }
    ]
  }
];

const devices = [...document.querySelectorAll(".device")];
const template = document.querySelector("#device-template");
const picker = document.querySelector("#photo-picker");
const photoError = document.querySelector(".photo-error");
const notice = document.querySelector("#notice");
const dialog = document.querySelector("#meal-detail");
const toggle = dialog.querySelector(".original-toggle");
let openMeal;
let previousButton;

function element(tag, className, label) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (label) node.textContent = label;
  return node;
}

function cat(status) {
  const image = element("img", `meal-cat ${status}`);
  image.src = `${assetCatalog}/${cats[status].path}`;
  image.alt = "";
  return image;
}

function mealCard(meal, day) {
  const button = element("button", "meal");
  button.type = "button";
  const state = meal.status ? cats[meal.status].label : "饭后补记";
  button.setAttribute("aria-label", `${day.title} ${meal.kind} ${meal.time} ${state}`);

  const orientation = meal.original ? "plated" : meal.width < meal.height ? "portrait" : "landscape";
  const image = element("img", `meal-art ${orientation}`);
  image.src = meal.image;
  image.width = meal.width;
  image.height = meal.height;
  image.alt = "";
  if (orientation === "portrait") {
    button.style.setProperty("--portrait-width", `${212 * meal.width / meal.height}px`);
  }

  const words = element("span", "meal-words");
  const kind = element("span", "meal-kind", meal.kind);
  kind.append(element("time", "meal-time", meal.time));
  words.append(kind, element("span", meal.status ? "fullness-label" : "fullness-label pending", state));
  const trailing = meal.status ? cat(meal.status) : element("span", "meal-arrow");
  trailing.setAttribute("aria-hidden", "true");
  const meta = element("span", "meal-meta");
  meta.append(words, trailing);
  button.append(image, meta);
  button.addEventListener("click", () => showMeal(meal, day, button));
  return button;
}

function daySection(day) {
  const section = element("section", "day");
  const heading = element("h3", "", day.title);
  heading.append(element("small", "", day.date));
  const meals = element("div", "day-meals");
  meals.append(...day.meals.map(meal => mealCard(meal, day)));
  section.append(heading, meals);
  return section;
}

function renderDiaries({ stickToBottom = false } = {}) {
  for (const device of devices) {
    const diary = device.querySelector(".diary");
    const previousOffset = diary.scrollTop;
    diary.replaceChildren(...days.map(daySection));
    diary.scrollTop = stickToBottom ? diary.scrollHeight : previousOffset;
  }
}

function revealLatestMeals() {
  for (const device of devices) {
    const diary = device.querySelector(".diary");
    diary.scrollTop = diary.scrollHeight;
  }
}

function showMeal(meal, day, button) {
  openMeal = meal;
  previousButton = button;
  dialog.querySelector("#detail-title").textContent = meal.kind;
  dialog.querySelector(".detail-date").textContent = `${day.date} · ${meal.time}`;
  dialog.querySelector(".detail-photo").src = meal.image;
  dialog.querySelector(".detail-photo").alt = meal.original ? "装盘餐照" : "完整餐照";
  toggle.hidden = !meal.original;
  toggle.textContent = "看原图";

  const fullness = dialog.querySelector(".detail-fullness");
  if (meal.status) {
    const status = element("p", "detail-status");
    status.append(cat(meal.status), element("span", "", cats[meal.status].label));
    fullness.replaceChildren(status);
  } else {
    const choices = element("div", "choices");
    for (const [status, info] of Object.entries(cats)) {
      const option = element("button", "");
      option.type = "button";
      option.append(cat(status), element("span", "", info.label));
      option.addEventListener("click", () => {
        const diary = button.closest(".diary");
        const mealIndex = [...diary.querySelectorAll(".meal")].indexOf(button);
        meal.status = status;
        renderDiaries();
        previousButton = diary.querySelectorAll(".meal")[mealIndex];
        dialog.close();
        notice.textContent = `已补记${info.label}`;
      });
      choices.append(option);
    }
    fullness.replaceChildren(element("p", "", "饭后补记"), choices);
  }
  dialog.showModal();
}

toggle.addEventListener("click", () => {
  const showingOriginal = toggle.textContent === "看原图";
  const image = dialog.querySelector(".detail-photo");
  image.src = showingOriginal ? openMeal.original : openMeal.image;
  image.alt = showingOriginal ? "完整餐照" : "装盘餐照";
  toggle.textContent = showingOriginal ? "看装盘" : "看原图";
});

dialog.addEventListener("close", () => previousButton?.focus({ preventScroll: true }));

for (const device of devices) {
  device.append(template.content.cloneNode(true));
  device.querySelector(".camera-button").addEventListener("click", () => picker.click());
}

picker.addEventListener("change", async () => {
  const file = picker.files[0];
  if (!file) return;

  photoError.hidden = true;
  const image = new Image();
  const source = URL.createObjectURL(file);
  image.src = source;
  try {
    await image.decode();
  } catch {
    URL.revokeObjectURL(source);
    photoError.hidden = false;
    return;
  } finally {
    picker.value = "";
  }

  days.at(-1).meals.push({
    kind: "午餐", time: "12:17", status: null,
    image: source, width: image.naturalWidth, height: image.naturalHeight
  });
  renderDiaries({ stickToBottom: true });
  notice.textContent = "照片已显示在三个方案的底部";
});

renderDiaries({ stickToBottom: true });
window.addEventListener("load", () => {
  document.fonts.ready.then(() => requestAnimationFrame(revealLatestMeals));
}, { once: true });
