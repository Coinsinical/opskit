#!/bin/bash
# include/mysql.sh
# MySQL 源码安装模块，符合 OneinStack/OpsKit 规范
# 安装 MySQL
function handle_mysql_install() {
    local mysql_versions mysql_version dbinstallmethod selection
    read -r -p "   Select MySQL installation method [1-2]: 1) Binary Package 2) Source Compile: " dbinstallmethod
    until [[ "$dbinstallmethod" =~ ^[1-2]$ ]]; do
        echo -e "${CWARNING}Invalid input! Please enter 1 or 2.${CRESET}"
        read -r -p "   Select MySQL installation method [1-2]: 1) Binary Package 2) Source Compile" dbinstallmethod
    done
    mapfile -t mysql_versions < <(awk -F '=' '/^mysql[0-9]+_ver=/{print $2}' "${OPSKIT_ROOT}/versions.txt")
    if [ ${#mysql_versions[@]} -eq 0 ]; then
        echo -e "   ${CWARNING}No MySQL versions found!${CRESET}"
        return 1
    fi
    if [ ${#mysql_versions[@]} -eq 1 ]; then
        mysql_version="${mysql_versions[0]}"
    else
        echo "   Available MySQL versions:"
        for i in "${!mysql_versions[@]}"; do
            echo "   $((i+1)). ${mysql_versions[$i]}"
        done
        while true; do
            echo -n "   Select MySQL version [1-${#mysql_versions[@]}]: "
            read -r selection
            if [[ "$selection" =~ ^[0-9]+$ ]] && [ "$selection" -ge 1 ] && [ "$selection" -le ${#mysql_versions[@]} ]; then
                mysql_version="${mysql_versions[$((selection-1))]}"
                break
            else
                echo -e "${CWARNING}Invalid selection, please try again!${CRESET}"
            fi
        done
    fi
    install_mysql "$mysql_version"
}

function optimize_mysql_performance() {
  sed -i "
    s@max_connections.*@max_connections = $((MEM/3))@
    s@^thread_cache_size.*@thread_cache_size = $1@
    s@^myisam_sort_buffer_size.*@myisam_sort_buffer_size = $2@
    s@^key_buffer_size.*@key_buffer_size = $3@
    s@^innodb_buffer_pool_size.*@innodb_buffer_pool_size = $4@
    s@^tmp_table_size.*@tmp_table_size = $5@
    s@^table_open_cache.*@table_open_cache = $6@
  " /etc/my.cnf
}


function install_mysql() {
  # Accept version argument
  local mysql_version_arg="$1"
  if [ -n "$mysql_version_arg" ]; then
      mysql_version="$mysql_version_arg"
  fi

  [ "$(id -u)" != "0" ] && echo -e "${CFAILURE}Must be run as root!${CRESET}" && exit 1

  if [ -d "${mysql_install_dir}" ]; then
      echo -e "${CWARNING}MySQL is already installed!${CRESET}"
      return
  fi

  echo "${CMSG}Installing MySQL...${CRESET}"
  echo "${CMSG}Preparing to install dependencies...${CRESET}"
  ${PM_INSTALL} -y gcc gcc-c++ make cmake ncurses-devel openssl-devel bison boost-devel wget ncurses-compat-libs pkg-config|| \
  ${PM_INSTALL} -y build-essential cmake libncurses5-dev libssl-dev bison libboost-all-dev wget  libncurses5 libtinfo5 pkg-config

  pushd ${OPSKIT_ROOT}/src > /dev/null || return 1
  echo "${CMSG}Creating mysql user and group..."
  if ! id -u mysql >/dev/null 2>&1; then
    useradd -M -s /sbin/nologin mysql
  fi

  [ -d $(dirname ${mysql_pid_file}) ] && [ -e "${mysql_pid_file}" ] || mkdir -p $(dirname ${mysql_pid_file}) && touch ${mysql_pid_file}
  chown -R mysql:mysql $(dirname ${mysql_pid_file})
  [ ! -d "${mysql_install_dir}" ] && mkdir -p ${mysql_install_dir}
  mkdir -p ${mysql_data_dir};chown mysql:mysql -R ${mysql_data_dir}

  echo "${CMSG}Downloading and installing MySQL ${mysql_version}...${CRESET}"
  if [ "${dbinstallmethod}" == "1" ]; then
    download_src "https://cdn.mysql.com/archives/mysql-8.2/mysql-${mysql82_ver}-linux-glibc2.17-x86_64.tar.xz"
    tar xJf "mysql-${mysql82_ver}-linux-glibc2.17-x86_64.tar.xz"
    mv mysql-${mysql82_ver}-linux-glibc2.17-x86_64/* ${mysql_install_dir}
    sed -i "s@/usr/local/mysql@${mysql_install_dir}@g" ${mysql_install_dir}/bin/mysqld_safe
  elif [ "${dbinstallmethod}" == "2" ]; then
    download_src "https://archives.boost.io/release/${boost_ver}/source/boost_${boost_ver//./_}.tar.gz"
    download_src "https://cdn.mysql.com/archives/mysql-8.2/mysql-${mysql82_ver}.tar.gz"
    tar xzf boost_${boost_ver//./_}.tar.gz
    tar xzf mysql-${mysql82_ver}.tar.gz
    pushd mysql-${mysql82_ver}
    [ -e "/usr/bin/cmake3" ] && CMAKE=cmake3 || CMAKE=cmake
    $CMAKE . -DCMAKE_INSTALL_PREFIX=${mysql_install_dir} \
    -DMYSQL_DATADIR=${mysql_data_dir} \
    -DDOWNLOAD_BOOST=1 \
    -DWITH_BOOST=../boost_${boost_ver//./_} \
    -DFORCE_INSOURCE_BUILD=1 \
    -DSYSCONFDIR=${mysql_conf_dir} \
    -DWITH_INNOBASE_STORAGE_ENGINE=1 \
    -DWITH_FEDERATED_STORAGE_ENGINE=1 \
    -DWITH_BLACKHOLE_STORAGE_ENGINE=1 \
    -DWITH_MYISAM_STORAGE_ENGINE=1 \
    -DENABLED_LOCAL_INFILE=1 \
    -DFORCE_INSOURCE_BUILD=1 \
    -DCMAKE_C_COMPILER=/usr/bin/gcc \
    -DCMAKE_CXX_COMPILER=/usr/bin/g++ \
    -DDEFAULT_CHARSET=utf8mb4 \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DWITH_SSL=system
    
    make -j ${THREAD}
    make install
    popd
  fi

  # backup openssl so
  #[ ! -e "${mysql_install_dir}/lib/lib_bk" ] && mkdir ${mysql_install_dir}/lib/lib_bk
  #/bin/mv ${mysql_install_dir}/lib/{libssl,libcrypto}.so* ${mysql_install_dir}/lib/lib_bk/

  if [ -d "${mysql_install_dir}/support-files" ]; then
    sed -i 's@executing mysqld_safe@executing mysqld_safe\nexport LD_PRELOAD=/usr/local/lib/libjemalloc.so@' ${mysql_install_dir}/bin/mysqld_safe
    sed -i "s+^dbrootpwd.*+dbrootpwd='${db_root_pwd}'+" ../options.conf
    echo "${CSUCCESS}MySQL installed successfully! ${CRESET}"
    if [ "${dbinstallmethod}" == "1" ]; then
      rm -rf mysql-${mysql82_ver}-*-x86_64
    elif [ "${dbinstallmethod}" == "2" ]; then
      rm -rf mysql-${mysql82_ver} boost_${boost_ver//./_}
    fi
  else
    rm -rf ${mysql_install_dir}
    echo "${CFAILURE}MySQL install failed, Please contact the author! ${CEND}" && grep -Ew 'NAME|ID|ID_LIKE|VERSION_ID|PRETTY_NAME' /etc/os-release
    return 1;
  fi

  echo "${CMSG}Configuring MySQL service...${CRESET}"
  /bin/cp ${mysql_install_dir}/support-files/mysql.server /etc/init.d/mysqld
  sed -i "s@^basedir=.*@basedir=${mysql_install_dir}@" /etc/init.d/mysqld
  sed -i "s@^datadir=.*@datadir=${mysql_data_dir}@" /etc/init.d/mysqld
  chmod +x /etc/init.d/mysqld
  [ "${PM_INSTALL}" == 'yum install' ] && { chkconfig --add mysqld; chkconfig mysqld on; }
  [ "${PM_INSTALL}" == 'apt-get install' ] && update-rc.d mysqld defaults
  popd >/dev/null || exit


  echo "${CMSG}Setting up MySQL configuration...${CRESET}"
  # my.cnf
  cat > /etc/my.cnf << EOF
[client]
port = 3306
socket = /tmp/mysql.sock
default-character-set = utf8mb4

[mysql]
prompt="MySQL [\\d]> "
no-auto-rehash

[mysqld]
port = 3306
socket = /tmp/mysql.sock
default_authentication_plugin = mysql_native_password

basedir = ${mysql_install_dir}
datadir = ${mysql_data_dir}
pid-file = ${mysql_pid_file}
user = mysql
bind-address = 0.0.0.0
server-id = 1

init-connect = 'SET NAMES utf8mb4'
character-set-server = utf8mb4
collation-server = utf8mb4_0900_ai_ci

skip-name-resolve
#skip-networking
back_log = 300

max_connections = 1000
max_connect_errors = 6000
open_files_limit = 65535
table_open_cache = 128
max_allowed_packet = 500M
binlog_cache_size = 1M
max_heap_table_size = 8M
tmp_table_size = 16M

read_buffer_size = 2M
read_rnd_buffer_size = 8M
sort_buffer_size = 8M
join_buffer_size = 8M
key_buffer_size = 4M

thread_cache_size = 8

ft_min_word_len = 4

log_bin = mysql-bin
binlog_format = mixed
binlog_expire_logs_seconds = 604800

log_error = ${mysql_data_dir}/mysql-error.log
slow_query_log = 1
long_query_time = 1
slow_query_log_file = ${mysql_data_dir}/mysql-slow.log

performance_schema = 0
explicit_defaults_for_timestamp

#lower_case_table_names = 1

skip-external-locking

default_storage_engine = InnoDB
#default-storage-engine = MyISAM
innodb_file_per_table = 1
innodb_open_files = 500
innodb_buffer_pool_size = 64M
innodb_write_io_threads = 4
innodb_read_io_threads = 4
innodb_thread_concurrency = 0
innodb_purge_threads = 1
innodb_flush_log_at_trx_commit = 2
innodb_log_buffer_size = 2M
innodb_log_file_size = 32M
innodb_log_files_in_group = 3
innodb_max_dirty_pages_pct = 90
innodb_lock_wait_timeout = 120

bulk_insert_buffer_size = 8M
myisam_sort_buffer_size = 8M
myisam_max_sort_file_size = 10G

interactive_timeout = 28800
wait_timeout = 28800

[mysqldump]
quick
max_allowed_packet = 500M

[myisamchk]
key_buffer_size = 8M
sort_buffer_size = 8M
read_buffer = 4M
write_buffer = 4M
EOF

  if [ ${MEM} -gt 3500 ]; then
    optimize_mysql_performance 64 64M 256M 1024M 128M 1024
  elif [ ${MEM} -gt 2500 ]; then
    optimize_mysql_performance 32 32M 64M 512M 64M 512
  elif [ ${MEM} -gt 1500 ]; then
    optimize_mysql_performance 16 16M 16M 128M 32M 256
  fi

  ${mysql_install_dir}/bin/mysqld --initialize-insecure --user=mysql --basedir=${mysql_install_dir} --datadir=${mysql_data_dir}

  # [ "${Wsl}" == true ] && chmod 600 /etc/my.cnf
  [ -d "/etc/mysql" ] && /bin/mv /etc/mysql{,_bk}
  service mysqld start
  [ -z "$(grep ^'export PATH=' /etc/profile)" ] && echo "export PATH=${mysql_install_dir}/bin:\$PATH" >> /etc/profile
  [ -n "$(grep ^'export PATH=' /etc/profile)" -a -z "$(grep ${mysql_install_dir} /etc/profile)" ] && sed -i "s@^export PATH=\(.*\)@export PATH=${mysql_install_dir}/bin:\1@" /etc/profile
  . /etc/profile

  echo "${CMSG}Setting root password and permissions...${CRESET}"
  "${mysql_install_dir}/bin/mysql" -uroot -hlocalhost <<EOF
CREATE USER IF NOT EXISTS 'root'@'127.0.0.1' IDENTIFIED BY '${db_root_pwd}';
GRANT ALL PRIVILEGES ON *.* TO 'root'@'127.0.0.1' WITH GRANT OPTION;
GRANT ALL PRIVILEGES ON *.* TO 'root'@'localhost' WITH GRANT OPTION;
ALTER USER 'root'@'localhost' IDENTIFIED BY '${db_root_pwd}';
FLUSH PRIVILEGES;
EOF

  rm -rf /etc/ld.so.conf.d/{mysql,mariadb,percona}*.conf
  [ -e "${mysql_install_dir}/my.cnf" ] && rm -f "${mysql_install_dir}/my.cnf"
  echo "${mysql_install_dir}/lib" > /etc/ld.so.conf.d/z-mysql.conf
  ldconfig
  service mysqld stop
}

function uninstall_mysql() {
  echo "${CMSG}Uninstalling MySQL...${CRESET}"
  command -v service >/dev/null 2>&1 && service mysqld status >/dev/null 2>&1 && service mysqld stop
  echo "${CMSG}MySQL service stopped${CRESET}"

  if [ "${PM_INSTALL}" == "yum install" ] && [ -f /etc/init.d/mysqld ]; then
    chkconfig --del mysqld
  elif [ "${PM_INSTALL}" == "apt-get install" ] && [ -f /etc/init.d/mysqld ]; then
    update-rc.d -f mysqld remove
  fi
  echo "${CMSG}MySQL service removed from startup${CRESET}"

  if [ -f /etc/ld.so.conf.d/z-mysql.conf ]; then
    rm -f /etc/ld.so.conf.d/z-mysql.conf
    ldconfig
  fi

  if [ -n "${mysql_install_dir}" ] && [[ "${mysql_install_dir}" == /* ]] && [ -d "${mysql_install_dir}" ]; then
    rm -rf "${mysql_install_dir}"
  fi

  if [ -n "${mysql_data_dir}" ] && [[ "${mysql_data_dir}" == /* ]] && [ -d "${mysql_data_dir}" ]; then
    rm -rf "${mysql_data_dir}"
  fi

  if grep -q "OpsKit" /etc/my.cnf 2>/dev/null || grep -q "${mysql_install_dir}" /etc/my.cnf 2>/dev/null; then
    rm -f /etc/my.cnf
  else
    echo "${CWARNING}/etc/my.cnf not removed (not created by OpsKit)${CRESET}"
  fi

  [ -f /etc/init.d/mysqld ] && rm -f /etc/init.d/mysqld

  if grep -q "${mysql_install_dir}/bin" /etc/profile; then
    sed -i "s@${mysql_install_dir}/bin:@@g" /etc/profile
  fi
  if id mysql >/dev/null 2>&1; then
    if ! pgrep -u mysql >/dev/null 2>&1; then
      userdel mysql
    else
      echo "${CWARNING}mysql user still has running processes, not removed${CRESET}"
    fi
  fi
  echo "${CSUCCESS}MySQL uninstall completed.${CRESET}"
}



