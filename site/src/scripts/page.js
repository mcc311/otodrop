// The MP3 and MP4 switch changes by itself until someone presses it
const picker = document.querySelector(".picker"), kinds = [...picker.querySelectorAll("button")]
function pick(kind) { kinds.forEach((button, index) => button.setAttribute("aria-pressed", index === kind)); picker.classList.toggle("video", kind === 1) }
kinds.forEach((button, index) => button.addEventListener("click", () => { clearInterval(turns); pick(index) }))
// Pages play their animation when they come into view
const seen = new IntersectionObserver(entries => entries.forEach(entry => entry.target.classList.toggle("here", entry.isIntersecting)), { threshold: .55 })
for (const page of document.querySelectorAll(".page")) seen.observe(page)
const turns = matchMedia("(prefers-reduced-motion: reduce)").matches ? 0 : setInterval(() => { if (picker.closest(".here")) pick(picker.classList.contains("video") ? 0 : 1) }, 2600)
// On phones the features are cards side by side, with a dot for each
const cards = document.querySelector(".tiles"), dots = [...document.querySelectorAll(".dots i")]
cards.addEventListener("scroll", () => { const now = Math.round(cards.scrollLeft / (cards.scrollWidth - cards.clientWidth) * (dots.length - 1)); dots.forEach((dot, index) => dot.classList.toggle("on", index === now)) }, { passive: true })
