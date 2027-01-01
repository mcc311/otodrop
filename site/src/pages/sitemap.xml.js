import { allGuides, everywhere, languagesOf, policies, site } from "../site.js"

// Every page with its other languages
const entries = languages => languages.map(({ address }) => `<url><loc>${site}${address}</loc>${[...languages, { ...languages[0], code: "x-default" }].map(other => `<xhtml:link rel="alternate" hreflang="${other.code}" href="${site}${other.address}"/>`).join("")}</url>`)
const urls = [everywhere, policies, ...new Set(allGuides.map(({ name }) => name)).values().map(languagesOf)].flatMap(entries)
export const GET = () => new Response(`<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n${urls.join("\n")}\n</urlset>\n`)
