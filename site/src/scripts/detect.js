// The English page sends visitors to their own language, unless they have chosen one before
(() => {
  const available = ["en", "zh-Hant", "zh-Hans", "ja", "ko", "es", "fr", "de", "it", "pt-BR", "ru"]
  const match = tag => {
    const [language, ...rest] = tag.toLowerCase().split("-")
    if (language === "zh") return rest.some(part => ["hant", "tw", "hk", "mo"].includes(part)) && !rest.includes("hans") ? "zh-Hant" : "zh-Hans"
    return available.find(code => code.toLowerCase().split("-")[0] === language)
  }
  let chosen
  try { chosen = localStorage.getItem("language") } catch {}
  const code = available.includes(chosen) ? chosen : navigator.languages.map(match).find(Boolean)
  if (code && code !== "en") location.replace(code + "/" + location.search + location.hash)
})()
