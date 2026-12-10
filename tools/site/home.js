(() => {
  const legacyDemo = document.querySelector("main").dataset.legacyDemo;
  if (legacyDemo && /^#demo-(en|zh-hans|zh-hant)$/.test(window.location.hash)) {
    window.location.replace(legacyDemo);
    return;
  }

  const root = document.documentElement;
  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
  let pendingFrame = null;
  const clamp = value => Math.min(1, Math.max(0, value));

  function update() {
    pendingFrame = null;
    if (reducedMotion.matches) {
      root.removeAttribute("data-feature-motion");
      return;
    }

    const language = root.lang.toLowerCase();
    const features = document.getElementById("features-" + language);
    const height = window.innerHeight;
    for (const art of features.querySelectorAll("[data-scroll-feature]")) {
      const top = art.getBoundingClientRect().top;
      const progress = clamp((height * 0.98 - top) / Math.min(height * 0.63, 540));
      art.style.setProperty("--arrival", progress.toFixed(3));
      art.style.setProperty("--detail", clamp((progress - 0.30) / 0.70).toFixed(3));
    }
    root.setAttribute("data-feature-motion", "");
  }

  function schedule() {
    if (pendingFrame === null) pendingFrame = requestAnimationFrame(update);
  }

  window.addEventListener("scroll", schedule, { passive: true });
  window.addEventListener("resize", schedule);
  window.addEventListener("pageshow", schedule);
  reducedMotion.addEventListener("change", schedule);
  new MutationObserver(schedule).observe(root, { attributeFilter: ["lang"] });
  schedule();
})();
