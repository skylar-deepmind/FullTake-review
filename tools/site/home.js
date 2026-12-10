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
      if (entry.intersectionRatio < 0.55) continue;
      const feature = entry.target;
      const demo = document.createElement("img");
      demo.className = "feature-demo";
      demo.alt = "";
      demo.addEventListener("load", () => {
        demo.classList.add("is-ready");
        feature.setAttribute("data-demo-started", "");
      }, { once: true });
      feature.querySelector(".feature-phone").append(demo);
      demo.src = feature.dataset.demoSrc;
      observer.unobserve(feature);
    }
  }, { threshold: 0.55 });

  function observeFeatures() {
    observer.disconnect();
    if (reducedMotion.matches) return;
    for (const feature of features) {
      if (!feature.querySelector(".feature-demo")) observer.observe(feature);
    }
  }

  reducedMotion.addEventListener("change", observeFeatures);
  observeFeatures();
})();
