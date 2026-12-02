#!/bin/bash
# MG Shorts Studio (Mac) : mise a jour depuis GitHub puis demarrage. Garder cette fenetre ouverte pendant le travail.
cd "$(dirname "$0")"
for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do [ -x "$b" ] && eval "$("$b" shellenv)" && break; done
[ -f update.sh ] && bash update.sh
PY=".venv/bin/python"; [ -x "$PY" ] || PY="python3"
"$PY" server.py --open
echo; read -n 1 -s -r -p "Appuie sur une touche pour fermer."
