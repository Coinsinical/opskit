#!/bin/bash

function check_redis_server_installed() {
  if [ -f "/usr/local/bin/redis-server" ] || [ -f "${redis_install_dir}/bin/redis-server" ]; then
    echo "${CWARNING}Redis-server is already installed ${CRESET}"
    return 0
  else
    return 1
  fi
}

function handle_redis_install(){
  check_redis_server_installed && return 1

  local redis_versions redis_version selection
  mapfile -t redis_versions < <(awk -F '=' '/^redis[0-9]*_ver=/{print $2}' "${OPSKIT_ROOT}/versions.txt")
  if [ ${#redis_versions[@]} -eq 0 ]; then
      echo -e "   ${CWARNING}No Redis versions found!${CRESET}"
      return 1
  fi
  if [ ${#redis_versions[@]} -eq 1 ]; then
      redis_version="${redis_versions[0]}"
  else
      echo "   Available Redis versions:"
      for i in "${!redis_versions[@]}"; do
          echo "   $((i+1)). ${redis_versions[$i]}"
      done
      while true; do
          echo -n "   Select Redis version [1-${#redis_versions[@]}]: "
          read -r selection
          if [[ "$selection" =~ ^[0-9]+$ ]] && [ "$selection" -ge 1 ] && [ "$selection" -le ${#redis_versions[@]} ]; then
              redis_version="${redis_versions[$((selection-1))]}"
              break
          else
              echo -e "${CWARNING}Invalid selection, please try again!${CRESET}"
          fi
      done
  fi
  install_redis_server "$redis_version"
}

function install_redis_server() {
  pushd ${OPSKIT_ROOT}/src > /dev/null || return 1
  echo "${CMSG}Downloading Redis-server source code...${CRESET}"
  download_src "http://download.redis.io/releases/redis-${redis72_ver}.tar.gz"
  tar xzf redis-${redis72_ver}.tar.gz
  pushd redis-${redis72_ver} > /dev/null || return 1
  echo "${CMSG}Installing Redis-server ${redis72_ver}${CRESET}"
  make -j ${THREAD}
  if [ -f "src/redis-server" ]; then
    [ ! -d "${redis_conf_dir}" ] && mkdir -p "${redis_conf_dir}"
    mkdir -p "${redis_install_dir}"/{bin,var}
    /bin/cp src/{redis-benchmark,redis-check-aof,redis-check-rdb,redis-cli,redis-sentinel,redis-server} "${redis_install_dir}"/bin/
    /bin/cp redis.conf "${redis_conf_dir}/redis.conf"
    ln -s "${redis_install_dir}"/bin/* /usr/local/bin/
    redis_maxmemory_bytes=$(( MEM * 1024 * 1024))
    sed -i.bak -e "s@pidfile .*@pidfile ${redis_pid_file}@" -e "s@logfile .*@logfile ${redis_install_dir}/var/redis.log@" -e "s@^dir .*@dir ${redis_install_dir}/var@" -e "s@^# maxmemory <bytes>@maxmemory ${redis_maxmemory_bytes}@" -e "s@daemonize no@daemonize no@" "${redis_conf_dir}/redis.conf"
    grep -q "^requirepass " "${redis_conf_dir}/redis.conf" || echo "${CWARNING}Consider setting a 'requirepass' in \"${redis_conf_dir}/redis.conf\" for security."
    echo "${CSUCCESS}Redis-server installed successfully! ${CRESET}"
    popd > /dev/null || return 1
    rm -rf redis-${redis_ver}
    
    echo "${CMSG}Configuring Redis-server service...${CRESET}"
    if ! id -u redis >/dev/null 2>&1; then
      useradd -M -s /sbin/nologin redis
    fi
    chown -R redis:redis ${redis_install_dir}/var ${redis_conf_dir}
    chmod 770 ${redis_install_dir}/var
    chmod 640 ${redis_conf_dir}/redis.conf

    /bin/cp ${OPSKIT_ROOT}/init.d/redis-server.service /lib/systemd/system/
    sed -i "s@PIDFile.*@PIDFile=${redis_pid_file}@" /lib/systemd/system/redis-server.service
    sed -i "s@Environment=statedir.*@Environment=statedir=$(dirname "${redis_pid_file}")@" /lib/systemd/system/redis-server.service
    sed -i "s@/usr/local@${redis_install_dir}@g" /lib/systemd/system/redis-server.service
    sed -i "s@/etc/redis@${redis_conf_dir}@g" /lib/systemd/system/redis-server.service
    systemctl daemon-reload
    systemctl enable redis-server
    echo "${CMSG}Starting Redis-server service...${CRESET}"
    systemctl start redis-server
    echo "${CSUCCESS}Redis-server service started successfully! ${CRESET}"
  else
    rm -rf "${redis_install_dir}"
    echo "${CFAILURE}Redis-server install failed, Please contact the author! ${CRESET}" && grep -Ew 'NAME|ID|ID_LIKE|VERSION_ID|PRETTY_NAME' /etc/os-release
    kill -9 $$; exit 1;
  fi
  popd > /dev/null || return 1
}

function uninstall_redis_server() {
    echo "${CMSG}Starting to uninstall Redis-server...${CRESET}"
    if systemctl is-active --quiet redis-server; then
        echo "${CMSG}Stopping Redis-server service...${CRESET}"
        systemctl stop redis-server
    fi
    if systemctl is-enabled --quiet redis-server; then
        echo "${CMSG}Disabling Redis-server service...${CRESET}"
        systemctl disable redis-server
    fi
    if [ -f "/lib/systemd/system/redis-server.service" ]; then
        echo "${CMSG}Removing systemd service file...${CRESET}"
        rm -f "/lib/systemd/system/redis-server.service"
        systemctl daemon-reload
    fi

    for binary in redis-benchmark redis-check-aof redis-check-rdb redis-cli redis-sentinel redis-server; do
        if [ -L "/usr/local/bin/${binary}" ]; then
            echo "${CMSG}Removing symlink /usr/local/bin/${binary}...${CRESET}"
            rm -f "/usr/local/bin/${binary}"
        fi
    done
    
    if [ -d "${redis_install_dir}" ]; then
        echo "${CMSG}Removing Redis installation directory ${redis_install_dir}...${CRESET}"
        rm -rf "${redis_install_dir}"
    fi
    
    if [ -d "${redis_conf_dir}" ]; then
        echo "${CMSG}Removing Redis configuration directory ${redis_conf_dir}...${CRESET}"
        rm -rf "${redis_conf_dir}"
    fi
    
    if [ -f "${redis_pid_file}" ]; then
        echo "${CMSG}Removing Redis PID file ${redis_pid_file}...${CRESET}"
        rm -f "${redis_pid_file}"
    fi
    
    if id redis >/dev/null 2>&1; then
      if ! pgrep -u redis >/dev/null 2>&1; then
        userdel redis
      else
        echo "${CWARNING}redis user still has running processes, not removed${CRESET}"
      fi
    fi
    echo "${CSUCCESS}Redis uninstall completed.${CRESET}"
}
