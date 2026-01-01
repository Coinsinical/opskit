#!/bin/bash
# include/utils.sh

function push_log() {
    echo "[$(date '+%F %T')] $1" >> ${OPSKIT_ROOT}/opskit.log
}

function pause_on_demand() {
    echo
    read -n 1 -s -r -p "   Press any key to continue..."
}

function validate_number() {
    local input=$1
    local max=$2
    if [[ "$input" =~ ^[0-9]+$ ]] && [ "$input" -ge 0 ] && [ "$input" -le "$max" ]; then
        return 0
    else
        return 1
    fi
}
function ensure_utf8_locale() {
    case "${LC_ALL:-}${LANG:-}" in
        *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*)
            return 0
            ;;
    esac

    candidates=""

    if [ -n "${LANG:-}" ]; then
        base=${LANG%.*}
        candidates="$candidates $base.UTF-8 $base.utf8"
    fi

    candidates="$candidates zh_CN.UTF-8 zh_CN.utf8 en_US.UTF-8 en_US.utf8 C.UTF-8"

    if command -v locale >/dev/null 2>&1; then
        avail="$(locale -a 2>/dev/null || :)"
    else
        avail=""
    fi

    for loc in $candidates; do
        [ -z "$loc" ] && continue

        if [ -n "$avail" ]; then
            printf '%s\n' "$avail" | grep -qx "$loc" || continue
        fi
        export LANG="$loc"
        export LC_ALL="$loc"
        return 0
    done
    
    return 0
}
