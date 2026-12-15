// Läuft in der besuchten Seite und liest Titel, Bild, Preis und Marke aus.
export function extractPageInfo() {
  const meta = (sel) => document.querySelector(sel)?.getAttribute("content")?.trim() || "";
  const pick = (...vals) => vals.find(v => v && v.length) || "";
  let ld = {};
  try {
    for (const s of document.querySelectorAll('script[type="application/ld+json"]')) {
      let data = JSON.parse(s.textContent);
      const arr = Array.isArray(data) ? data : (data["@graph"] || [data]);
      const prod = arr.find(d => /Product|Offer|RealEstateListing|Residence|House|Apartment/i.test([].concat(d["@type"]).join(" ")));
      if (prod) { ld = prod; break; }
    }
  } catch (e) {}
  const offer = [].concat(ld.offers || [])[0] || {};
  const ldImage = [].concat(ld.image || [])[0];
  let image = pick(meta('meta[property="og:image"]'), meta('meta[name="twitter:image"]'), typeof ldImage === "string" ? ldImage : ldImage?.url);
  if (!image) {
    const imgs = [...document.images].filter(i => i.naturalWidth >= 200 && i.naturalHeight >= 200);
    imgs.sort((a, b) => b.naturalWidth * b.naturalHeight - a.naturalWidth * a.naturalHeight);
    image = imgs[0]?.currentSrc || imgs[0]?.src || "";
  }
  try { if (image) image = new URL(image, location.href).href; } catch (e) {}
  const price = pick(
    offer.price ? `${offer.price} ${offer.priceCurrency || ""}`.trim() : "",
    meta('meta[property="product:price:amount"]') ? `${meta('meta[property="product:price:amount"]')} ${meta('meta[property="product:price:currency"]')}`.trim() : ""
  );
  const brand = pick(typeof ld.brand === "string" ? ld.brand : ld.brand?.name, meta('meta[property="product:brand"]'), meta('meta[property="og:site_name"]'));
  return {
    url: location.href,
    host: location.hostname.replace(/^www\./, ""),
    title: pick(meta('meta[property="og:title"]'), ld.name, document.title).slice(0, 200),
    description: pick(meta('meta[property="og:description"]'), meta('meta[name="description"]'), ld.description || "").slice(0, 400),
    keywords: meta('meta[name="keywords"]').slice(0, 300),
    ogType: meta('meta[property="og:type"]'),
    image, price, brand: (brand || "").slice(0, 80),
    selection: String(window.getSelection() || "").slice(0, 300),
    address: (() => {
      const a = ld.address || ld.location?.address || {};
      if (typeof a === "string") return a.slice(0, 120);
      return [a.postalCode, a.addressLocality, a.addressRegion].filter(Boolean).join(" ").slice(0, 120);
    })(),
    ldArea: ld.floorSize?.value ? String(ld.floorSize.value) : "",
    ldRooms: ld.numberOfRooms ? String(ld.numberOfRooms?.value ?? ld.numberOfRooms) : "",
    ldMaterial: typeof ld.material === "string" ? ld.material : "",
    ldColor: typeof ld.color === "string" ? ld.color : "",
    // Kurzer Textauszug nur zum Erkennen von Merkmalen, wird nicht gespeichert.
    text: (document.querySelector("main") || document.body)?.innerText?.slice(0, 6000) || ""
  };
}
