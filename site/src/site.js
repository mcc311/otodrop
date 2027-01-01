// The languages of the site, and what each of them says
const texts = import.meta.glob("./text/*.json", { eager: true, import: "default" })
const app = import.meta.glob("../../lang/*.lproj/Localizable.strings", { eager: true, query: "?raw", import: "default" })
const guides = import.meta.glob("./guides/*.html", { eager: true, query: "?raw", import: "default" })

export const site = "https://otodrop.mcc311.me"
export const names = {"en": "English", "zh-Hant": "繁體中文", "zh-Hans": "简体中文", "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français", "de": "Deutsch", "it": "Italiano", "pt-BR": "Português (Brasil)", "ru": "Русский"}
// English lives at the top, every other language in a folder of its own
export const path = lang => lang === "en" ? "" : lang + "/"
// The privacy policy is in two languages
export const policies = ["en", "zh-Hant"].map(code => ({ code, address: `/${path(code)}privacy/` }))
export const everywhere = Object.keys(names).map(code => ({ code, address: "/" + path(code) }))

// The drawn panel says what the app itself says in this language
function appTexts(lang) {
  const strings = Object.fromEntries([...app[`../../lang/${lang}.lproj/Localizable.strings`].matchAll(/^"(.+)" = "(.+)";$/gm)].map(([, key, value]) => [key, value]))
  const say = key => { if (!strings[key]) throw Error(`${lang}: the app has no “${key}”`); return strings[key] }
  return {
    appField: say("Paste a link or search YouTube"), appReading: say("Reading video information…"), appBest: say("Best"), appHighest: say("Highest"),
    appButton: say("Download %@").replace("%@", "MP3"), appButtonVideo: say("Download %@").replace("%@", "MP4"),
    appProgress: say("Downloading %d%%").replaceAll("%%", "%"), appDone: say("Done · %@").replace("%@", "MP3"),
  }
}

export function textsIn(lang) {
  const text = texts[`./text/${lang}.json`], missing = Object.keys(texts["./text/en.json"]).filter(key => !(key in text))
  if (missing.length) throw Error(`${lang}: no ${missing}`)
  const chinese = lang === "zh-Hant"
  return {
    ...text, ...appTexts(lang), code: lang, policy: policies[chinese ? 1 : 0].address, policyLanguage: chinese ? "zh-Hant" : "en",
    private: text.private.replace(/^(.+?[，、])(.+)$/, "$1|$2"),   // Chinese and Japanese may break after the comma, not inside a word
  }
}

// The download button in every language, this one first
export const buttons = lang => Object.keys(names).sort((a, b) => (b === lang) - (a === lang)).map(code => [code, appTexts(code).appButton])

// The guides: guides/<name>.<language>.html, starting with its title and description
const order = ["youtube-to-mp3", "youtube-subtitles", "download-failed"]
export const allGuides = order.flatMap(name => Object.keys(names).filter(lang => guides[`./guides/${name}.${lang}.html`]).map(lang => {
  const [about, article] = guides[`./guides/${name}.${lang}.html`].slice(4).split("-->\n")
  return { name, lang, path: `${path(lang)}guide/${name}/`, article: article.trim(), ...JSON.parse(about) }
}))
export const guidesIn = lang => allGuides.filter(guide => guide.lang === lang)
export const languagesOf = name => allGuides.filter(guide => guide.name === name).map(({ lang, path }) => ({ code: lang, address: "/" + path }))
