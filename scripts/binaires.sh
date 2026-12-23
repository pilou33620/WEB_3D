#!/bin/sh
# Met les executables de WEB_3D dans bin/ (a inclure par « . ./binaires.sh » depuis la racine).
# Avec cargo sur le poste : compiles ici, toujours a jour avec les sources.
# Sinon : telecharges depuis GitHub (publication « binaires », compilee par la CI a chaque
# envoi sur main), une fois par version : bin/commit dit de quelle version ils viennent.
DEPOT_BINAIRES="https://github.com/pilou33620/WEB_3D/releases/download/binaires"

# L'archive telechargee doit avoir l'empreinte SHA-256 publiee avec elle : tronquee ou alteree en
# route, elle est refusee. (L'empreinte vient du meme depot : elle ne protege pas d'un compte vole.)
empreinte_juste() {
  if command -v sha256sum >/dev/null 2>&1; then recu=$(sha256sum bin/.archive); else recu=$(shasum -a 256 bin/.archive); fi
  [ -n "$recu" ] && [ "${recu%% *}" = "$(cat bin/.empreinte)" ] && return 0
  echo "  [!] Empreinte de l'archive incorrecte : archive refusee."
  return 1
}

obtenir_binaires() {
  # archive de production (publication « binaires », sans les sources) : son executable est deja la
  if [ ! -f Cargo.toml ] && [ -x bin/web_3d ]; then return 0; fi
  mkdir -p bin
  if command -v cargo >/dev/null 2>&1; then
    cargo build --release --bins || return 1
    for f in target/release/*; do
      if [ -f "$f" ] && [ -x "$f" ]; then
        # copie puis renommage : un executable en cours d'usage ne se reecrit pas
        cp "$f" "bin/.neuf" && mv -f "bin/.neuf" "bin/$(basename "$f")" || return 1
      fi
    done
    return 0
  fi
  # exécutable de cette version, ou plus récent qu'elle : rien à télécharger tant que « Mettre à jour » n'a pas été cliqué
  if [ -x bin/web_3d ] && git merge-base --is-ancestor HEAD "$(cat bin/commit 2>/dev/null)" 2>/dev/null; then
    return 0
  fi
  case "$(uname -s)" in Linux) os=linux ;; Darwin) os=macos ;; *) os=inconnu ;; esac
  case "$(uname -m)" in x86_64|amd64) cpu=x86_64 ;; aarch64|arm64) cpu=aarch64 ;; *) cpu=inconnu ;; esac
  echo "  Telechargement des executables WEB_3D ($os-$cpu)..."
  archive="web_3d-$os-$cpu.tar.gz"
  if curl -fsSL -o bin/.archive "$DEPOT_BINAIRES/$archive" \
     && curl -fsSL -o bin/.empreinte "$DEPOT_BINAIRES/$archive.sha256" \
     && empreinte_juste && tar -xzf bin/.archive -C bin; then
    rm -f bin/.archive bin/.empreinte
    return 0
  fi
  rm -f bin/.archive bin/.empreinte
  if [ -x bin/web_3d ]; then
    echo "  [!] Telechargement impossible : on garde les executables deja presents."
    return 0
  fi
  echo "[X] Pas d'executable pour ce poste ($os-$cpu) et telechargement impossible."
  echo "    Installer Rust (https://rustup.rs) puis relancer : ils seront compiles ici."
  return 1
}
