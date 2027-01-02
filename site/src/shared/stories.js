// A page with several parts shows one at a time, each on the whole screen: the features on a phone, the demo everywhere. They play one after another and stop at the last.
// Tap the right side for the next, the left side for the one before, hold to stop, or swipe. After the last comes the next page, before the first the page before.
import { name, nextTo, side, turnPage } from "./taps.js"
const still = matchMedia("(prefers-reduced-motion: reduce)")

// when: a media query, if it is not for every screen. headings: one for each part. time(index): how long it is shown. change(index, from): show this part. play(index, passed): called while it is shown.
export function stories({ when, box, headings, time, change, play = () => {} }) {
  const page = box.closest(".page, .steps"), last = headings.length - 1
  const progress = document.createElement("div"); progress.className = "so-far"; progress.setAttribute("aria-hidden", "true")
  const bars = headings.map(() => progress.appendChild(document.createElement("i")).appendChild(document.createElement("b")))
  // The same two steps for a keyboard or a screen reader, each named after the part it leads to
  const turns = [-1, 1].map(step => { const button = document.createElement("button"); button.type = "button"; button.className = "step-to"; button.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 8.500l8 8 8-8"/></svg>'; button.addEventListener("click", () => move(step)); return button })
  box.append(progress, ...turns)
  let now = 0, passed = 0, before = 0, held = false, seen = false, running = false, down = null

  const label = () => turns.forEach((button, index) => { const step = index ? 1 : -1; button.setAttribute("aria-label", name(headings[now + step] ?? nextTo(page, step)?.querySelector("h1, h2") ?? headings[now])) })
  function draw() {
    bars.forEach((bar, index) => { bar.style.transform = `scaleX(${index < now ? 1 : index > now ? 0 : still.matches ? 1 : Math.min(1, passed / time(now))})` })
    play(now, passed)
  }
  function go(index, from) {
    now = index; passed = 0
    box.classList.toggle("back", from > now); change(now, from)
    label(); draw(); progress.style.color = getComputedStyle(headings[now]).color; run(); box.dispatchEvent(new Event("turned", { bubbles: true }))
  }
  function move(step) { if (headings[now + step]) go(now + step, now); else turnPage(page, step) }

  function frame(moment) {
    if (!seen || !when.matches || still.matches) { running = false; return }
    if (!held && !box.querySelector(":focus-visible")) passed += Math.min(60, moment - before)
    before = moment
    if (passed > time(now) && now < last) go(now + 1, now); else draw()
    running = passed <= time(now); if (running) requestAnimationFrame(frame)
  }
  function run() { if (running || !seen || !when.matches || still.matches) return; running = true; before = performance.now(); requestAnimationFrame(frame) }

  box.addEventListener("pointerdown", event => {
    if (!when.matches || !event.isPrimary || event.button) return
    if (event.target.closest("a, button")) { passed = 0; run(); return }   // they are trying something: give them the whole time again
    held = true; down = { x: event.clientX, y: event.clientY, when: performance.now() }
  })
  addEventListener("pointerup", event => {
    if (!down || !event.isPrimary) return
    const x = event.clientX - down.x, y = event.clientY - down.y, quick = performance.now() - down.when < 350
    held = false; down = null
    if (Math.abs(x) > 40 && Math.abs(x) > Math.abs(y)) move(x < 0 ? 1 : -1)
    else if (quick && Math.hypot(x, y) < 12) move(side(event))
  })
  addEventListener("pointercancel", () => { held = false; down = null })

  const fit = () => { box.classList.toggle("by-turns", when.matches); if (when.matches) go(0) }
  when.addEventListener("change", fit); still.addEventListener("change", fit)
  new MutationObserver(label).observe(document.documentElement, { attributeFilter: ["lang"] })
  new IntersectionObserver(entries => { seen = entries.at(-1).isIntersecting; if (seen) passed = 0; run() }, { threshold: .6 }).observe(box)
  // Once it is out of sight it goes back to the first, ready for the next visit
  new IntersectionObserver(entries => { if (!entries.at(-1).isIntersecting && when.matches && (now || passed)) go(0) }, { rootMargin: "-1px" }).observe(box)
  fit()
  return { move }
}

// The demo has one stage for all its steps. A still copy of the old scene stays below while the new one comes in over it.
export function scenes({ section, stage, headings, time, play }) {
  let old
  const clear = () => { old?.remove(); old = null; stage.classList.remove("turning") }
  stage.addEventListener("animationend", event => { if (event.target === stage) clear() })
  const story = stories({ when: matchMedia("all"), box: section, headings, time, play, change(now, from) {
    clear()
    if (from === undefined) return
    old = stage.cloneNode(true); old.classList.add("was"); old.setAttribute("aria-hidden", "true"); stage.after(old)
    void stage.offsetWidth; stage.classList.add("turning")   // starts the movement again when someone taps quickly
  } })
  scrolls(section, story.move)
  return story
}

// One turn of the wheel, or one swipe on a trackpad, is one step; after the last step it is the next page.
// A swipe goes on for a second by itself. It ends with a pause, or when the numbers suddenly grow: that is the next swipe.
function scrolls(section, move) {
  let before = 0, began = 0, usual = 0, sum = 0, mine = false, done = false
  addEventListener("wheel", event => {
    if (event.ctrlKey) return
    const now = performance.now(), by = event.deltaY * (event.deltaMode ? 16 : 1), size = Math.abs(by)
    const fresh = now - before > 150 || now - began > 450 && size > 20 && size > usual * 1.6
    before = now; usual = fresh ? size : usual * .7 + size * .3
    if (fresh) { began = now; sum = 0; done = false; mine = Math.abs(section.getBoundingClientRect().top) < 3 }   // a swipe that began on another page does not count here
    if (!mine || !event.cancelable) return
    event.preventDefault(); sum += by
    if (!done && Math.abs(sum) >= 4) { done = true; began = now; move(Math.sign(sum)) }
  }, { passive: false, capture: true })
}
