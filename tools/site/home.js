(() => {
  const legacyDemo = document.querySelector("main").dataset.legacyDemo;
  if (legacyDemo && /^#demo-(en|zh-hans|zh-hant)$/.test(window.location.hash)) {
    window.location.replace(legacyDemo);
    return;
  }

  const root = document.documentElement;
  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
  const demos = new Map();
  let playing = null;
  let pendingFrame = null;
  const clamp = value => Math.min(1, Math.max(0, value));

  function showDemo(demo, active) {
    demo.image.src = active ? demo.art.dataset.demoSrc : demo.poster;
    demo.button.textContent = active ? demo.button.dataset.pauseLabel : demo.button.dataset.playLabel;
  }

  function update() {
    pendingFrame = null;
    const language = root.lang.toLowerCase();
    const features = document.getElementById("features-" + language);
    const height = window.innerHeight;
    let next = null;
    let bestScore = 0;
    for (const art of features.querySelectorAll("[data-scroll-feature]")) {
      const { top, bottom, height: artHeight } = art.getBoundingClientRect();
      const progress = clamp((height * 0.98 - top) / Math.min(height * 0.63, 540));
      art.style.setProperty("--arrival", progress.toFixed(3));
      art.style.setProperty("--detail", clamp((progress - 0.30) / 0.70).toFixed(3));

      const demo = demos.get(art);
      const visible = Math.max(0, Math.min(bottom, height) - Math.max(top, 0));
      const fraction = visible / Math.min(artHeight, height);
      const score = demo.requested && visible > 0 ? 2 + fraction : fraction;
      if (!document.hidden && !demo.paused && (demo.requested || !reducedMotion.matches) &&
          (demo.requested || fraction >= 0.55) && score > bestScore) {
        next = demo;
        bestScore = score;
      }
    }
    root.toggleAttribute("data-feature-motion", !reducedMotion.matches);
    if (playing !== next) {
      if (playing) showDemo(playing, false);
      if (next) showDemo(next, true);
      playing = next;
    }
  }

  function schedule() {
    if (pendingFrame === null) pendingFrame = requestAnimationFrame(update);
  }

  for (const art of document.querySelectorAll("[data-scroll-feature]")) {
    const image = art.querySelector(".feature-phone");
    const button = art.closest(".feature").querySelector(".feature-toggle");
    const demo = { art, image, button, poster: image.getAttribute("src"), paused: false, requested: false };
    demos.set(art, demo);
    button.hidden = false;
    button.addEventListener("click", () => {
      const wasPlaying = playing === demo;
      for (const other of demos.values()) other.requested = false;
      demo.paused = wasPlaying;
      demo.requested = !wasPlaying;
      if (!wasPlaying) {
        const { top, bottom } = art.getBoundingClientRect();
        if (top >= window.innerHeight || bottom <= 0) art.scrollIntoView({ block: "nearest" });
      }
      schedule();
    });
  }

  window.addEventListener("scroll", schedule, { passive: true });
  window.addEventListener("resize", schedule);
  window.addEventListener("pageshow", schedule);
  document.addEventListener("visibilitychange", schedule);
  reducedMotion.addEventListener("change", schedule);
  new MutationObserver(schedule).observe(root, { attributeFilter: ["lang"] });
  schedule();
})();
