#!/bin/bash
# include/check_os.sh

# Detect operating system and package manager for OpsKit
if [ -f /etc/os-release ]; then
    . /etc/os-release
    case "$ID" in
        centos|rhel|alios)
            OS="CentOS"
            PM_INSTALL="yum install"
            PM_REMOVE="yum remove"
            ;;
        ubuntu|debian)
            OS="Debian"
            PM_INSTALL="apt-get install"
            PM_REMOVE="apt-get remove"
            ;;
        *)
            OS="$ID"
            PM_INSTALL="apt-get install"
            PM_REMOVE="apt-get remove"
            ;;
    esac
else
    OS="unknown"
    PM_INSTALL="apt-get install"
    PM_REMOVE="apt-get remove"
fi

# Detect total memory (MB)
MEM=$(awk '/MemTotal/ {printf "%d", $2/1024}' /proc/meminfo)

# Detect CPU thread count
THREAD=$(nproc)

export OS PM_INSTALL PM_REMOVE MEM THREAD
