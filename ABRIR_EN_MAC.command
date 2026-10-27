#!/bin/zsh
set -e
cd "$(dirname "$0")"
if ! command -v xcodegen >/dev/null 2>&1; then
  echo "Falta XcodeGen. Instalalo una sola vez con: brew install xcodegen"
  echo "Necesitás una Mac con Xcode instalado."
  exit 1
fi
xcodegen generate --spec project.yml
open ChecklistKar.xcodeproj
