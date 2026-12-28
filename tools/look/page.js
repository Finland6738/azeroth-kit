// The switches of the page, and the pieces that answer to a click. No library, no network.
"use strict";
const body = document.body;
const chosen = { theme: null, palette: null, high: "usual", size: "md", moves: "yes", effects: "yes", eyes: "none", zoom: "2", scene: "dark" };
const first = /l-(\S+?)-(standard|red-green|blue-yellow|[a-z]+)-(usual|high)/.exec(body.className);
chosen.theme = first[1];
chosen.palette = first[2];

function lookClass(theme, palette, high) {
  return "l-" + theme + "-" + palette + "-" + high;
}

function put(element, start, name) {
  element.classList.remove(...[...element.classList].filter((c) => c.startsWith(start)));
  if (name) element.classList.add(name);
}

function show() {
  put(body, "l-", lookClass(chosen.theme, chosen.palette, chosen.high));
  put(body, "eyes-", chosen.eyes === "none" ? "" : "eyes-" + chosen.eyes);
  put(body, "zoom-", "zoom-" + chosen.zoom);     // the page of the bars only: how large, and on what
  put(body, "scene-", "scene-" + chosen.scene);
  body.classList.toggle("moves", chosen.moves === "yes");
  body.classList.toggle("effects", chosen.effects === "yes");
  for (const part of document.querySelectorAll("[data-theme]"))
    put(part, "l-", lookClass(part.dataset.theme, part.dataset.palette || chosen.palette, chosen.high));
  for (const part of document.querySelectorAll("[data-sizes]"))
    put(part.querySelector(".cases"), "z-", "z-" + (part.dataset.sizes.split(" ").includes(chosen.size) ? chosen.size : "md"));
  for (const item of document.querySelectorAll("[data-set]"))
    item.classList.toggle("is-on", item.dataset.value === chosen[item.dataset.set]);
}

function answers() {
  const lines = [...document.querySelectorAll("[data-decision]")].map((d) => {
    const picked = d.querySelector("[data-answer].is-on");
    return d.dataset.decision + ". " + d.querySelector(".t").textContent.replace(/^\d+\. /, "") + ": " + (picked ? picked.dataset.value : "...");
  });
  document.getElementById("answers").textContent = lines.join("\n");
}

const act = {
  self: (e) => {
    const on = e.classList.toggle("is-on"), words = e.nextElementSibling;
    if (e.dataset.words && words) words.textContent = e.dataset.words.split("|")[on ? 0 : 1];
    const box = e.querySelector(".tick");
    if (box) box.classList.toggle("is-on", on);
  },
  tick: (e) => { const box = e.querySelector(".tick"); if (box) box.classList.toggle("is-on"); },
  next: (e) => {
    const all = e.closest("[data-accordion]"), own = e.parentElement, open = own.classList.contains("is-open");
    if (all) for (const other of all.querySelectorAll(".disc")) other.classList.remove("is-open");
    own.classList.toggle("is-open", !open);
  },
  one: (e) => {
    const group = e.closest("[data-group]") || e.parentElement;
    const name = e.matches(".seg, .chip") ? "is-on" : e.matches(".radio") ? "is-picked" : "is-selected";
    for (const other of group.querySelectorAll("." + name)) other.classList.remove(name);
    e.classList.add(name);
  },
};

document.addEventListener("click", (event) => {
  const e = event.target.closest(".live");
  if (!e) return;
  if (e.dataset.set) {
    chosen[e.dataset.set] = e.dataset.value;
    show();
  } else if (e.dataset.confirm) {
    const words = e.querySelector(".t"), before = words.textContent;
    if (e.classList.contains("btn-danger")) return;
    words.textContent = e.dataset.confirm;
    e.classList.replace("btn-outline", "btn-danger");
    setTimeout(() => { words.textContent = before; e.classList.replace("btn-danger", "btn-outline"); }, 3000);
  } else if (e.id === "copy-answers") {
    const picked = getSelection();
    picked.selectAllChildren(document.getElementById("answers"));
    e.querySelector(".t").textContent = document.execCommand("copy") ? "Copiato" : "Premi Ctrl+C";
  } else if (e.dataset.toggle) {
    act[e.dataset.toggle](e);
    if (e.dataset.answer) answers();
  }
});

document.addEventListener("keydown", (event) => {
  if ((event.key === "Enter" || event.key === " ") && event.target.matches(".live:not(summary)")) {
    event.preventDefault();
    event.target.click();
  }
});

if (innerWidth < 900) document.querySelector(".panel-of-controls").open = false;
show();
answers();
