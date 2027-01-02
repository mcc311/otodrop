import { defineConfig } from "astro/config"

// The styles are in the page itself: Safari does not wait for a separate file before the scripts run, and they measure the page
export default defineConfig({ site: "https://otodrop.mcc311.me", build: { inlineStylesheets: "always" }, compressHTML: true })
