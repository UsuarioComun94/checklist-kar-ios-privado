#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$(realpath -- "$0")")"

for bin in git gh python3; do
  if ! command -v "$bin" >/dev/null 2>&1; then
    echo "Falta instalar: $bin" >&2
    exit 1
  fi
done

python3 COMPROBAR_CODIGO.py

python3 - <<'PY_CHECK'
import pathlib, re, sys
paths = pathlib.Path('Sources').rglob('*.swift')
exposiciones = [str(p) for p in paths if re.search(r'[?&]k=[a-fA-F0-9]{32,}', p.read_text('utf-8'))]
if exposiciones:
    sys.exit('ALERTA: hay claves personales en: ' + ', '.join(exposiciones))
PY_CHECK

if ! gh auth status >/dev/null 2>&1; then
  echo 'Autenticá GitHub (se abrirá el navegador):'
  gh auth login --hostname github.com --git-protocol https --web
fi

if [[ ! -d .git ]]; then
  git init -b main
fi

if ! git config user.name >/dev/null; then
  git config user.name "$(gh api user --jq '.login')"
fi
if ! git config user.email >/dev/null; then
  LOGIN="$(gh api user --jq '.login')"
  ID="$(gh api user --jq '.id')"
  git config user.email "${ID}+${LOGIN}@users.noreply.github.com"
fi

git add -A
if ! git diff --cached --quiet; then
  git commit -m 'Proyecto privado Checklist Kar iOS y compilacion en Mac cloud'
fi

REPO_NAME="${1:-checklist-kar-ios-privado}"
if git remote get-url origin >/dev/null 2>&1; then
  echo 'Ya existe remote origin. Subiendo cambios a la rama actual.'
  git push -u origin "$(git branch --show-current)"
else
  gh repo create "$REPO_NAME" --private --source=. --remote=origin --push
fi

URL="$(gh repo view --json url --jq '.url')"
printf '\nRepositorio privado: %s\n' "$URL"
printf 'Abrí %s/actions y ejecutá el flujo "Compilar IPA para Karla" con Run workflow.\n' "$URL"
printf 'Después descargá el artifact ChecklistKar-IPA-para-firmar.\n'
RESULTADO="Repositorio privado: $URL | Actions: $URL/actions"
if command -v wl-copy >/dev/null 2>&1; then
  printf '%s' "$RESULTADO" | wl-copy
elif command -v xclip >/dev/null 2>&1; then
  printf '%s' "$RESULTADO" | xclip -selection clipboard
fi
