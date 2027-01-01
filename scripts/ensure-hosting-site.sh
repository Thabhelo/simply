#!/usr/bin/env bash
# New Firebase projects no longer automatically provision Hosting sites.
# Inherit the same credentials as the deploy command; never treat lookup errors
# as proof that a site is missing.
set -euo pipefail

PROJECT_ID="${1:?Usage: ensure-hosting-site.sh PROJECT_ID}"
SITE_ID="${FIREBASE_HOSTING_SITE_ID:-$PROJECT_ID}"

SITES_JSON="$(npx -y firebase-tools@latest hosting:sites:list \
  --project "$PROJECT_ID" --non-interactive --json)"
DEFAULT_SITE="$(printf '%s' "$SITES_JSON" | node --input-type=commonjs -e '
  const fs = require("node:fs");
  const response = JSON.parse(fs.readFileSync(0, "utf8"));
  if (response.status !== "success" || !Array.isArray(response.result?.sites)) {
    throw new Error("Unable to verify Firebase Hosting sites; stopping deployment.");
  }
  const site = response.result.sites.find(site => site.type === "DEFAULT_SITE");
  if (site) {
    if (typeof site.name !== "string" || !site.name) throw new Error("Invalid Hosting site response");
    process.stdout.write(site.name);
  }
')"

if [[ -n "$DEFAULT_SITE" ]]; then
  echo "Firebase Hosting site already exists: $DEFAULT_SITE"
else
  echo "Creating default Firebase Hosting site: $SITE_ID"
  # If the project ID is reserved as a subdomain, rerun with a globally unique
  # FIREBASE_HOSTING_SITE_ID. Do not suppress permission or creation failures.
  npx -y firebase-tools@latest hosting:sites:create "$SITE_ID" \
    --project "$PROJECT_ID" --non-interactive
fi
