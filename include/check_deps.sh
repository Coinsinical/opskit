#!/bin/bash

function check_deps() {
  local missing=()
  local cmd
  for cmd in "$@"; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
      missing+=("$cmd")
    fi
  done

  if ((${#missing[@]} > 0)); then
    log_error "Missing dependencies: ${missing[*]}"
    return 1
  fi

  return 0
}

function download_src() {
    if [ -s "${OPSKIT_ROOT}/src/${1##*/}" ]; then
      echo  "${CMSG}$1 already exists, skipping download.${CRESET}"
    else
      wget --timeout=10 --tries=5 -c --no-check-certificate "${1}" -P "${OPSKIT_ROOT}/src/"
      sleep 1;
      if [ ! -s "${OPSKIT_ROOT}/src/${1##*/}" ]; then
        echo "${CFAILURE}Failed to download ${1}. Please check your network settings and try again.${CRESET}"
        kill -9 $$; exit 1;
      fi
    fi
}
