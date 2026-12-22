import { CATEGORIES, categorize } from "./categorize.js";
import { parseFields } from "./fields.js";

const KEY = "merkliste.v1";
const LABELS = { preis: "Kaufpreis", miete: "Miete", flaeche: "Fläche", zimmer: "Zimmer", ort: "Ort", material: "Material", farbe: "Farbe" };
const $ = (id) => document.getElementById(id);
const esc = (s) => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const state = { cat: "alle", brand: null, q: "", fav: false };

function load() { try { return JSON.parse(localStorage.getItem(KEY)) || { items: [], learned: {} }; } catch { return { items: [], learned: {} }; } }
function persist() { localStorage.setItem(KEY, JSON.stringify(db)); }
let db = load();
const catOf = (id) => CATEGORIES.find(c => c.id === id) || CATEGORIES.at(-1);
const brandOf = (i) => i.brand || i.host;

function add(info) {
  if (!info?.url) return null;
  const dup = db.items.find(i => i.url === info.url);
  if (dup) return { item: dup, duplicate: true };
  let host = info.host;
  try { host = host || new URL(info.url).hostname.replace(/^www\./, ""); } catch { return null; }
  const { text, ...clean } = info;
  const item = { id: crypto.randomUUID?.() || String(Date.now()) + Math.random(), savedAt: Date.now(), note: "", favorite: false, title: info.url, ...clean, host };
  item.category = categorize({ ...item, text }, db.learned);
  item.fields = parseFields({ ...info, text }, item.category);
  if (item.category === "immobilien" && /immo|scout|welt|willhaben|kleinanzeigen/i.test(item.brand || "")) item.brand = "";
  if (!item.price) item.price = item.fields.preis || item.fields.miete || "";
  db.items.unshift(item); persist();
  return { item, duplicate: false };
}

// Eingang vom Kurzbefehl / Lesezeichen: ?add=<JSON> oder ?u=<Link>
function readIncoming() {
  const p = new URLSearchParams(location.search);
  let info = null;
  try { if (p.get("add")) info = JSON.parse(p.get("add")); } catch {}
  if (!info && p.get("u")) {
    const raw = p.get("u");
    const m = raw.match(/https?:\/\/\S+/);
    if (m) {
      const rest = (p.get("t") || raw.replace(m[0], "")).trim();
      let slug = "";
      try { const u = new URL(m[0]); slug = decodeURIComponent(u.pathname.split("/").filter(Boolean).pop() || u.hostname).replace(/\.[a-z]{2,5}$/i, "").replace(/[-_+]+/g, " ").replace(/\b\d{5,}\b/g, "").replace(/\s\d{1,4}$/, "").trim(); } catch {}
      const title = rest.length > 15 ? rest : (slug.length > 3 && !/^[\w]{20,}$/.test(slug) ? slug[0].toUpperCase() + slug.slice(1) : `Seite auf ${(m[0].match(/\/\/(?:www\.)?([^/]+)/) || [])[1] || "Link"}`);
      info = { url: m[0], title: title.slice(0, 200), description: rest.slice(0, 300) };
    }
  }
  if (p.toString()) history.replaceState(null, "", location.pathname);
  if (info) { const r = add(info); if (r) toast(r.duplicate ? "✓ War schon gemerkt" : `♥ Gemerkt unter ${catOf(r.item.category).name}`); }
}

function toast(msg) { const t = $("toast"); t.textContent = msg; t.hidden = false; clearTimeout(toast.t); toast.t = setTimeout(() => t.hidden = true, 2600); }

function filtered() {
  const q = state.q.toLowerCase();
  return db.items.filter(i => (state.cat === "alle" || i.category === state.cat) && (!state.brand || brandOf(i) === state.brand) && (!state.fav || i.favorite) &&
    (!q || [i.title, i.brand, i.host, i.note, i.price, ...Object.values(i.fields || {})].join(" ").toLowerCase().includes(q)));
}

function chips(f = {}) { return Object.entries(f).filter(([k]) => k !== "preis" && k !== "miete").map(([k, v]) => `<span class="chip">${esc(LABELS[k] || k)}: ${esc(v)}</span>`).join(""); }

function render() {
  const empty = db.items.length === 0;
  $("empty").hidden = !empty;
  $("content").hidden = empty;
  if (empty) return;
  const used = CATEGORIES.filter(c => db.items.some(i => i.category === c.id));
  const tile = (id, name, items) => {
    const cover = items.find(i => i.image) || items[0];
    const img = cover?.image ? `<img src="${esc(cover.image)}" alt="" loading="lazy" referrerpolicy="no-referrer" onerror="this.remove()">` : "";
    return `<button class="tile ${state.cat === id && !state.brand ? "on" : ""}" data-cat="${id}">${img}<span class="ph">${id === "alle" ? "✨" : catOf(id).emoji}</span><span class="cap"><b>${esc(name)}</b>${items.length}</span></button>`;
  };
  $("tiles").innerHTML = tile("alle", "Alles", db.items) + used.map(c => tile(c.id, c.name, db.items.filter(i => i.category === c.id))).join("");
  const list = filtered();
  $("heading").textContent = state.brand || (state.cat === "alle" ? (state.fav ? "Favoriten" : "Zuletzt gemerkt") : catOf(state.cat).name);
  $("sub").innerHTML = state.brand || state.fav ? `<button id="clearBrand" class="link">× Filter zurücksetzen</button>` : "";
  $("grid").innerHTML = list.map(i => {
    const facts = [i.fields?.flaeche, i.fields?.zimmer && i.fields.zimmer + " Zi.", i.fields?.ort?.replace(/^\d{4,5} /, ""), i.fields?.material].filter(Boolean).join(" · ");
    return `<article class="card" data-id="${esc(i.id)}" tabindex="0">
      <div class="thumb">${i.image ? `<img src="${esc(i.image)}" loading="lazy" referrerpolicy="no-referrer" alt="" onerror="this.remove()">` : ""}<span class="ph">${catOf(i.category).emoji}</span>${i.favorite ? '<span class="heart">♥</span>' : ""}</div>
      <div class="body"><div class="title">${esc(i.title)}</div>
      <div class="price">${esc(i.price || brandOf(i))}</div>
      <div class="meta">${esc(facts || (i.price ? brandOf(i) : "")) || "&nbsp;"}</div></div>
    </article>`;
  }).join("") || '<p class="muted">Nichts gefunden.</p>';
  const counts = {};
  for (const i of db.items) counts[brandOf(i)] = (counts[brandOf(i)] || 0) + 1;
  $("brands").innerHTML = Object.entries(counts).sort((a, b) => b[1] - a[1]).slice(0, 40).map(([b, n]) => `<button data-brand="${esc(b)}" class="${state.brand === b ? "on" : ""}">${esc(b)} <span>${n}</span></button>`).join("");
}

function openDetail(id) {
  const i = db.items.find(x => x.id === id); if (!i) return;
  const d = $("detail");
  d.innerHTML = `
    ${i.image ? `<img class="hero" src="${esc(i.image)}" referrerpolicy="no-referrer" alt="" onerror="this.remove()">` : ""}
    <h2>${esc(i.title)}</h2>
    <p class="meta-line">${esc([i.price, i.brand, i.host].filter(Boolean).join(" · "))}</p>
    <dl>${Object.entries(i.fields || {}).filter(([k]) => k !== "preis" && k !== "miete").map(([k, v]) => `<div><dt>${esc(LABELS[k] || k)}</dt><dd>${esc(v)}</dd></div>`).join("")}</dl>
    <a class="btn primary block" href="${esc(i.url)}" target="_blank" rel="noopener">Seite öffnen</a>
    <label>Kategorie<select id="dCat">${CATEGORIES.map(c => `<option value="${c.id}" ${c.id === i.category ? "selected" : ""}>${c.emoji} ${esc(c.name)}</option>`).join("")}</select></label>
    <label>Notiz<textarea id="dNote" rows="3">${esc(i.note)}</textarea></label>
    <div class="btnrow"><button id="dFav">${i.favorite ? "♥ Favorit" : "♡ Als Favorit"}</button><button id="dDel" class="danger">Löschen</button></div>
    <p class="muted small">Gemerkt am ${new Date(i.savedAt).toLocaleDateString("de-DE")}</p>
    <button id="dClose" class="primary block">Fertig</button>`;
  d.showModal();
  $("dCat").onchange = (e) => { i.category = e.target.value; db.learned[i.host] = i.category; persist(); render(); };
  $("dNote").oninput = (e) => { i.note = e.target.value; persist(); };
  $("dFav").onclick = () => { i.favorite = !i.favorite; persist(); render(); openDetail(id); };
  $("dDel").onclick = (e) => {
    if (e.target.dataset.sure) { db.items = db.items.filter(x => x.id !== id); persist(); d.close(); render(); toast("Gelöscht"); }
    else { e.target.dataset.sure = "1"; e.target.textContent = "Wirklich löschen?"; }
  };
  $("dClose").onclick = () => d.close();
}

document.addEventListener("click", (e) => {
  const c = e.target.closest("[data-cat]"); if (c) { state.cat = state.cat === c.dataset.cat ? "alle" : c.dataset.cat; state.brand = null; render(); return; }
  const b = e.target.closest("[data-brand]"); if (b) { state.brand = b.dataset.brand; state.cat = "alle"; $("menu").close(); render(); return; }
  if (e.target.id === "clearBrand") { state.brand = null; state.fav = false; $("fav").checked = false; render(); return; }
  const card = e.target.closest(".card"); if (card) openDetail(card.dataset.id);
});
$("q").oninput = (e) => { state.q = e.target.value; render(); };
$("menuBtn").onclick = () => { render(); $("menu").showModal(); };
$("closeMenu").onclick = () => $("menu").close();
$("fav").onchange = (e) => { state.fav = e.target.checked; render(); };
function addLink(text) {
  const m = String(text || "").match(/https?:\/\/\S+/);
  if (!m) { toast("Kein Link gefunden"); return; }
  const p = new URLSearchParams({ u: text });
  history.replaceState(null, "", "?" + p); readIncoming(); render();
}
$("addForm").onsubmit = (e) => { e.preventDefault(); const f = e.target; addLink(new FormData(f).get("u")); f.reset(); };
$("pasteBtn").onclick = async () => {
  try { addLink(await navigator.clipboard.readText()); }
  catch { $("addForm").u.focus(); toast("Link ins Feld einfügen und „Merken“ tippen"); }
};
$("export").onclick = () => {
  const a = document.createElement("a");
  a.href = URL.createObjectURL(new Blob([JSON.stringify(db, null, 1)], { type: "application/json" }));
  const d = new Date(); a.download = `merkliste-${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}.json`; a.click();
};
$("import").onchange = async (e) => {
  try {
    const data = JSON.parse(await e.target.files[0].text());
    const urls = new Set(db.items.map(i => i.url));
    db.items = [...db.items, ...(data.items || []).filter(i => i.url && !urls.has(i.url))].sort((a, b) => b.savedAt - a.savedAt);
    db.learned = { ...(data.learned || {}), ...db.learned }; persist(); render(); toast("Wiederhergestellt");
  } catch { toast("Datei konnte nicht gelesen werden"); }
};
window.addEventListener("storage", () => { db = load(); render(); });
readIncoming();
render();
if ("serviceWorker" in navigator) navigator.serviceWorker.register("sw.js").catch(() => {});
