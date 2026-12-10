(() => {
  const legacyDemo = document.querySelector("main").dataset.legacyDemo;
  if (legacyDemo && /^#demo-(en|zh-hans|zh-hant)$/.test(window.location.hash)) {
    window.location.replace(legacyDemo);
    return;
  }

  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
  const demos = new Map();
  let hasScrolled = window.scrollY > 0;

  function update(demo) {
    const playing = demo.visible && (demo.requested ?? (hasScrolled && !reducedMotion.matches));
    if (playing === demo.playing) return;
    demo.playing = playing;
    demo.image.src = playing ? demo.animation : demo.poster;
    demo.button.textContent = playing ? demo.button.dataset.stopLabel : demo.playLabel;
  }

  const observer = new IntersectionObserver(entries => {
    for (const entry of entries) {
      const demo = demos.get(entry.target);
      demo.visible = entry.intersectionRatio >= 0.55;
      update(demo);
    }
  }, { threshold: 0.55 });

  for (const figure of document.querySelectorAll("[data-history-demo]")) {
    const image = figure.querySelector("img");
    const button = figure.querySelector("button");
    const demo = {
      image,
      button,
      animation: figure.dataset.historyDemo,
      poster: image.getAttribute("src"),
      playLabel: button.textContent,
      visible: false,
      playing: false,
    };
    demos.set(image, demo);
    button.hidden = false;
    button.addEventListener("click", () => {
      demo.requested = !demo.playing;
      update(demo);
    });
    observer.observe(image);
  }

  window.addEventListener("scroll", () => {
    hasScrolled = true;
    for (const demo of demos.values()) update(demo);
  }, { once: true, passive: true });

  reducedMotion.addEventListener("change", () => {
    for (const demo of demos.values()) update(demo);
  });
})();
