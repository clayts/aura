: "${languages:?}" # Set by runtimeEnv in packages/default.nix
: "${lock:?}" # Set by runtimeEnv in packages/default.nix

# Each language is a folder in $languages. The new project's folder gets the
# files in common, then those in the language's template folder, replacing any
# of common's with the same name; then the language's init.sh, whose first
# line is a comment describing it, finishes it off, given the project's name
# as $name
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

mkdir "$name"
cd "$name" || exit
cp -rT --no-preserve=mode "$languages/common" .
cp -rT --no-preserve=mode "$languages/$language/template" .
# shellcheck source=/dev/null
source "$languages/$language/init.sh"
cp --no-preserve=mode "$lock" flake.lock
git init -q
git add -A
direnv allow
echo "Created $name"
