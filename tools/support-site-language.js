(() => {
  function supportedLanguage(tag) {
    const parts = tag.toLowerCase().split("-");
    if (parts[0] === "en") return "en";
    if (parts[0] !== "zh") return undefined;
    if (parts.includes("hant")) return "zh-hant";
    if (parts.includes("hans")) return "zh-hans";
    return parts.some(part => ["tw", "hk", "mo"].includes(part)) ? "zh-hant" : "zh-hans";
  }

  const explicit = new URLSearchParams(location.search).get("lang");
  const preferences = navigator.languages?.length ? navigator.languages : [navigator.language || ""];
  const language = [explicit || "", ...preferences].map(supportedLanguage).find(Boolean) || "en";
  const page = location.pathname.startsWith("/privacy") ? "privacy/" : "";
  location.replace("/" + language + "/" + page + location.hash);
})();
