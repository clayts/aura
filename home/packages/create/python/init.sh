# Python script
# shellcheck shell=bash disable=SC2154 # create.sh sets $template and $name
cp -rT --no-preserve=mode "$template" .
mv main.py "$name.py"
