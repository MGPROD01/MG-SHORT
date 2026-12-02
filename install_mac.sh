#!/bin/bash
# MG Shorts Studio - installation sur Mac (puce Apple)
# A lancer dans le Terminal :
#   curl -fsSL https://raw.githubusercontent.com/MGPROD01/MG-SHORT/main/install_mac.sh | bash
# Installe ce qui manque (Homebrew, ffmpeg, Whisper, Python), telecharge l'outil dans ~/MG Shorts Studio,
# le modele Whisper, et cree le raccourci « MG Shorts Studio » sur le Bureau. On peut le relancer sans risque.
set -e
REPO="MGPROD01/MG-SHORT"
APP="$HOME/MG Shorts Studio"
DESK="$HOME/Desktop"
ok()   { printf "\033[32m    OK\033[0m %s\n" "$1"; }
step() { printf "\n\033[1m%s\033[0m\n" "$1"; }

step "1. Homebrew (gestionnaire de logiciels du Mac)"
if [ -x /opt/homebrew/bin/brew ]; then BREW=/opt/homebrew/bin/brew
elif [ -x /usr/local/bin/brew ]; then BREW=/usr/local/bin/brew
else
  echo "    Installation de Homebrew : tape le mot de passe du Mac puis Entree (rien ne s'affiche quand tu tapes, c'est normal)."
  sudo -v </dev/tty
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" </dev/tty
  BREW=/opt/homebrew/bin/brew; [ -x "$BREW" ] || BREW=/usr/local/bin/brew
fi
eval "$("$BREW" shellenv)"
ok "Homebrew"

step "2. ffmpeg, Whisper et Python"
for f in ffmpeg whisper-cpp python@3.12; do
  "$BREW" list --formula "$f" >/dev/null 2>&1 || "$BREW" install "$f"
done
FFMPEG="$(command -v ffmpeg)"; FFPROBE="$(command -v ffprobe)"
WHISPER="$(command -v whisper-cli || command -v whisper-cpp || true)"
PY="$("$BREW" --prefix python@3.12)/bin/python3.12"
[ -n "$WHISPER" ] || { echo "Whisper introuvable apres installation."; exit 1; }
ok "ffmpeg, Whisper ($WHISPER), Python"

step "3. MG Shorts Studio"
TMP="$(mktemp -d)"
curl -fsSL "https://codeload.github.com/$REPO/zip/refs/heads/main" -o "$TMP/app.zip"
unzip -q "$TMP/app.zip" -d "$TMP"
SRC="$(find "$TMP" -mindepth 1 -maxdepth 1 -type d | head -1)"
mkdir -p "$APP"
# les reglages, projets, musiques et modeles deja presents ne sont jamais ecrases
rsync -a --exclude "config.json" --exclude "projets/" --exclude "musiques/" --exclude "models/*.bin" "$SRC/" "$APP/"
rm -rf "$TMP"
chmod +x "$APP/lancer.command" "$APP/update.sh" "$APP/install_mac.sh" 2>/dev/null || true
mkdir -p "$APP/musiques" "$APP/sons" "$APP/projets" "$APP/models"
ok "dans $APP"

step "4. Detection des visages (Python)"
[ -x "$APP/.venv/bin/python" ] || "$PY" -m venv "$APP/.venv"
"$APP/.venv/bin/python" -m pip install -q --disable-pip-version-check --upgrade pip
"$APP/.venv/bin/python" -m pip install -q --disable-pip-version-check "numpy<3" "opencv-python-headless<5"
ok "numpy, OpenCV"

step "5. Modele Whisper (environ 550 Mo, une seule fois)"
MODEL="$APP/models/ggml-large-v3-turbo-q5_0.bin"
if [ ! -s "$MODEL" ]; then
  if [ -s "$DESK/ggml-large-v3-turbo-q5_0.bin" ]; then cp "$DESK/ggml-large-v3-turbo-q5_0.bin" "$MODEL"
  else curl -fL --progress-bar "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo-q5_0.bin" -o "$MODEL.part" && mv "$MODEL.part" "$MODEL"
  fi
fi
ok "modele"

step "6. Musiques et son du flash"
shopt -s nullglob
for m in "$DESK"/ES_*.wav "$DESK"/ES_*.mp3; do [ -e "$APP/musiques/$(basename "$m")" ] || cp "$m" "$APP/musiques/"; done
[ -e "$APP/sons/Flash_good_one.wav" ] || { [ -e "$DESK/Flash_good_one.wav" ] && cp "$DESK/Flash_good_one.wav" "$APP/sons/"; } || true
ok "$(ls "$APP/musiques" | wc -l | tr -d ' ') musique(s)"

step "7. Reglages"
"$APP/.venv/bin/python" - "$APP/config.json" "$FFMPEG" "$FFPROBE" "$WHISPER" <<'PYEOF'
import json, os, sys
path, ff, fp, wh = sys.argv[1:5]
cfg = {}
if os.path.exists(path):
    try: cfg = json.load(open(path, encoding="utf-8"))
    except Exception: cfg = {}
cfg.update({"ffmpeg": ff, "ffprobe": fp, "whisper": wh, "model": "models/ggml-large-v3-turbo-q5_0.bin"})
cfg.setdefault("port", 8765); cfg.setdefault("projects_dir", "projets")
json.dump(cfg, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
PYEOF
ok "config.json"

step "8. Raccourci sur le Bureau"
cat > "$DESK/MG Shorts Studio.command" <<EOF
#!/bin/bash
exec "$APP/lancer.command"
EOF
chmod +x "$DESK/MG Shorts Studio.command"
ok "« MG Shorts Studio » sur le Bureau"

printf "\n\033[32mC'est installe.\033[0m Double-clique sur « MG Shorts Studio » sur le Bureau pour lancer l'outil.\n"
printf "Les musiques : depose tes .wav ou .mp3 dans %s/musiques\n" "$APP"
