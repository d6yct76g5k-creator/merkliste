// Automatische Zuordnung: zuerst gelernte Domains, dann bekannte Shops, dann Stichwörter.
export const CATEGORIES = [
  { id: "mode", name: "Mode", emoji: "👗" },
  { id: "schmuck", name: "Schmuck & Uhren", emoji: "💍" },
  { id: "immobilien", name: "Immobilien", emoji: "🏡" },
  { id: "design", name: "Design & Einrichtung", emoji: "🛋️" },
  { id: "beauty", name: "Beauty", emoji: "💄" },
  { id: "marken", name: "Marken & Sonstiges", emoji: "⭐" }
];

const DOMAINS = {
  immobilien: ["immobilienscout24", "immowelt", "immonet", "willhaben.at/iad/immobilien", "kleinanzeigen.de/s-immobilien", "engelvoelkers", "sothebysrealty", "zillow", "rightmove", "idealista", "homegate", "immobilien", "realestate", "airbnb"],
  mode: ["zalando", "aboutyou", "asos", "hm.com", "zara", "mango", "net-a-porter", "mytheresa", "farfetch", "ssense", "breuninger", "cos.com", "arket", "uniqlo", "nike", "adidas", "vinted", "vestiairecollective", "matchesfashion", "luisaviaroma", "end-clothing", "peek-cloppenburg"],
  schmuck: ["pandora", "thomassabo", "swarovski", "cartier", "tiffany", "bucherer", "christ.de", "wempe", "chrono24", "rolex", "omega", "mejuri", "pdpaola", "bulgari", "vancleefarpels", "chopard", "messika"],
  design: ["ikea", "westwing", "home24", "connox", "made.com", "vitra", "hay.com", "fermliving", "bolia", "kave", "depot-online", "nordicnest", "finnishdesignshop", "architonic", "dezeen", "houzz", "pinterest", "ambientedirect", "menu.as", "audo"],
  beauty: ["douglas", "sephora", "flaconi", "notino", "lookfantastic", "rossmann", "dm.de", "niche-beauty"]
};

const KEYWORDS = {
  immobilien: ["wohnung", "haus kaufen", "miete", "mieten", "zimmer", "m²", "qm", "grundstück", "villa", "penthouse", "eigentumswohnung", "immobilie", "exposé", "expose", "apartment for sale", "real estate", "bedroom", "makler", "kaufpreis", "kaltmiete", "wohnfläche"],
  schmuck: ["ring", "kette", "halskette", "armband", "ohrringe", "ohrstecker", "anhänger", "schmuck", "uhr", "armbanduhr", "watch", "jewel", "jewelry", "jewellery", "necklace", "bracelet", "earring", "diamant", "diamond", "gold 585", "750 gold", "sterling silber", "carat", "karat"],
  mode: ["kleid", "jacke", "mantel", "hose", "jeans", "hemd", "bluse", "pullover", "sneaker", "schuhe", "stiefel", "tasche", "handtasche", "t-shirt", "rock", "anzug", "dress", "jacket", "coat", "shoes", "boots", "bag", "shirt", "sweater", "hoodie", "fashion", "mode", "größe", "kollektion", "outfit"],
  design: ["sofa", "couch", "stuhl", "sessel", "tisch", "lampe", "leuchte", "regal", "teppich", "vase", "möbel", "einrichtung", "interior", "furniture", "chair", "table", "lamp", "rug", "dekoration", "deko", "bett", "kommode", "architektur", "architecture", "wohnzimmer"],
  beauty: ["parfum", "parfüm", "eau de", "lippenstift", "serum", "creme", "make-up", "makeup", "skincare", "hautpflege", "mascara", "fragrance", "duft"]
};

export function categorize(item, learned = {}) {
  const host = (item.host || "").toLowerCase();
  const url = (item.url || "").toLowerCase();
  if (learned[host]) return learned[host];
  for (const [cat, list] of Object.entries(DOMAINS)) {
    if (list.some(d => url.includes(d))) return cat;
  }
  const head = [item.title, item.description, item.keywords, item.ogType, item.brand].join(" ").toLowerCase();
  const body = (item.text || "").slice(0, 2500).toLowerCase();
  let best = "marken", bestScore = 0;
  for (const [cat, words] of Object.entries(KEYWORDS)) {
    let s = 0;
    for (const w of words) {
      const esc = w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
      const re = w.length <= 5 ? new RegExp(`(^|[^a-zäöüß])${esc}|${esc}($|[^a-zäöüß])`) : new RegExp(esc);
      const weight = w.length > 5 ? 2 : 1;
      if (re.test(head)) s += weight * 3;
      else if (re.test(body)) s += weight;
    }
    if (s > bestScore) { best = cat; bestScore = s; }
  }
  if (bestScore < 2) best = "marken";
  return best;
}
