export const FIELD_LABELS = { preis: "Kaufpreis", miete: "Miete", flaeche: "Fläche", zimmer: "Zimmer", ort: "Ort", material: "Material", farbe: "Farbe" };
export function chipsFor(fields = {}) {
  return Object.entries(fields).map(([k, v]) => {
    const s = document.createElement("span");
    s.className = "chip";
    s.textContent = `${FIELD_LABELS[k] || k}: ${v}`;
    return s;
  });
}
