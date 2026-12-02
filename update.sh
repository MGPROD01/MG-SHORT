#!/bin/bash
# MG Shorts Studio (Mac) - mise a jour automatique, lancee par lancer.command avant le demarrage.
# Compare VERSION avec celui de GitHub ; si une nouvelle version existe, remplace les fichiers de l'appli.
# Ne touche jamais a config.json, projets, musiques, sons, models/*.bin, .venv.
# Pour la couper : "auto_update": false dans config.json.
REPO="MGPROD01/MG-SHORT"
APP="$(cd "$(dirname "$0")" && pwd)"
grep -q '"auto_update": *false' "$APP/config.json" 2>/dev/null && exit 0
LOCAL="$(tr -d '[:space:]' < "$APP/VERSION" 2>/dev/null)"
REMOTE="$(curl -fsSL --max-time 8 "https://raw.githubusercontent.com/$REPO/main/VERSION?t=$(date +%s)" | tr -d '[:space:]')"
if [ -z "$REMOTE" ]; then echo "Mise a jour impossible pour l'instant (pas d'internet ?). On demarre avec la version actuelle."; exit 0; fi
[ "$REMOTE" = "$LOCAL" ] && exit 0
echo "Mise a jour de MG Shorts Studio : $LOCAL -> $REMOTE ..."
TMP="$(mktemp -d)"
if curl -fsSL --max-time 120 "https://codeload.github.com/$REPO/zip/refs/heads/main" -o "$TMP/app.zip" && unzip -q "$TMP/app.zip" -d "$TMP"; then
  SRC="$(find "$TMP" -mindepth 1 -maxdepth 1 -type d | head -1)"
  # lancer.command est en cours d'execution : on ne le remplace pas
  rsync -a --exclude "config.json" --exclude "projets/" --exclude "musiques/" --exclude "sons/" \
        --exclude "models/*.bin" --exclude ".venv/" --exclude "lancer.command" "$SRC/" "$APP/"
  chmod +x "$APP/update.sh" "$APP/install_mac.sh" 2>/dev/null
  echo "    OK, version $REMOTE installee."
else
  echo "Mise a jour impossible pour l'instant. On demarre avec la version actuelle."
fi
rm -rf "$TMP"
exit 0
