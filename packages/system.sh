usage() {
    cat <<USAGE
Usage: system <command> [--boot]

Commands:
  sync     Build the system in $NH_FLAKE as it is and switch to it
  update   Pull $NH_FLAKE, update its inputs, commit flake.lock, then
           switch; does nothing if neither brings in any changes. Lists
           any workarounds that nixpkgs no longer needs
  clean    Delete old generations, collect garbage, optimise the store and
           prune old boot entries

Options:
  --boot   (sync, update) Use the new system from the next boot instead
           of switching now
USAGE
}

cmd=${1:-}
mode=switch
if [[ $# -eq 2 && $2 == --boot && $cmd != clean ]]; then
    mode=boot
elif [[ $# -gt 1 ]]; then
    usage >&2
    exit 1
fi
cd "$NH_FLAKE" || exit

rebuild() {
    nh os "$mode" . -- --quiet
}

# Pull and report whether that brought in any new commits. The explicit exit
# is needed because errexit is ignored when this is the condition of an if
pull() {
    local before
    before=$(git rev-parse HEAD)
    git pull --ff-only || exit
    [[ $(git rev-parse HEAD) != "$before" ]]
}

# List the packages in workarounds.nix that the cache has as they are in the
# locked nixpkgs. They build without their workarounds, so those can go
check_workarounds() {
    local workarounds name path removable=()
    if ! workarounds=$(nix eval --json .#workarounds | jq -r 'to_entries[] | "\(.key) \(.value)"') ||
        ! curl -sSf --max-time 10 -o /dev/null https://cache.nixos.org/nix-cache-info; then
        echo "Couldn't check whether any workarounds can be removed" >&2
        return
    fi
    while read -r name path; do
        path=${path#/nix/store/}
        if [[ -n $path ]] && curl -sfI --max-time 10 -o /dev/null "https://cache.nixos.org/${path%%-*}.narinfo"; then
            removable+=("$name")
        fi
    done <<<"$workarounds"
    if [[ ${#removable[@]} -gt 0 ]]; then
        echo "Workarounds no longer needed, which can be removed from $NH_FLAKE/workarounds.nix:"
        printf '  %s\n' "${removable[@]}"
    fi
}

case "$cmd" in
    sync)
        rebuild
        ;;
    update)
        # The update commits flake.lock on top of whatever is checked out, so
        # the build must match HEAD apart from flake.lock, which is committed
        if [[ -n $(git status --porcelain -- . ':!flake.lock') ]]; then
            echo "$NH_FLAKE has uncommitted changes, commit or stash them first" >&2
            exit 1
        fi
        pulled=false
        pull && pulled=true
        nix flake update
        # Last, so the build's output doesn't bury it, and even if that fails,
        # as an outdated workaround can be why
        trap check_workarounds EXIT
        if ! $pulled && git diff --quiet -- flake.lock; then
            echo "Already up to date, nothing to build"
            exit 0
        fi
        # Commit the new lock before building, so it is kept even if the
        # build fails. Once the build succeeds, amend the commit with a
        # summary of its package changes: dix's blank line separated
        # CHANGED, ADDED and REMOVED blocks, without its header and closure
        # stats
        committed=false
        if ! git diff --quiet -- flake.lock; then
            git commit --quiet --message 'Update flake.lock' -- flake.lock
            committed=true
        fi
        old_system=$(readlink -f /nix/var/nix/profiles/system)
        rebuild
        if $committed; then
            diff=$(dix --color never diff "$old_system" "$(readlink -f /nix/var/nix/profiles/system)" |
                awk -v RS= -v ORS='\n\n' '/^(CHANGED|ADDED|REMOVED) /')
            printf 'Update flake.lock\n\n%s\n' "$diff" | git commit --quiet --amend --file -
        fi
        ;;
    clean)
        nh clean all --optimise
        # Reinstall the bootloader so entries for deleted generations are removed
        sudo /nix/var/nix/profiles/system/bin/switch-to-configuration boot
        ;;
    -h | --help)
        usage
        ;;
    *)
        [[ -z $cmd ]] || echo "Unknown command: $cmd" >&2
        usage >&2
        exit 1
        ;;
esac
