import { categorize } from "./categorize.js";
import { parseFields } from "./fields.js";

export async function getAll() {
  const { items = [], learned = {} } = await chrome.storage.local.get(["items", "learned"]);
  return { items, learned };
}

export async function saveItem(info, extra = {}) {
  const { items, learned } = await getAll();
  const existing = items.find(i => i.url === info.url);
  if (existing) return { item: existing, duplicate: true };
  const { text, ldArea, ldRooms, ldMaterial, ldColor, ...clean } = info;
  const item = {
    id: crypto.randomUUID(),
    savedAt: Date.now(),
    note: "", favorite: false,
    ...clean, ...extra
  };
  if (!item.category) item.category = categorize({ ...item, text }, learned);
  item.fields = parseFields(info, item.category);
  if (!item.price) item.price = item.fields.preis || item.fields.miete || "";
  if (item.category === "immobilien" && item.brand && /immo|scout|welt|willhaben|kleinanzeigen/i.test(item.brand)) item.brand = "";
  items.unshift(item);
  await chrome.storage.local.set({ items });
  return { item, duplicate: false };
}

export async function updateItem(id, patch) {
  const { items, learned } = await getAll();
  const item = items.find(i => i.id === id);
  if (!item) return;
  Object.assign(item, patch);
  // Wenn du eine Kategorie änderst, merkt sich die App das für diese Seite (Domain).
  if (patch.category && item.host) learned[item.host] = patch.category;
  await chrome.storage.local.set({ items, learned });
}

export async function removeItem(id) {
  const { items } = await getAll();
  await chrome.storage.local.set({ items: items.filter(i => i.id !== id) });
}
