: "${languages:?}" # Set by runtimeEnv in home/packages/default.nix
: "${lock:?}" # Set by runtimeEnv in home/packages/default.nix

# Each language is a folder in $languages: its init.sh, whose first line is a
# comment describing it, fills the new project's folder, from its template
# folder, given as $template, and the project's name, as $name
usage() {
    cat <<EOF
Usage: ${0##*/} <language> <name>

Create a project in ./<name>, with git and direnv set up.

Languages:
EOF
    for init in "$languages"/*/init.sh; do
        language=${init%/init.sh}
        language=${language##*/}
        description=$(head -n 1 "$init")
        printf '  %-10s%s\n' "$language" "${description#\# }"
    done
    cat <<EOF

Options:
  -h, --help  Show help
EOF
}

case "${1:-}" in
    -h | --help)
        usage
        exit
        ;;
esac
if [[ $# -ne 2 ]]; then
    usage >&2
    exit 1
fi
language=$1
name=$2
if [[ $language == */* || ! -f $languages/$language/init.sh ]]; then
    usage >&2
    exit 1
fi
if [[ -e $name ]]; then
    echo "$name already exists" >&2
    exit 1
fi

# shellcheck disable=SC2034 # Used by init.sh
template=$languages/$language/template
mkdir "$name"
cd "$name" || exit
# shellcheck source=/dev/null
source "$languages/$language/init.sh"
cp --no-preserve=mode "$lock" flake.lock
git init -q
git add -A
direnv allow
echo "Created $name"
