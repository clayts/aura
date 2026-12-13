# Go module
# shellcheck shell=bash disable=SC2154 # create.sh sets $template and $name
cp -rT --no-preserve=mode "$template" .
out=$(go mod init "$name" 2>&1) || {
    echo "$out" >&2
    exit 1
}
