# Markdown document
# shellcheck shell=bash disable=SC2154 # create.sh sets $name
printf '# %s\n' "$name" >"$name.md"
