# Go module
# shellcheck shell=bash disable=SC2154 # create.sh sets $name
out=$(go mod init "$name" 2>&1) || {
    echo "$out" >&2
    exit 1
}
