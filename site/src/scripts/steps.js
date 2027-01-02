import { scenes } from "../shared/stories.js"

// Copy, paste, download. Everything is a function of time, so it also runs backwards.
(() => {
  const section = document.getElementById("steps")
  if (!section || matchMedia("(prefers-reduced-motion: reduce)").matches) return
  section.classList.add("live"); document.documentElement.classList.add("snap")
  const $ = selector => section.querySelector(selector)
  const stage = $(".stage"), desk = $(".desk"), words = $(".words"), steps = [...section.querySelectorAll("li")]
  const bar = $(".bar"), note = $(".note"), browser = $(".browser"), selection = $(".link em"), app = $(".app"), hint = $(".hint"), url = $(".url")
  const reading = $(".reading"), found = $(".found"), get = $(".get"), job = $(".job"), jobText = $(".job small"), file = $(".file"), pointer = $(".pointer"), sea = $(".sea")

  // When things happen, on a scale of 0 to 9.4
  const copied = 1.3, left = 1.5, opened = 3.1, pasted = 4.3, ready = 5.2, download = 5.9, clicked = 6.9, saved = 8.6, starts = [-1, opened, download, 99]

  const clamp = x => Math.min(1, Math.max(0, x)), mix = (a, b, x) => a + (b - a) * x
  const ease = (t, a, b) => { const x = clamp((t - a) / (b - a)); return x * x * (3 - 2 * x) }
  const bump = (t, at) => clamp(1 - Math.abs(t - at) / .22)   // 1 when something is pressed
  const pop = (t, a, b) => { const x = clamp((t - a) / (b - a)) - 1; return 1 + 2.4 * x * x * x + 1.4 * x * x }
  const show = (element, alpha) => { element.style.opacity = alpha; element.style.visibility = alpha > 0 ? "visible" : "hidden" }

  let sharp, linkWidth, W, H, tall, size, near, far, wordTop, firstTop
  function measure() {
    W = stage.clientWidth; H = stage.clientHeight
    tall = W <= 760 || W < H * .9; section.classList.toggle("tall", tall)
    if (tall) {   // one word at a time, as large as the longest one allows
      words.style.fontSize = "100px"
      const widest = Math.max(...steps.map(step => (step.querySelector(".keys") || step.querySelector("h3")).getBoundingClientRect().right - step.getBoundingClientRect().left))
      size = Math.min(W * .17, H * .085, 100 * (W - 56) / widest)
    } else size = Math.min(W * .064, H * .125)
    const edge = tall ? 28 : Math.max(W * .06, (W - 1240) / 2), top = tall ? .37 * H : 0
    // A camera is a zoom, and the point of the desktop that belongs at a place on the screen
    const camera = (zoom, x, y, screenX, screenY) => ({ zoom, x: x - (screenX - W / 2) / zoom, y: y - (screenY - H / 2) / zoom })
    const zoom = tall ? Math.min(W * .92 / 340, (H - top - 88) / 412) : Math.min(W * .42 / 340, H * .92 / 412)
    const margin = tall ? (W - 340 * zoom) / 2 : 20   // the panel hangs in the right corner, under the icons of the menu bar
    far = camera(zoom, 1184, 0, W - margin, top)
    bar.style.setProperty("--start", 1184 - (W - margin - 20) / zoom + "px")
    // Everything is laid out at its largest size and only ever made smaller: Safari blurs what a transform makes larger
    sharp = 1
    for (let pass = 0; pass < 2; pass++) {   // large letters are set a little closer, so the link is measured again at its real size
      for (const part of desk.children) part.style.zoom = sharp
      linkWidth = 500 * $(".link").getBoundingClientRect().width / $(".address").getBoundingClientRect().width
      near = tall ? camera(W * .8 / linkWidth, 500, 86, W * .12, H * .53) : camera(W * .56 / linkWidth, 500, 86, edge, H * .32)
      if (!pass) sharp = Math.max(1, near.zoom, far.zoom)
    }
    wordTop = tall ? H * .37 / 2 - size * .62 - 34 : H * .5 - size * 2.4; firstTop = tall ? wordTop : H * .56
    words.style.fontSize = size + "px"; words.style.left = edge + "px"
    if (!tall) {   // in a low window the first words move up, clear of the dots
      const text = steps[0].querySelector("p"), head = words.firstElementChild === steps[0].parentNode ? 0 : steps[0].offsetTop
      firstTop = Math.min(firstTop, H * .95 - 48 - 20 - head - text.offsetTop - text.offsetHeight)
    }
  }

  function draw(t) {
    const move = ease(t, left + .15, opened + .15), zoom = Math.exp(mix(Math.log(near.zoom), Math.log(far.zoom), move))
    const along = Math.abs(near.zoom - far.zoom) < .001 ? move : (1 / zoom - 1 / near.zoom) / (1 / far.zoom - 1 / near.zoom)   // one even speed
    desk.style.transform = `translate(${W / 2}px,${H / 2}px) scale(${zoom / sharp}) translate(${-mix(near.x, far.x, along) * sharp}px,${-mix(near.y, far.y, along) * sharp}px)`

    words.style.transform = `translateY(${mix(firstTop, wordTop, ease(t, left + .15, opened - .1))}px)`
    steps.forEach((step, index) => {
      const [word, text, keys] = [step.querySelector("h3"), step.querySelector("p"), step.querySelector(".keys")]
      const arrives = index ? ease(t, starts[index] - .12, starts[index] + .06) : 1, next = starts[index + 1]
      const leaves = tall ? ease(t, next - .4, next - .12) : ease(t, next - .15, next + .1)   // it makes room, or turns grey
      show(word, arrives * (tall ? 1 - leaves : 1)); word.style.transform = `translateY(${(1 - arrives) * .3 - (tall ? leaves * .3 : 0)}em)`
      word.style.color = tall ? "" : `color-mix(in srgb, var(--ink), var(--deep) ${leaves * 100}%)`
      show(text, (index ? ease(t, starts[index], starts[index] + .3) : 1) * (1 - ease(t, next - .35, next - .15)))
      if (!keys) return
      const at = [copied, pasted][index]
      show(keys, ease(t, at - .75, at - .5) * (1 - ease(t, at + .35, at + .6)))
      keys.style.setProperty("--rise", .22 * (1 - bump(t, at)) + "em")
    })

    const selected = ease(t, .25, 1.05)
    selection.style.transform = `scaleX(${selected})`; selection.style.background = `color-mix(in srgb, #b3d6ff, #5aa5ff ${bump(t, copied) * 100}%)`
    // First the whole screen is the web page, then the whole screen is the desktop: one is gone before the other comes
    show(browser, 1 - ease(t, left + .15, left + .6)); show(bar, ease(t, left + .6, left + 1.05))
    stage.style.background = `color-mix(in srgb, #fff, var(--red) ${100 * ease(t, left + .2, left + 1)}%)`
    show(sea, ease(t, left + .5, left + 1.1))
    const sailing = t > left + .6; if (section.classList.contains("sailing") !== sailing) { section.classList.toggle("sailing", sailing); section.dispatchEvent(new Event("turned", { bubbles: true })) }
    note.style.background = `rgb(0 0 0 / ${.1 * ease(t, opened - .08, opened)})`

    // The panel
    show(app, ease(t, opened - .05, opened + .1)); app.style.transform = `scale(${mix(.92, 1, pop(t, opened - .05, opened + .4))})`
    const empties = ease(t, clicked + .12, clicked + .4)
    app.style.height = mix(mix(mix(80, 116, ease(t, pasted, pasted + .15)), 347, ease(t, ready - .1, ready + .3)), 160, empties) + "px"
    const filled = t >= pasted && t < clicked + .2
    show(url, filled ? 1 : 0); show(hint, filled ? 0 : 1)
    show(reading, ease(t, pasted, pasted + .12) * (1 - ease(t, ready - .1, ready)))
    reading.querySelector("i").style.transform = `translateX(${mix(-100, 234, ease(t, pasted, ready))}%)`
    show(found, ease(t, ready - .05, ready + .2) * (1 - ease(t, clicked + .1, clicked + .25)))
    get.style.filter = `brightness(${1 - .3 * bump(t, clicked)})`
    show(job, ease(t, clicked + .25, clicked + .45))
    const percent = Math.round(100 * clamp((t - clicked - .4) / (saved - clicked - .5))), done = t >= saved
    job.querySelector("i").style.transform = `translateX(${percent - 100}%)`; job.querySelector(".track").style.display = done ? "none" : ""
    const says = done ? jobText.dataset.done : jobText.dataset.progress.replace("%d", percent)
    if (jobText.textContent !== says) jobText.textContent = says
    const p = pop(t, saved, saved + .5); show(file, ease(t, saved, saved + .12)); file.style.transform = `translateY(${mix(-50, 0, p)}px) scale(${mix(.85, 1, p)})`

    // The pointer: to the icon, to the field, to the button
    const a = ease(t, left + .3, opened - .15), b = ease(t, opened + .2, pasted - .2), c = ease(t, download - .1, clicked - .3)
    const x = mix(mix(mix(500 + linkWidth * selected, 1008, a), 1040, b), 944, c), y = mix(mix(mix(90, 18, a), 94, b), 357, c)
    show(pointer, 1 - ease(t, clicked + .1, clicked + .3))
    pointer.style.transform = `translate(${x}px,${y}px) scale(${(.8 + .2 * move) * (1 - .14 * (bump(t, opened) + bump(t, clicked)))})`
  }

  const ends = [1.55, 5.5, 9.2]
  // It plays by itself from the first step to the last, one at a time (stories.js). Each step starts right where it has something to show.
  const SPEED = 1.7, HOLD = 1.5
  const enter = index => index ? starts[index] + .08 : 0
  const top = () => section.getBoundingClientRect().top
  let now = 0
  // Nothing is shown until the section before it has almost left the screen
  function arrive() { desk.style.opacity = words.style.opacity = 1 - ease(top() / H, .04, .3) }
  function reset() { measure(); arrive(); draw(now) }
  reset()
  addEventListener("scroll", arrive, { passive: true, capture: true }); addEventListener("resize", reset)
  const story = scenes({
    section, stage, headings: steps.map(step => step.querySelector("h3")), time: index => 1000 * ((ends[index] - enter(index)) / SPEED + HOLD),
    play(index, passed) { const t = Math.min(ends[index], enter(index) + passed / 1000 * SPEED); if (t !== now) draw(now = t) },
  })
  addEventListener("keydown", event => {
    if (Math.abs(top()) > H / 2 || event.metaKey || event.ctrlKey || event.altKey || event.target.closest?.("select, input")) return
    if (event.key === "ArrowRight") story.move(1); else if (event.key === "ArrowLeft") story.move(-1)
  })

  // One notch of a mouse wheel is too short to reach the next page by itself, so it gets a push
  const pages = document.body
  let start, turned = 0, quiet
  function turn(from, down) {
    const stops = [...document.querySelectorAll(".page, .stop")].map(stop => stop.getBoundingClientRect().top + pages.scrollTop)
    const next = down ? stops.find(top => top > from + 5) : stops.findLast(top => top < from - 5)
    if (next !== undefined) pages.scrollTo({ top: next, behavior: "smooth" })
  }
  addEventListener("wheel", event => {
    if (event.ctrlKey || event.defaultPrevented) return   // the demo took it for a step
    if (!quiet) { start = pages.scrollTop; turned = 0 }
    turned += event.deltaY; clearTimeout(quiet)
    quiet = setTimeout(() => {
      quiet = 0
      if (Math.abs(turned) < 4 || Math.abs(pages.scrollTop - start) > H / 3) return
      turn(start, turned > 0)
    }, 90)
  }, { passive: true })
  addEventListener("keydown", event => {
    if (event.target !== document.body || event.metaKey || event.ctrlKey || event.altKey) return
    const down = ["PageDown", "ArrowDown"].includes(event.key) || event.key === " " && !event.shiftKey
    if (!down && !["PageUp", "ArrowUp", " "].includes(event.key)) return
    event.preventDefault(); if (event.repeat) return
    if (Math.abs(top()) < H / 2) story.move(down ? 1 : -1); else turn(pages.scrollTop, down)
  })
  if (location.hash) document.querySelector(location.hash)?.scrollIntoView()
})()
