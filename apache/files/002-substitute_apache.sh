#!/bin/bash
set -e

prefix="CONFIG_"
config=$(env | grep "$prefix" || true)

# Updated base path variable
conf_basepath=${conf_basepath:-/opt/apache-config/}

# All files in the base path
conf_files=$(find "${conf_basepath}" -type f)

variables=""

for i in $config; do
    if echo "$i" | grep -Eq "^${prefix}"; then
        var=${i%%=*}
        name=${var#*CONFIG_}
        value=${i#*=}
        export "${name}"="$(echo "$value")"
        # Debug output
        echo "${!name}"

        variables="\$${name}, ${variables}"
    fi
done

if [ -n "$variables" ]; then
    echo "The following variables will be substituted:"

    for variable in $(echo "$variables" | sed 's/,\s*/\n/g'); do
        echo "- ${variable}"
    done

    if [ -n "${conf_files}" ]; then
        conf_file=$(echo "$conf_files" | head -1)
        
        echo "In the following files:"
        for file in $conf_files; do
            echo "- $file"
            filename=$(basename "$file")
            dir_path=$(dirname "$file")
            cat "$file" > "${filename}.tpl"
            envsubst "$variables" <"${filename}.tpl" > "${dir_path}/${filename}.final"
            rm "${filename}.tpl"
            cp "$file" "/tmp/${filename}.original"
            cp "$file" "${filename}.original"
            echo "${filename} replaced but original kept with .original ext."
            mv "${dir_path}/${filename}.final" "${dir_path}/${filename}"
            echo "${filename} replaced."
        done
    else
        echo "No files found in ${conf_basepath}."
    fi
    echo "Substitution done."
else
    echo "No variable to substitute."
fi
