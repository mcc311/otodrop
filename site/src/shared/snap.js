// Goes in the head: one page at a time from the very start. Decided later, a swipe made while the page loads would move the wrong part of it.
if (!matchMedia("(prefers-reduced-motion: reduce)").matches) document.documentElement.classList.add("snap")
