# Rust library crate
# shellcheck shell=bash disable=SC2154 # create.sh sets $template and $name
cp -rT --no-preserve=mode "$template" .
cargo init -q --vcs none --lib
