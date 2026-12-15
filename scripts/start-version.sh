#!/bin/bash
set -e
# Usage: after vX.Y.0 is released, move main to the next minor
# Example: ./scripts/start-version.sh v1.10.0

TAG="$1"

if [[ ! "$TAG" =~ ^v?([0-9]+)\.([0-9]+)\.0$ ]]; then
  echo "Usage: $0 <vX.Y.0>"
  echo "Example: $0 v1.10.0"
  exit 1
fi

MAJOR="${BASH_REMATCH[1]}"
MINOR="${BASH_REMATCH[2]}"
NEXT_MINOR="${MAJOR}.$((MINOR + 1)).0"
NEXT_PATCH="${MAJOR}.${MINOR}.1"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

"$SCRIPT_DIR/bump_version.sh" "${NEXT_MINOR}-dev"

FLAGS_FILE="$ROOT_DIR/pkg/harvester/config/feature-flags.js" \
KEYS="v${NEXT_PATCH} v${NEXT_MINOR}" \
node - <<'NODE_END'
const fs = require('fs');

const file = process.env.FLAGS_FILE;
let raw = fs.readFileSync(file, 'utf8');

for (const key of process.env.KEYS.split(' ')) {
  if (raw.includes(`'${ key }':`)) {
    console.log(`${ key } is already in ${ file }`);
    continue;
  }

  const updated = raw.replace(/(const FEATURE_FLAGS = \{[\s\S]*?\n)\};/, `$1  '${ key }': [],\n};`);

  if (updated === raw) {
    console.error(`FEATURE_FLAGS block not found in ${ file }`);
    process.exit(1);
  }

  raw = updated;
  console.log(`Added ${ key } to ${ file }`);
}

fs.writeFileSync(file, raw);
NODE_END
