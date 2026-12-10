(() => {
  function supportedLanguage(tag) {
    const parts = tag.toLowerCase().split("-");
    if (parts[0] === "en") return "en";
    if (parts[0] !== "zh") return undefined;
    if (parts.includes("hant")) return "zh-Hant";
    if (parts.includes("hans")) return "zh-Hans";
    return parts.some(part => ["tw", "hk", "mo"].includes(part)) ? "zh-Hant" : "zh-Hans";
  }

  const root = document.documentElement;
  const initialURL = new URL(location.href);
  const explicit = supportedLanguage(initialURL.searchParams.get("lang") || "");
  const preferences = navigator.languages?.length ? navigator.languages : [navigator.language || ""];
  const preferred = preferences.map(supportedLanguage).find(Boolean);
  root.lang = explicit || (root.hasAttribute("data-auto-language") ? preferred : root.lang) || "en";

  document.addEventListener("DOMContentLoaded", () => {
    const links = document.querySelectorAll("[data-language-choice]");
    const destinations = document.querySelectorAll("[data-language-destination]");
    const labels = document.querySelectorAll("[data-label-en]");

    function showLanguage(language) {
      root.lang = language;
      const heading = document.querySelector('main [data-language-copy="' + language + '"] h1');
      document.title = heading.textContent + " · FullTake";
      for (const video of document.querySelectorAll("main video")) {
        if (video.closest("[data-language-copy]").dataset.languageCopy !== language) video.pause();
      }
      for (const link of links) {
        if (link.hreflang === language) {
          link.setAttribute("aria-current", "page");
        } else {
          link.removeAttribute("aria-current");
        }
      }
      for (const link of destinations) {
        link.href = "/" + language.toLowerCase() + "/" + link.dataset.languageDestination;
      }
      for (const element of labels) {
        element.setAttribute("aria-label", element.getAttribute("data-label-" + language.toLowerCase()));
      }
    }

    showLanguage(root.lang);
    for (const link of links) {
      link.addEventListener("click", event => {
        if (event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
        event.preventDefault();
        const language = link.hreflang;
        if (language === root.lang) return;
        showLanguage(language);
        const url = new URL(location.href);
        url.pathname = new URL(link.href).pathname;
        url.searchParams.delete("lang");
        const demo = document.querySelector("#demo-" + language.toLowerCase());
        if (demo && url.hash.startsWith("#demo-")) url.hash = demo.id;
        history.replaceState(history.state, "", url);
      });
    }
  });
})();
