#!/usr/bin/env bash

set -euo pipefail

marp --watch --html --allow-local-files \
  --output presentation.html presentation.md &
html_watcher=$!

marp --watch --html --pdf --allow-local-files \
  --output presentation.pdf presentation.md &
pdf_watcher=$!

cleanup() {
  kill "$html_watcher" "$pdf_watcher" 2>/dev/null || true
  wait "$html_watcher" "$pdf_watcher" 2>/dev/null || true
}

trap cleanup EXIT INT TERM
wait -n "$html_watcher" "$pdf_watcher"
