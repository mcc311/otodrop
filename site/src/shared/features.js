// The features, one at a time on a phone (stories.js)
import { stories } from "./stories.js"
const box = document.querySelector(".tiles"), tiles = [...box.querySelectorAll(".tile")]
stories({
  when: matchMedia("(max-width: 760px)"), box, headings: tiles.map(tile => tile.querySelector("h3")),
  time: index => +tiles[index].dataset.time || (tiles[index].querySelector(":scope > p") ? 6000 : 4500),   // longer when there is something to read
  change(now, from) { tiles.forEach((tile, index) => { tile.classList.toggle("leaving", index === from); tile.classList.toggle("showing", index === now) }) },
})
