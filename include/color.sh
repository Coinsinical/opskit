#!/bin/bash
# include/color.sh
# Color variables for OpsKit
#
# Part of this implementation is inspired by OneinStack:
#   https://github.com/oneinstack/oneinstack
# OneinStack is licensed under the Apache License, Version 2.0.

echo=echo
for cmd in echo /bin/echo; do
  $cmd >/dev/null 2>&1 || continue
  if ! $cmd -e "" | grep -qE '^-e'; then
    echo=$cmd
    break
  fi
done

CSI=$($echo -e "\033[") # ESC[
CRESET="${CSI}0m"

CDGREEN="${CSI}32m"     # dark green
CRED="${CSI}1;31m"      # bright red
CGREEN="${CSI}1;32m"    # bright green
CYELLOW="${CSI}1;33m"   # bright yellow
CBLUE="${CSI}1;34m"     # bright blue
CMAGENTA="${CSI}1;35m"  # bright magenta
CCYAN="${CSI}1;36m"     # bright cyan
CGREY="${CSI}1;30m"     # bright grey

CSUCCESS="${CDGREEN}[SUCCESS]${CRESET}"
CFAILURE="${CRED}[FAIL]${CRESET}"
CWARNING="${CYELLOW}[WARNING]${CRESET}"
CQUESTION="${CMAGENTA}[QUESTION]${CRESET}"
CMSG="${CCYAN}[INFO]${CRESET}"