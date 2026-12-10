#!/bin/bash
# TAPCODE Agents : installation (ou mise à jour) en une ligne, sur Mac. À coller dans le Terminal :
#   curl -fsSL <adresse>/install.sh | bash -s -- TC-XXXX-XXXX-XXXX-XXXX
# (la clé de licence est facultative). Rien à installer avant : ce script installe Node.js s'il manque (copie officielle de
# nodejs.org, vérifiée, rangée à part dans ~/.tapcode-agents-node, sans mot de passe), télécharge TAPCODE Agents, vérifie
# son empreinte, puis lance l'installation habituelle (installer-mac.sh). Téléchargé ainsi, rien n'est bloqué par le Mac.
# Claude Code et ChatGPT (Codex) s'installent et se connectent ensuite depuis l'appli, d'un clic.
# Tout est dans une fonction appelée à la fin : une ligne coupée en plein téléchargement ne lance rien.
tapcode_installer() {
  set -e
  umask 077
  local CLE="${1:-}"
  local URL="${TCA_URL:-https://github.com/tapcode-fr/tapcode-agents-installation/releases/latest/download}"
  local NODE_MAJ=22
  ok() { printf '\033[32m✓\033[0m %s\n' "$1"; }
  stop() { printf '\033[31m✗ %s\033[0m\n' "$1"; exit 1; }
  [ "$(uname -s)" = Darwin ] || stop "Cette ligne est pour Mac. Sur PC, colle la ligne PowerShell."
  [ "$(id -u)" != 0 ] || stop "Colle la ligne sans « sudo » devant."
  local MV; MV=$(sw_vers -productVersion | cut -d. -f1)
  [ "$MV" -ge 14 ] 2>/dev/null || stop "Il faut macOS 14 (Sonoma) ou plus récent. Ton Mac a macOS $(sw_vers -productVersion)."
  local ARCH
  case "$(uname -m)" in arm64) ARCH=arm64 ;; x86_64) ARCH=x64 ;; *) stop "Processeur non reconnu : $(uname -m)." ;; esac
  printf '\033[1mInstallation de TAPCODE Agents\033[0m\n\n'
  TCA_TMP=$(mktemp -d)
  trap 'rm -rf "$TCA_TMP"' EXIT
  local T="$TCA_TMP"

  # 1. Node.js 20 ou plus. Celui du Mac s'il est installé à un endroit stable ; sinon la copie de TAPCODE (déjà là, ou
  #    téléchargée sur nodejs.org et vérifiée avec l'empreinte publiée par nodejs.org).
  local NODE="" c
  for c in "$HOME/.tapcode-agents-node/bin/node" /opt/homebrew/bin/node /usr/local/bin/node; do
    if [ -x "$c" ] && [ "$("$c" -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)" -ge 20 ]; then NODE="$c"; break; fi
  done
  if [ -z "$NODE" ]; then
    printf '  Téléchargement de Node.js (nodejs.org)…\n'
    local D="https://nodejs.org/dist/latest-v$NODE_MAJ.x" LIGNE F
    curl -fsSL "$D/SHASUMS256.txt" -o "$T/SHASUMS256.txt" || stop "nodejs.org ne répond pas : vérifie ta connexion à Internet, puis recolle la ligne."
    LIGNE=$(grep -E "  node-v[0-9.]+-darwin-$ARCH\.tar\.gz$" "$T/SHASUMS256.txt" | head -1)
    F=${LIGNE##* }
    [ -n "$F" ] || stop "Node.js introuvable sur nodejs.org : recolle la ligne dans quelques minutes."
    curl -fL --progress-bar "$D/$F" -o "$T/$F" || stop "Le téléchargement de Node.js a échoué : vérifie ta connexion, puis recolle la ligne."
    [ "$(shasum -a 256 "$T/$F" | cut -d' ' -f1)" = "${LIGNE%% *}" ] || stop "Node.js téléchargé abîmé (empreinte différente) : recolle la ligne."
    mkdir "$T/node"
    tar -xzf "$T/$F" -C "$T/node" --strip-components 1
    [ ! -e "$HOME/.tapcode-agents-node" ] || mv "$HOME/.tapcode-agents-node" "$T/node-ancien"
    mv "$T/node" "$HOME/.tapcode-agents-node"
    NODE="$HOME/.tapcode-agents-node/bin/node"
    "$NODE" -v >/dev/null || stop "Node.js ne démarre pas sur ce Mac."
  fi
  ok "Node.js $("$NODE" -v)"

  # 2. TAPCODE Agents : dernière version, vérifiée avec son empreinte.
  printf '  Téléchargement de TAPCODE Agents…\n'
  curl -fL --progress-bar "$URL/tapcode-agents.zip" -o "$T/tapcode-agents.zip" || stop "Le téléchargement de TAPCODE Agents a échoué : vérifie ta connexion, puis recolle la ligne."
  local SUM; SUM=$(curl -fsSL "$URL/tapcode-agents.zip.sha256" | tr -d ' \r\n') || stop "Le téléchargement de TAPCODE Agents a échoué : vérifie ta connexion, puis recolle la ligne."
  [ -n "$SUM" ] && [ "$(shasum -a 256 "$T/tapcode-agents.zip" | cut -d' ' -f1)" = "$SUM" ] || stop "TAPCODE Agents téléchargé abîmé (empreinte différente) : recolle la ligne."
  ditto -x -k "$T/tapcode-agents.zip" "$T/x"
  [ -f "$T/x/tapcode-agents/installer-mac.sh" ] || stop "Le fichier téléchargé est incomplet : recolle la ligne."
  ok "TAPCODE Agents téléchargé"

  # 3. Installation habituelle (recopie dans ~/tapcode-agents, données gardées en cas de mise à jour, appli, démarrage).
  TCA_NODE="$NODE" TCA_LICENCE="$CLE" TCA_AMORCE=1 /bin/zsh "$T/x/tapcode-agents/installer-mac.sh" </dev/null
}
tapcode_installer "$@"
