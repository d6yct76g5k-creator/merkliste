// Liest typische Merkmale je Kategorie aus Seitentext und strukturierten Daten.
const num = (s) => s ? s.replace(/\s/g, "") : "";

export function parseFields(info, category) {
  const t = [info.title, info.description, info.text].join("\n");
  const f = {};
  if (category === "immobilien") {
    const area = info.ldArea || (t.match(/(\d{1,4}(?:[.,]\d{1,2})?)\s*(?:m²|m2|qm|Quadratmeter)/i) || [])[1];
    if (area) f.flaeche = num(area).replace(".", ",") + " m²";
    const rooms = info.ldRooms || (t.match(/(\d{1,2}(?:[.,]5)?)\s*(?:-\s*)?(?:Zimmer|Zi\.|rooms?)\b/i) || [])[1];
    if (rooms) f.zimmer = rooms.replace(".", ",");
    const kauf = t.match(/Kaufpreis[:\s]*([\d.\s]{4,}(?:,\d{2})?)\s*€/i) || t.match(/€\s*([\d.]{5,})/) || t.match(/([\d.]{5,}(?:,\d{2})?)\s*(?:€|EUR)/);
    const miete = t.match(/(?:Kaltmiete|Miete|Gesamtmiete|Warmmiete)[:\s]*([\d.\s]{3,}(?:,\d{2})?)\s*€/i);
    if (miete) f.miete = num(miete[1]) + " €";
    else if (kauf) f.preis = num(kauf[1]) + " €";
    if (info.address) f.ort = info.address;
    else {
      const plz = t.match(/\b(\d{4,5})\s+([A-ZÄÖÜ][a-zäöüß]+(?:[- ][A-ZÄÖÜ][a-zäöüß]+)?)/);
      if (plz) f.ort = `${plz[1]} ${plz[2]}`;
    }
  }
  if (category === "schmuck") {
    const mats = ["Platin", "Gelbgold", "Weißgold", "Roségold", "Gold", "Sterling Silber", "Silber", "Edelstahl", "Titan", "Diamant", "Perle", "Saphir", "Smaragd", "Rubin"];
    const found = [];
    if (info.ldMaterial) found.push(info.ldMaterial);
    for (const m of mats) if (new RegExp(m, "i").test(t) && !found.some(x => x.toLowerCase().includes(m.toLowerCase()))) found.push(m);
    const fein = t.match(/\b(333|375|585|750|925|950)\b(?:er)?\s*(?:Gold|Silber|Platin)?/);
    if (fein) found.unshift(fein[1]);
    if (found.length) f.material = found.slice(0, 3).join(", ");
  }
  if (category === "mode" || category === "design" || category === "schmuck") {
    if (info.ldColor) f.farbe = info.ldColor;
  }
  if (category === "design") {
    const mats = ["Eiche", "Nussbaum", "Esche", "Marmor", "Travertin", "Leder", "Bouclé", "Leinen", "Samt", "Messing", "Glas", "Rattan", "Keramik"];
    const found = mats.filter(m => new RegExp(m, "i").test(t));
    if (found.length) f.material = found.slice(0, 3).join(", ");
  }
  return f;
}
