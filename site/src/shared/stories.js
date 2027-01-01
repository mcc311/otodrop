// On a phone the features play one after another and stop at the last. Tap the right side for the next, the left side for the one before, hold to stop, or swipe. After the last comes the next page.
const box = document.querySelector(".tiles"), tiles = [...box.querySelectorAll(".tile")]
const phone = matchMedia("(max-width: 760px)"), still = matchMedia("(prefers-reduced-motion: reduce)")
const progress = document.createElement("div"); progress.className = "so-far"; progress.setAttribute("aria-hidden", "true")
const bars = tiles.map(() => progress.appendChild(document.createElement("i")).appendChild(document.createElement("b")))
// The same two steps for a keyboard or a screen reader, each named after the feature it leads to
const turns = [-1, 1].map(step => { const button = document.createElement("button"); button.type = "button"; button.className = "step-to"; button.addEventListener("click", () => move(step)); return button })
box.append(progress, ...turns)

const last = tiles.length - 1, after = box.closest(".page").nextElementSibling ?? box.closest("main")?.nextElementSibling
let now = 0, passed = 0, before = 0, held = false, seen = false, running = false, down = null
const time = () => +tiles[now].dataset.time || (tiles[now].querySelector(":scope > p") ? 6000 : 4500)   // longer when there is something to read
// A heading may hold both languages, one of them hidden
const name = heading => ([...heading.children].find(part => part.lang && getComputedStyle(part).display !== "none") ?? heading).textContent

// Before the first there is nothing: it starts again
function move(step) { if (step > 0 && now === last) after?.scrollIntoView({ behavior: still.matches ? "auto" : "smooth" }); else go(now ? step : Math.max(0, step)) }
function go(step) {
  const from = now
  now += step; passed = 0
  box.classList.toggle("back", step < 0)
  tiles.forEach((tile, index) => { tile.classList.toggle("leaving", index === from && step !== 0); tile.classList.toggle("showing", index === now) })
  progress.style.color = getComputedStyle(tiles[now].querySelector("h3")).color
  turns.forEach((button, index) => button.setAttribute("aria-label", name((index && now === last ? after?.querySelector("h2") : tiles[Math.max(0, now + (index ? 1 : -1))].querySelector("h3")) ?? tiles[now].querySelector("h3"))))
  draw(); box.dispatchEvent(new Event("turned", { bubbles: true }))
}
const draw = () => bars.forEach((bar, index) => { bar.style.transform = `scaleX(${index < now ? 1 : index > now ? 0 : still.matches ? 1 : Math.min(1, passed / time())})` })

function frame(moment) {
  if (!seen || !phone.matches || still.matches) { running = false; return }
  if (!held && !box.querySelector(":focus-visible")) passed += Math.min(60, moment - before)
  before = moment
  if (passed > time() && now < last) go(1); else draw()
  requestAnimationFrame(frame)
}
function run() { if (running || !seen || !phone.matches || still.matches) return; running = true; before = performance.now(); requestAnimationFrame(frame) }

box.addEventListener("pointerdown", event => {
  if (!phone.matches || !event.isPrimary) return
  if (event.target.closest("a, button")) { passed = 0; return }   // they are trying something: give them the whole time again
  held = true; down = { x: event.clientX, y: event.clientY, when: performance.now() }
})
addEventListener("pointerup", event => {
  if (!down || !event.isPrimary) return
  const x = event.clientX - down.x, y = event.clientY - down.y, quick = performance.now() - down.when < 350
  held = false; down = null
  if (Math.abs(x) > 40 && Math.abs(x) > Math.abs(y)) move(x < 0 ? 1 : -1)
  else if (quick && Math.hypot(x, y) < 12) move(event.clientX < innerWidth * .35 ? -1 : 1)
})
addEventListener("pointercancel", () => { held = false; down = null })

const fit = () => { box.classList.toggle("by-turns", phone.matches); if (phone.matches) go(-now); run() }
phone.addEventListener("change", fit); still.addEventListener("change", fit)
new IntersectionObserver(entries => { seen = entries.at(-1).isIntersecting; if (seen) passed = 0; run() }, { threshold: .6 }).observe(box)
// Once it is out of sight it goes back to the first, ready for the next visit
new IntersectionObserver(entries => { if (!entries.at(-1).isIntersecting && phone.matches && now) go(-now) }, { rootMargin: "-1px" }).observe(box)
fit()
