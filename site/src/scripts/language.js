// The language menu. The choice is remembered for the next visit.
const menu = document.querySelector("select")
menu.addEventListener("change", () => { try { localStorage.setItem("language", menu.selectedOptions[0].lang) } catch {} location.href = menu.value })
addEventListener("pageshow", () => { menu.value = menu.querySelector("[selected]").value })
