#!/bin/bash
# include/php.sh
#!/bin/bash
# Multi-version PHP source installation module, OneinStack/OpsKit style

function install_php() {
    local php_version=$1
    local php_install_dir=$2
    local fpm_port=$3
    . ${OPSKIT_ROOT}/include/check_os.sh
    . ${OPSKIT_ROOT}/options.conf
    . ${OPSKIT_ROOT}/include/common.sh
    . ${OPSKIT_ROOT}/include/color.sh

    [ $(id -u) != "0" ] && echo -e "${CFAILURE}Must be run as root!${CEND}" && exit 1
    if [ -z "${php_version}" ] || [ -z "${php_install_dir}" ] || [ -z "${fpm_port}" ]; then
        echo -e "${CFAILURE}Usage: install_php <php_version> <install_dir> <fpm_port>${CEND}"
        return 1
    fi
    if [ -d "${php_install_dir}" ]; then
        echo -e "${CWARNING}PHP ${php_version} is already installed at ${php_install_dir}!${CEND}"
        return 0
    fi
    ${PM_INSTALL} -y gcc gcc-c++ make libxml2-devel openssl-devel curl-devel libjpeg-devel libpng-devel libwebp-devel freetype-devel libzip-devel oniguruma-devel pkgconfig wget || \
    ${PM_INSTALL} -y build-essential libxml2-dev libssl-dev libcurl4-openssl-dev libjpeg-dev libpng-dev libwebp-dev libfreetype6-dev libzip-dev libonig-dev pkg-config wget

    wget -c https://www.php.net/distributions/php-${php_version}.tar.gz
    rm -rf php-${php_version} && tar zxvf php-${php_version}.tar.gz
    cd php-${php_version}
    ./configure --prefix=${php_install_dir} --enable-fpm --with-fpm-user=www-data --with-fpm-group=www-data --with-curl --with-openssl --with-zlib --with-jpeg --with-webp --with-freetype --enable-mbstring --with-zip
    make -j$(nproc)
    make install

    cp sapi/fpm/php-fpm.conf ${php_install_dir}/etc/php-fpm.conf
    cp sapi/fpm/www.conf ${php_install_dir}/etc/php-fpm.d/www.conf
    sed -i "s|listen = .*|listen = 127.0.0.1:${fpm_port}|" ${php_install_dir}/etc/php-fpm.d/www.conf

    ${php_install_dir}/sbin/php-fpm -y ${php_install_dir}/etc/php-fpm.conf

    if [ -x "${php_install_dir}/sbin/php-fpm" ]; then
        echo -e "${CSUCCESS}PHP ${php_version} installed successfully, listen on port ${fpm_port}, install dir ${php_install_dir}${CEND}"
        Push_Log "Installed PHP ${php_version} at ${php_install_dir}"
    else
        echo -e "${CFAILURE}PHP ${php_version} installation failed!${CEND}"
        exit 1
    fi
}

# 菜单集成建议：
# case "${action}" in
#     php)
        echo -e "${CSUCCESS}PHP ${php_version} installed successfully, listen on port ${fpm_port}, install dir ${php_install_dir}${CEND}"
#         ;;
# esac
        echo -e "${CFAILURE}PHP ${php_version} installation failed!${CEND}"
