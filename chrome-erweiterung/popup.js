import { CATEGORIES } from "./categorize.js";
import { updateItem } from "./store.js";
import { chipsFor } from "./ui.js";

const $ = (id) => document.getElementById(id);
$("open").onclick = () => chrome.tabs.create({ url: "collection.html" });

const res = await chrome.runtime.sendMessage({ type: "save-active" });
if (!res?.item) {
  $("state").textContent = "Diese Seite kann nicht gespeichert werden.";
} else {
  const it = res.item;
  $("state").textContent = res.duplicate ? "✓ War schon auf deiner Merkliste" : "♥ Gemerkt!";
  $("card").hidden = false;
  if (it.image) $("img").src = it.image; else $("img").remove();
  $("title").textContent = it.title;
  $("meta").textContent = [it.brand, it.price, it.host].filter(Boolean).join(" · ");
  const renderChips = (f) => { $("chips").replaceChildren(...chipsFor(f)); };
  renderChips(it.fields);
  for (const c of CATEGORIES) $("cat").add(new Option(`${c.emoji} ${c.name}`, c.id, false, c.id === it.category));
  $("cat").onchange = async () => {
    const r = await chrome.runtime.sendMessage({ type: "recategorize", id: it.id, url: it.url, category: $("cat").value });
    renderChips(r.fields);
  };
  $("note").value = it.note || "";
  $("note").oninput = () => updateItem(it.id, { note: $("note").value });
}
