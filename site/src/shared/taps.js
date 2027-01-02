// The whole site can be walked through by tapping or clicking. A finger goes on at the right side and back at the left side; a mouse goes on everywhere, and back with its wheel.
// The demo, and the features on a phone, listen for themselves (stories.js).
const still = matchMedia("(prefers-reduced-motion: reduce)")
const own = "a, button, input, select, textarea, label, form, code, iframe"   // these do something themselves
// A heading may hold both languages, one of them hidden
export const name = heading => ([...heading.children].find(part => part.lang && getComputedStyle(part).display !== "none") ?? heading).textContent
export const side = event => event.pointerType !== "mouse" && event.clientX < innerWidth * .35 ? -1 : 1

export function nextTo(page, step) { const pages = [...document.querySelectorAll(".page, .steps")]; return pages[pages.indexOf(page) + step] }
export const turnPage = (from, step) => nextTo(from, step)?.scrollIntoView({ behavior: still.matches ? "auto" : "smooth" })

let down = null
addEventListener("pointerdown", event => {
  down = null
  const page = event.target.closest?.(".page, .steps")
  if (!page || !event.isPrimary || event.button || !document.documentElement.classList.contains("snap")) return
  if (event.target.closest(own) || event.target.closest(".by-turns")) return
  // This tap only puts the keyboard away, or lets go of selected text
  if (document.activeElement?.matches("input, select, textarea") || !getSelection().isCollapsed) return
  down = { page, x: event.clientX, y: event.clientY, when: performance.now() }
})
addEventListener("pointerup", event => {
  if (!down || !event.isPrimary) return
  const { page, x, y, when } = down; down = null
  if (performance.now() - when > 350 || Math.hypot(event.clientX - x, event.clientY - y) > 12) return
  turnPage(page, side(event))
})
addEventListener("pointercancel", () => { down = null })

// Every page fills the whole screen, so a small arrow says that there is more below. The demo has its own (stories.js).
const arrows = [...document.querySelectorAll(".page")].filter(page => nextTo(page, 1)).map(page => {
  const arrow = document.createElement("button")
  arrow.type = "button"; arrow.className = "more-below"; arrow.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 8.500l8 8 8-8"/></svg>'
  arrow.addEventListener("click", () => turnPage(page, 1)); page.append(arrow)
  return () => arrow.setAttribute("aria-label", name(nextTo(page, 1).querySelector("h2")))
})
const label = () => arrows.forEach(say => say())
new MutationObserver(label).observe(document.documentElement, { attributeFilter: ["lang"] }); label()
