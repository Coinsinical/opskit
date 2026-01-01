#!/bin/bash

Install_Jemalloc() {
  [[ -e "/usr/local/lib/libjemalloc.so" ]] && return 0
  echo "${CMSG}Installing jemalloc module...${CRESET}"
  pushd ${OPSKIT_ROOT}/src > /dev/null || return 1
  download_src "https://github.com/jemalloc/jemalloc/releases/download/${jemalloc_ver}/jemalloc-${jemalloc_ver}.tar.bz2"
  tar xjf jemalloc-${jemalloc_ver}.tar.bz2 || return 1

  pushd "jemalloc-${jemalloc_ver}" > /dev/null || return 1
  if ! ./configure || ! make -j "${THREAD}" || ! make install; then
    popd > /dev/null || return 1
    popd > /dev/null || return 1
    echo "${CFAILURE}jemalloc build or install failed! ${CRESET}"
    return 1
  fi
  popd > /dev/null || return 1

  if [[ ! -f "/usr/local/lib/libjemalloc.so" ]]; then
    echo "${CFAILURE}jemalloc install failed, Please contact the author! ${CRESET}"
    grep -Ew 'NAME|ID|ID_LIKE|VERSION_ID|PRETTY_NAME' /etc/os-release
    popd > /dev/null || return 1
    return 1
  fi

  if [[ "${OS}" == "CentOS" ]]; then
    ln -sf /usr/local/lib/libjemalloc.so.2 /usr/lib64/libjemalloc.so.1
  else
    ln -sf /usr/local/lib/libjemalloc.so.2 /usr/lib/libjemalloc.so.1
  fi

  if ! grep -q "/usr/local/lib" /etc/ld.so.conf.d/*.conf 2>/dev/null; then
    echo "/usr/local/lib" > /etc/ld.so.conf.d/local.conf
  fi
  ldconfig
  echo "${CSUCCESS}jemalloc module installed successfully! ${CRESET}"
  rm -rf "jemalloc-${jemalloc_ver}"
  popd > /dev/null || return 1
}
