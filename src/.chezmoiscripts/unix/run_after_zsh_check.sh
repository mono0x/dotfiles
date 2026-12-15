#!/bin/sh
set -eu
for file in \
  "$HOME"/.config/zsh/.zshrc \
  "$HOME"/.config/zsh/zshrc.d/* \
  "$HOME"/.config/zsh/zshrc.defer.d/* \
  "$HOME"/.config/zsh/.zprofile \
  "$HOME"/.config/zsh/.zshenv \
  "$HOME"/.zshenv; do
  # `zsh --no-exec` only accepts single file
  zsh --no-exec "$file"
done
