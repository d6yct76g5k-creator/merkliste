import { CATEGORIES } from "./categorize.js";
import { getAll, updateItem, removeItem } from "./store.js";
import { chipsFor, FIELD_LABELS } from "./ui.js";

const $ = (id) => document.getElementById(id);
const el = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e; };
const state = { cat: "alle", brand: null, q: "", fav: false, view: "grid" };
let items = [];

const brandOf = (i) => i.brand || i.host;
const catName = (id) => CATEGORIES.find(c => c.id === id);

async function load() { ({ items } = await getAll()); render(); }
chrome.storage.onChanged.addListener(load);

function filtered() {
  const q = state.q.toLowerCase();
  return items.filter(i =>
    (state.cat === "alle" || i.category === state.cat) &&
    (!state.brand || brandOf(i) === state.brand) &&
    (!state.fav || i.favorite) &&
    (!q || [i.title, i.brand, i.host, i.note, i.price, ...Object.values(i.fields || {})].join(" ").toLowerCase().includes(q)));
}

function navButton(label, count, active, onclick) {
  const b = el("button", active ? "nav on" : "nav");
  b.append(el("span", null, label), el("span", "count", count));
  b.onclick = onclick;
  return b;
}

function render() {
  const cats = [navButton("✨ Alles", items.length, state.cat === "alle" && !state.brand, () => { state.cat = "alle"; state.brand = null; render(); })];
  for (const c of CATEGORIES) {
    const n = items.filter(i => i.category === c.id).length;
    cats.push(navButton(`${c.emoji} ${c.name}`, n, state.cat === c.id && !state.brand, () => { state.cat = c.id; state.brand = null; render(); }));
  }
  $("cats").replaceChildren(...cats);

  const counts = {};
  for (const i of items) if (state.cat === "alle" || i.category === state.cat) counts[brandOf(i)] = (counts[brandOf(i)] || 0) + 1;
  const brands = Object.entries(counts).sort((a, b) => b[1] - a[1]).slice(0, 40);
  $("brands").replaceChildren(...brands.map(([b, n]) => navButton(b, n, state.brand === b, () => { state.brand = state.brand === b ? null : b; render(); })));

  const list = filtered();
  const c = catName(state.cat);
  $("heading").textContent = (state.brand ? state.brand : c ? `${c.emoji} ${c.name}` : "Alles") + ` · ${list.length}`;
  $("empty").hidden = items.length > 0;
  $("grid").hidden = state.view !== "grid";
  $("table").hidden = state.view !== "table";
  $("vgrid").className = state.view === "grid" ? "on" : "";
  $("vtable").className = state.view === "table" ? "on" : "";
  if (state.view === "grid") renderGrid(list); else renderTable(list);
}

function renderGrid(list) {
  $("grid").replaceChildren(...list.map(i => {
    const card = el("article", "card");
    const a = el("a", "thumb"); a.href = i.url; a.target = "_blank";
    if (i.image) { const img = el("img"); img.src = i.image; img.loading = "lazy"; img.onerror = () => img.remove(); a.append(img); }
    else a.append(el("span", "ph", catName(i.category)?.emoji || "⭐"));
    const fav = el("button", "fav" + (i.favorite ? " on" : ""), i.favorite ? "♥" : "♡");
    fav.title = "Favorit"; fav.onclick = () => updateItem(i.id, { favorite: !i.favorite });
    const body = el("div", "body");
    const t = el("a", "title", i.title); t.href = i.url; t.target = "_blank";
    body.append(t, el("div", "muted small", [i.brand, i.price, i.host].filter(Boolean).join(" · ")));
    const chips = el("div", "chips"); chips.append(...chipsFor(i.fields)); body.append(chips);
    if (i.note) body.append(el("div", "note", i.note));
    const row = el("div", "row");
    const sel = el("select");
    for (const c of CATEGORIES) sel.add(new Option(`${c.emoji} ${c.name}`, c.id, false, c.id === i.category));
    sel.onchange = () => updateItem(i.id, { category: sel.value });
    const note = el("button", "ghost", "Notiz");
    note.onclick = () => { const v = prompt("Notiz", i.note || ""); if (v !== null) updateItem(i.id, { note: v }); };
    const del = el("button", "ghost", "Löschen");
    del.onclick = () => { if (confirm("Eintrag löschen?")) removeItem(i.id); };
    row.append(sel, note, del);
    body.append(row, el("div", "muted tiny", new Date(i.savedAt).toLocaleDateString("de-DE")));
    card.append(a, fav, body);
    return card;
  }));
}

function renderTable(list) {
  const keys = [...new Set(list.flatMap(i => Object.keys(i.fields || {})))].filter(k => k !== "preis");
  const tbl = el("table");
  const head = el("tr");
  for (const h of ["", "Titel", "Marke / Seite", "Preis", ...keys.map(k => FIELD_LABELS[k] || k), "Notiz"]) head.append(el("th", null, h));
  tbl.append(head);
  for (const i of list) {
    const tr = el("tr");
    const td0 = el("td"); if (i.image) { const img = el("img", "mini"); img.src = i.image; td0.append(img); }
    const td1 = el("td"); const a = el("a", null, i.title); a.href = i.url; a.target = "_blank"; td1.append(a);
    tr.append(td0, td1, el("td", null, brandOf(i)), el("td", null, i.price || ""), ...keys.map(k => el("td", null, i.fields?.[k] || "")), el("td", null, i.note || ""));
    tbl.append(tr);
  }
  $("table").replaceChildren(tbl);
}

$("q").oninput = (e) => { state.q = e.target.value; render(); };
$("fav").onchange = (e) => { state.fav = e.target.checked; render(); };
$("vgrid").onclick = () => { state.view = "grid"; render(); };
$("vtable").onclick = () => { state.view = "table"; render(); };
$("export").onclick = async () => {
  const data = await chrome.storage.local.get(["items", "learned"]);
  const a = el("a"); a.href = URL.createObjectURL(new Blob([JSON.stringify(data, null, 2)], { type: "application/json" }));
  a.download = `merkliste-${new Date().toISOString().slice(0, 10)}.json`; a.click();
};
$("import").onchange = async (e) => {
  const data = JSON.parse(await e.target.files[0].text());
  const cur = await getAll();
  const urls = new Set(cur.items.map(i => i.url));
  const merged = [...cur.items, ...(data.items || []).filter(i => !urls.has(i.url))].sort((a, b) => b.savedAt - a.savedAt);
  await chrome.storage.local.set({ items: merged, learned: { ...(data.learned || {}), ...cur.learned } });
};
load();
