#!/usr/bin/env bash
# Called by Terraform's external data source.
# Reads JSON from stdin: { "chart", "version", "release", "namespace", "values" }
# Runs helm template and returns JSON: { "<kind>/<name>": "<yaml>" ... }
# Each key is a stable identifier derived from the document's kind and metadata.name.
set -euo pipefail

input=$(cat)
chart=$(echo "$input"     | python3 -c "import sys,json; print(json.load(sys.stdin)['chart'])")
version=$(echo "$input"   | python3 -c "import sys,json; print(json.load(sys.stdin)['version'])")
release=$(echo "$input"   | python3 -c "import sys,json; print(json.load(sys.stdin)['release'])")
namespace=$(echo "$input" | python3 -c "import sys,json; print(json.load(sys.stdin)['namespace'])")
values=$(echo "$input"    | python3 -c "import sys,json; print(json.load(sys.stdin)['values'])")

helm_args=(
  "template" "$release" "$chart"
  "--version"   "$version"
  "--namespace" "$namespace"
)

if [ -n "$values" ]; then
  helm_args+=("--values" "$values")
fi

HELM=${HELM_BIN:-helm}
rendered=$("$HELM" "${helm_args[@]}")

# Split documents and emit JSON.
python3 - "$rendered" <<'PYEOF'
import sys, json, re

raw = sys.argv[1]
docs = {}

for doc in raw.split("\n---"):
    doc = doc.strip()
    if not doc:
        continue
    kind  = re.search(r"^kind:\s*(\S+)",  doc, re.MULTILINE)
    name  = re.search(r"^\s+name:\s*(\S+)", doc, re.MULTILINE)
    if not kind or not name:
        continue
    key = f"{kind.group(1)}/{name.group(1)}"
    # Deduplicate keys if the same kind/name appears more than once.
    i = 1
    base = key
    while key in docs:
        key = f"{base}-{i}"
        i += 1
    docs[key] = doc

print(json.dumps(docs))
PYEOF
