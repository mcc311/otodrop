// Safari on a phone colours the strips behind its bars after whatever is fixed to the edges of the screen, and leaves them white when nothing is.
// So two thin lines take the colours of the page being looked at. A page that is not one flat colour names its own: --edge-top and --edge-bottom.
addEventListener("DOMContentLoaded", () => {   // by then the demo has said whether the pages snap
  if (!document.documentElement.classList.contains("snap")) return
  const lines = {}
  let page
  // Safari looks at a line only once, so another colour needs a new line
  function line(side, colour) {
    if (lines[side]?.colour === colour) return
    const next = document.createElement("div")
    next.className = `edge ${side}`; next.setAttribute("aria-hidden", "true"); next.style.background = next.colour = colour
    lines[side]?.remove(); document.documentElement.append(lines[side] = next)
  }
  function paint() {
    const from = page?.querySelector(".by-turns .showing") ?? page
    if (!from) return
    const look = getComputedStyle(from), top = look.getPropertyValue("--edge-top") || look.backgroundColor
    document.documentElement.style.setProperty("--edge", top)   // for the body: what Safari falls back on when it misses a line
    line("above", top); line("below", look.getPropertyValue("--edge-bottom") || look.backgroundColor)
  }
  // The page that lies across the middle of the screen
  const middle = new IntersectionObserver(entries => { for (const entry of entries) if (entry.isIntersecting) page = entry.target; paint() }, { rootMargin: "-50% 0px -50% 0px" })
  document.querySelectorAll(".page, .steps").forEach(part => middle.observe(part))
  addEventListener("turned", paint)   // something inside the page changed its colour
})
