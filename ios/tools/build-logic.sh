#!/bin/sh
# Erzeugt Shared/Logic.js aus categorize.js und fields.js (ohne ES-Module, für JavaScriptCore).
set -e
DIR="$(cd "$(dirname "$0")/.." && pwd)"
{
  echo "// Automatisch erzeugt aus categorize.js und fields.js – nicht von Hand ändern."
  sed 's/^export //' "$DIR/tools/categorize.js"
  sed -e 's/^export //' -e '/^import /d' "$DIR/tools/fields.js"
  cat <<'JS'
function classify(infoJson, learnedJson) {
  var info = JSON.parse(infoJson);
  var learned = JSON.parse(learnedJson || "{}");
  var cat = categorize(info, learned);
  return JSON.stringify({ category: cat, fields: parseFields(info, cat) });
}
function fieldsFor(infoJson, cat) {
  return JSON.stringify(parseFields(JSON.parse(infoJson), cat));
}
JS
} > "$DIR/Shared/Logic.js"
