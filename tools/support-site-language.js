(() => {
  function supportedLanguage(tag) {
    const parts = tag.toLowerCase().split("-");
    if (parts[0] === "en") return "en";
    if (parts[0] !== "zh") return undefined;
    if (parts.includes("hant")) return "zh-Hant";
    if (parts.includes("hans")) return "zh-Hans";
    return parts.some(part => ["tw", "hk", "mo"].includes(part)) ? "zh-Hant" : "zh-Hans";
  }

  function browserLanguage() {
    const preferences = navigator.languages?.length ? navigator.languages : [navigator.language || ""];
    return preferences.map(supportedLanguage).find(Boolean) || "en";
  }

  const root = document.documentElement;
  const initialURL = new URL(location.href);
  const explicit = supportedLanguage(initialURL.searchParams.get("lang") || "");
  const automatic = root.hasAttribute("data-auto-language");
  let savedLanguage;
  try {
    savedLanguage = supportedLanguage(localStorage.getItem("fulltake-language") || "");
  } catch {}
  let selection = explicit || (automatic ? savedLanguage : root.lang);
  root.lang = selection || browserLanguage();

  document.addEventListener("DOMContentLoaded", () => {
    const picker = document.querySelector("[data-language-picker]");
    const toggle = picker.querySelector("[data-language-toggle]");
    const menu = picker.querySelector(".language-menu");
    const links = picker.querySelectorAll("[data-language-choice]");
    const autoButton = picker.querySelector("[data-language-auto]");
    const hoverPointer = window.matchMedia("(hover: hover) and (pointer: fine)");
    const destinations = document.querySelectorAll("[data-language-destination]");
    const labels = document.querySelectorAll("[data-label-en]");
    const pagePath = initialURL.pathname.replace(/^\/(en|zh-hans|zh-hant)(?=\/)/, "");
    const route = pagePath.endsWith("/") ? pagePath : pagePath + "/";
    let openedWithHover = false;

    function setMenuOpen(open, withHover = false) {
      menu.hidden = !open;
      toggle.setAttribute("aria-expanded", String(open));
      openedWithHover = withHover;
    }

    function showLanguage() {
      const language = selection || browserLanguage();
      root.lang = language;
      const tag = language.toLowerCase();
      const heading = document.querySelector('main [data-language-copy="' + language + '"] h1');
      document.title = heading.textContent.trim() + " · FullTake";
      for (const link of links) {
        if (selection && link.hreflang === language) {
          link.setAttribute("aria-current", "true");
        } else {
          link.removeAttribute("aria-current");
        }
      }
      autoButton.setAttribute("aria-pressed", String(!selection));
      for (const link of destinations) {
        link.href = "/" + (selection ? tag + "/" : "") + link.dataset.languageDestination;
      }
      for (const element of labels) {
        element.setAttribute("aria-label", element.getAttribute("data-label-" + tag));
      }
    }

    function updateAddress() {
      const url = new URL(location.href);
      url.pathname = selection ? "/" + selection.toLowerCase() + route : route;
      url.searchParams.delete("lang");
      if (/^#features-(en|zh-hans|zh-hant)$/.test(url.hash)) {
        url.hash = "features-" + root.lang.toLowerCase();
      }
      if (url.href !== location.href) history.replaceState(history.state, "", url);
    }

    function select(language, keyboard) {
      selection = language;
      try {
        if (selection) localStorage.setItem("fulltake-language", selection);
        else localStorage.removeItem("fulltake-language");
      } catch {}
      showLanguage();
      updateAddress();
      setMenuOpen(false);
      if (keyboard) toggle.focus({ preventScroll: true });
    }

    autoButton.hidden = false;
    showLanguage();
    for (const link of links) {
      link.addEventListener("click", event => {
        if (event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
        event.preventDefault();
        select(link.hreflang, event.detail === 0);
      });
    }
    autoButton.addEventListener("click", event => select(undefined, event.detail === 0));
    picker.addEventListener("pointerenter", event => {
      if (event.pointerType === "mouse" && hoverPointer.matches && menu.hidden) {
        setMenuOpen(true, true);
      }
    });
    picker.addEventListener("pointerleave", event => {
      if (event.pointerType === "mouse" && openedWithHover && !picker.querySelector(":focus-visible")) {
        setMenuOpen(false);
      }
    });
    toggle.addEventListener("click", event => {
      setMenuOpen(menu.hidden || (event.detail !== 0 && openedWithHover));
    });
    picker.addEventListener("focusout", event => {
      if (event.relatedTarget && !picker.contains(event.relatedTarget)) setMenuOpen(false);
    });
    picker.addEventListener("keydown", event => {
      if (event.key === "Escape" && !menu.hidden) {
        setMenuOpen(false);
        toggle.focus({ preventScroll: true });
      }
    });
    document.addEventListener("pointerdown", event => {
      if (!picker.contains(event.target) && !menu.hidden) setMenuOpen(false);
    });
    window.addEventListener("languagechange", () => {
      if (selection) return;
      showLanguage();
      updateAddress();
    });
  });
})();
