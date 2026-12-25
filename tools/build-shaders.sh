#!/usr/bin/env bash
# Собирает шейдеры ui/shaders/*.frag в .qsb
cd "$(dirname "$0")/../ui/shaders"
for f in *.frag; do /usr/lib/qt6/bin/qsb --qt6 -o "$f.qsb" "$f" || exit 1; done; ls *.qsb
