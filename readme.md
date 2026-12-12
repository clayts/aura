# Aura

NixOS configuration for `aura`

## Install

From a NixOS installer, run
`nix run --experimental-features "nix-command flakes" github:clayts/aura#install`,
which runs `install.sh`. This erases the disk declared in `os/hardware.nix`.
