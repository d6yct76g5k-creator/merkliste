import { extractPageInfo } from "./extract.js";
import { saveItem, updateItem } from "./store.js";
import { parseFields } from "./fields.js";
import { CATEGORIES } from "./categorize.js";

// Rechtsklick-Menü und Tastenkürzel gibt es nicht überall (z. B. Safari auf dem iPhone).
chrome.runtime.onInstalled.addListener(() => {
  if (!chrome.contextMenus) return;
  chrome.contextMenus.create({ id: "save", title: "Auf Merkliste speichern", contexts: ["page", "link", "image", "selection"] });
  chrome.contextMenus.create({ id: "open", title: "Meine Merkliste öffnen", contexts: ["action"] });
  for (const c of CATEGORIES) {
    chrome.contextMenus.create({ id: "save:" + c.id, parentId: "save", title: `${c.emoji} als ${c.name}`, contexts: ["page", "link", "image", "selection"] });
  }
  chrome.contextMenus.create({ id: "save:auto", parentId: "save", title: "✨ Automatisch zuordnen", contexts: ["page", "link", "image", "selection"] });
});

export async function savePage(tab, extra = {}) {
  if (!tab || !/^https?:/.test(tab.url || "")) return { item: null };
  let info;
  try {
    const [res] = await chrome.scripting.executeScript({ target: { tabId: tab.id }, func: extractPageInfo });
    info = res.result;
  } catch (e) {
    const u = new URL(tab.url);
    info = { url: tab.url, host: u.hostname.replace(/^www\./, ""), title: tab.title, image: "", description: "" };
  }
  const result = await saveItem(info, extra);
  chrome.action.setBadgeBackgroundColor({ color: result.duplicate ? "#888" : "#c2410c" });
  chrome.action.setBadgeText({ tabId: tab.id, text: result.duplicate ? "✓" : "♥" });
  setTimeout(() => chrome.action.setBadgeText({ tabId: tab.id, text: "" }), 2500);
  return result;
}

chrome.contextMenus?.onClicked.addListener(async (info, tab) => {
  if (info.menuItemId === "open") return chrome.tabs.create({ url: "collection.html" });
  if (!String(info.menuItemId).startsWith("save")) return;
  const cat = String(info.menuItemId).split(":")[1];
  const extra = {};
  if (cat && cat !== "auto") extra.category = cat;
  if (info.mediaType === "image" && info.srcUrl) extra.image = info.srcUrl;
  if (info.linkUrl) {
    const u = new URL(info.linkUrl);
    await saveItem({ url: info.linkUrl, host: u.hostname.replace(/^www\./, ""), title: info.selectionText || info.linkUrl, image: extra.image || "" }, extra);
    return;
  }
  await savePage(tab, extra);
});

chrome.commands?.onCommand.addListener(async (cmd) => {
  if (cmd !== "save-page") return;
  const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
  if (tab) await savePage(tab);
});

chrome.runtime.onMessage.addListener((msg, sender, reply) => {
  if (msg.type === "recategorize") {
    (async () => {
      const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
      let fields = {};
      try {
        const [res] = await chrome.scripting.executeScript({ target: { tabId: tab.id }, func: extractPageInfo });
        if (res.result.url === msg.url) fields = parseFields(res.result, msg.category);
      } catch (e) {}
      await updateItem(msg.id, { category: msg.category, fields });
      reply({ fields });
    })();
    return true;
  }
  if (msg.type === "save-active") {
    chrome.tabs.query({ active: true, currentWindow: true }).then(([tab]) => savePage(tab)).then(reply);
    return true;
  }
});
