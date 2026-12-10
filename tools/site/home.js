(() => {
  const legacyDemo = document.querySelector("main").dataset.legacyDemo;
  if (legacyDemo && /^#demo-(en|zh-hans|zh-hant)$/.test(window.location.hash)) {
    window.location.replace(legacyDemo);
    return;
  }

  const iOS = /iPhone|iPad|iPod/.test(navigator.userAgent) ||
    (/Macintosh/.test(navigator.userAgent) && navigator.maxTouchPoints > 1);
  if (iOS) {
    for (const link of document.querySelectorAll("[data-ios-store]")) {
      link.href = link.dataset.iosStore;
    }
  }

  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
  const features = document.querySelectorAll("[data-scroll-feature]");
  const observer = new IntersectionObserver(entries => {
    if (reducedMotion.matches) return;
    for (const entry of entries) {
      const feature = entry.target;
      let demo = feature.querySelector(".feature-demo");
      if (!entry.isIntersecting) {
        demo?.pause();
        continue;
      }
      if (entry.intersectionRatio < 0.55) continue;
      feature.closest(".feature").setAttribute("data-in-view", "");
      if (!demo) {
        demo = document.createElement("video");
        demo.className = "feature-demo";
        demo.loop = true;
        demo.defaultMuted = true;
        demo.muted = true;
        demo.playsInline = true;
        demo.setAttribute("aria-hidden", "true");
        demo.addEventListener("playing", () => demo.classList.add("is-ready"), { once: true });
        feature.querySelector(".feature-phone").append(demo);
        demo.src = feature.dataset.demoSrc;
      }
      demo.play().catch(() => {});
    }
  }, { threshold: [0, 0.55] });

  function observeFeatures() {
    observer.disconnect();
    for (const feature of features) {
      if (reducedMotion.matches) feature.querySelector(".feature-demo")?.pause();
      else observer.observe(feature);
    }
  }

  reducedMotion.addEventListener("change", observeFeatures);
  observeFeatures();
})();
