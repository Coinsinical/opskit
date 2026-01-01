#!/bin/bash
# include/nginx.sh
# Nginx source installation module

# check if Nginx is already installed
function check_nginx_installed() {
    if [ -d "${nginx_install_dir}" ]; then
        echo -e "   ${CWARNING}Nginx has already been installed!${CRESET}"
        return 1
    fi
}

# install Nginx
function handle_nginx_install() {
    check_nginx_installed || return 1
    local nginx_versions nginx_version
    mapfile -t nginx_versions < <(awk -F '=' '/^nginx_ver=/{print $2}' "${OPSKIT_ROOT}/versions.txt")
    if [ ${#nginx_versions[@]} -eq 0 ]; then
        echo -e "${CWARNING}No nginx versions found!${CRESET}"
        return 1
    fi
    if [ ${#nginx_versions[@]} -eq 1 ]; then
        nginx_version="${nginx_versions[0]}"
    else
        echo "Available Nginx versions:"
        for i in "${!nginx_versions[@]}"; do
            echo "$((i+1)). ${nginx_versions[$i]}"
        done
        while true; do
            echo -n "Select Nginx version [1-${#nginx_versions[@]}]: "
            read -r selection
            if [[ "$selection" =~ ^[0-9]+$ ]] && [ "$selection" -ge 1 ] && [ "$selection" -le ${#nginx_versions[@]} ]; then
                nginx_version="${nginx_versions[$((selection-1))]}"
                break
            else
                echo -e "${CWARNING}Invalid selection, please try again!${CRESET}"
            fi
        done
    fi
    install_nginx "$nginx_version"
}


function install_nginx() {
    ${PM_INSTALL} -y gcc gcc-c++ make pcre-devel zlib-devel openssl-devel wget || ${PM_INSTALL} -y build-essential libpcre3 libpcre3-dev zlib1g-dev libssl-dev wget cmake

    echo "${CMSG}Installing Nginx ${nginx_ver}${CRESET}"
    pushd ${OPSKIT_ROOT}/src > /dev/null || return 1
    getent group "${run_group}" >/dev/null 2>&1 || groupadd "${run_group}"
    id -u "${run_user}" >/dev/null 2>&1 || useradd -r -g "${run_group}" -M -s /sbin/nologin "${run_user}"
    if [ -d "nginx-${nginx_ver}" ]; then
        echo "Nginx source code already exists. Skipping download."
    else
        download_src "https://nginx.org/download/nginx-${nginx_ver}.tar.gz"
        download_src "https://github.com/PCRE2Project/pcre2/releases/download/pcre2-${pcre2_ver}/pcre2-${pcre2_ver}.tar.gz" 
        download_src "https://github.com/quictls/quictls/archive/refs/tags/openssl-${quictls_ver}.tar.gz"
        git clone --recurse-submodules -j8 https://github.com/google/ngx_brotli
        tar zxvf nginx-"${nginx_ver}".tar.gz
        tar xzf pcre2-"${pcre2_ver}".tar.gz
        tar xzf openssl-"${quictls_ver}".tar.gz
    fi

    echo "${CMSG}Building Brotli for Nginx ${nginx_ver}${CRESET}"
    mkdir -p ngx_brotli/deps/brotli/out
    pushd ngx_brotli/deps/brotli/out > /dev/null || exit
    cmake -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_C_FLAGS="-O3 -march=native -mtune=native -funroll-loops -fPIC"  -DCMAKE_CXX_FLAGS="-O3 -march=native -mtune=native -funroll-loops -fPIC" -DCMAKE_INSTALL_PREFIX=./installed ..
    cmake --build . --config Release --target brotlienc brotlicommon
    if [ ! -f "libbrotlicommon.a" ] || [ ! -f "libbrotlienc.a" ]; then
        echo "${CFAILURE}Brotli build failed! ${CRESET}"
        return 1
    fi
    popd > /dev/null || return 1
    pushd nginx-"${nginx_ver}" > /dev/null || return 1
    # Modify Nginx version
    #sed -i 's@#define NGINX_VERSION.*$@#define NGINX_VERSION      "1.2"@' src/core/nginx.h
    #sed -i 's@#define NGINX_VER.*NGINX_VERSION$@#define NGINX_VER          "Linuxeye/" NGINX_VERSION@' src/core/nginx.h
    #sed -i 's@Server: nginx@Server: linuxeye@' src/http/ngx_http_header_filter_module.c

    # close debug
    sed -i 's@CFLAGS="$CFLAGS -g"@#CFLAGS="$CFLAGS -g"@' auto/cc/gcc

    [ ! -d "${nginx_install_dir}" ] && mkdir -p ${nginx_install_dir}
    [ ! -d "${nginx_conf_dir}" ] && mkdir -p ${nginx_conf_dir}/{conf.d,sites-enabled,sites-available,snippets,modules}
    [ ! -e "${nginx_pid_file#/*}" ] && mkdir -p "${nginx_pid_file#/*}" && touch "${nginx_pid_file#/*}" && chown -R ${run_user}:${run_group} "${nginx_pid_file#/*}"
    ./configure --prefix=${nginx_install_dir} --conf-path=${nginx_conf_dir}/nginx.conf --user=${run_user} --group=${run_group} --with-threads --with-file-aio --with-http_stub_status_module --with-http_sub_module --with-http_v2_module --with-http_v3_module --with-http_ssl_module --with-stream --with-stream_ssl_preread_module --with-stream_ssl_module --with-stream_realip_module --with-http_gzip_static_module --with-http_realip_module --with-http_mp4_module --with-http_gunzip_module --add-module=../ngx_brotli --with-openssl=../quictls-openssl-${quictls_ver} --with-pcre=../pcre2-${pcre2_ver} --with-pcre-jit --with-ld-opt='-ljemalloc' --with-cc-opt='-O3 -march=native -DTCP_FASTOPEN=23' ${nginx_modules_options}
    make -j ${THREAD} && make install
    if [ -x "${nginx_install_dir}/sbin/nginx" ] && "${nginx_install_dir}/sbin/nginx" -v >/dev/null 2>&1; then
        popd > /dev/null || return 1
        #rm -rf pcre-${pcre_ver}* openssl-${openssl11_ver}* nginx-${nginx_ver}* ${nginx_install_dir}*
        echo "${CSUCCESS}Nginx installed successfully! ${CRESET}"
    else
        rm -rf pcre-"${pcre_ver}"* quictls-openssl-"${quictls_ver}"* nginx-"${nginx_ver}"* "${nginx_install_dir}"* "${nginx_conf_dir}"
        echo "${CFAILURE}Nginx install failed! ${CRESET}"
        return 1
    fi

    if ! grep -q "${nginx_install_dir}/sbin" /etc/profile; then
        if grep -q '^export PATH=' /etc/profile; then
            sed -i "s@^export PATH=\(.*\)@export PATH=${nginx_install_dir}/sbin:\1@" /etc/profile
        else
            echo "export PATH=${nginx_install_dir}/sbin:\$PATH" >> /etc/profile
        fi
        source /etc/profile
    fi

    /bin/cp ../init.d/nginx.service /lib/systemd/system/
    sed -i "s@/usr/local/nginx@${nginx_install_dir}@g" /lib/systemd/system/nginx.service
    sed -i "s@/etc/nginx@${nginx_conf_dir}@g" /lib/systemd/system/nginx.service
    sed -i "s@/run/nginx.pid@${nginx_pid_file}@g" /lib/systemd/system/nginx.service
    systemctl daemon-reload
    systemctl enable nginx

    if [ ! -d "${wwwlogs_dir}" ]; then
        mkdir -p ${wwwlogs_dir}
    fi
    mv ${nginx_conf_dir}/nginx.conf{,_bk}
    /bin/cp ../config/nginx.conf ${nginx_conf_dir}/nginx.conf
    sed -i "s@/data/wwwlogs@${wwwlogs_dir}@g" ${nginx_conf_dir}/nginx.conf
    sed -i "s@^user www www@user ${run_user} ${run_group}@" ${nginx_conf_dir}/nginx.conf
    sed -i "s@/run/nginx.pid@${nginx_pid_file}@" ${nginx_conf_dir}/nginx.conf
    sed -i "s@/etc/nginx@${nginx_conf_dir}@g" ${nginx_conf_dir}/nginx.conf

    cat > ${nginx_conf_dir}/conf.d/gzip.conf <<EOF
gzip on;
gzip_min_length 1k;
gzip_comp_level 6;
gzip_buffers 16 8k;
gzip_http_version 1.1;
gzip_proxied any;
gzip_vary on;
gzip_types
    text/plain
    text/css
    text/xml
    text/javascript
    application/javascript
    application/x-javascript
    application/json
    application/xml
    application/xml+rss
    application/atom+xml
    image/svg+xml
    font/opentype
    application/x-font-ttf
    application/vnd.ms-fontobject
    image/x-icon;
gzip_disable "MSIE [1-6]\.";
EOF

    cat > "${nginx_conf_dir}/conf.d/brotli.conf" <<EOF
brotli on;
brotli_comp_level 6;
brotli_static on;
brotli_types
    text/plain
    text/css
    text/xml
    text/javascript
    application/javascript
    application/x-javascript
    application/json
    application/xml
    application/xml+rss
    application/rss+xml
    application/atom+xml
    image/svg+xml
    font/opentype
    application/font-woff
    application/font-woff2
    application/x-font-ttf
    application/vnd.ms-fontobject;
EOF

    cat > "${nginx_conf_dir}/conf.d/log.conf" <<'EOF'
    log_format main
        '$remote_addr - $remote_user [$time_local] '
        '"$request" $status $body_bytes_sent '
        '"$http_referer" "$http_user_agent"';
EOF

    cat > "${nginx_conf_dir}"/conf.d/ssl.conf <<EOF
ssl_session_timeout 1d;
ssl_session_cache   shared:SSL:10m;
ssl_session_tickets off;

ssl_protocols TLSv1.2 TLSv1.3;
ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305;

ssl_stapling        on;
ssl_stapling_verify on;

# ssl_dhparam /etc/nginx/dhparam.pem;

resolver 1.1.1.1 1.0.0.1 8.8.8.8 valid=60s;
resolver_timeout 2s;

add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
EOF

    cat > "${nginx_conf_dir}"/conf.d/security-headers.conf <<EOF
add_header X-XSS-Protection          "1; mode=block" always;
add_header X-Content-Type-Options    "nosniff" always;
add_header Referrer-Policy           "no-referrer-when-downgrade" always;
add_header Content-Security-Policy   "default-src 'self' http: https: ws: wss: data: blob: 'unsafe-inline'; frame-ancestors 'self';" always;
add_header Permissions-Policy        "interest-cohort=()" always;
EOF

    cat > "${nginx_conf_dir}"/snippets/letsencrypt.conf <<EOF
location ~ ^/\.well-known/acme-challenge/ {
    default_type "text/plain";
    root /var/www/_letsencrypt;
    allow all;
}
EOF

    cat > "${nginx_conf_dir}"/snippets/security.conf <<EOF
location ~ /\.(?!well-known) {
    deny all;
}

location ~ ~$ {
    deny all;
    access_log off;
    log_not_found off;
}

location ~* \.(bak|config|sql|fla|psd|ini|log|sh|inc|swp|dist)$ {
    deny all;
    access_log off;
    log_not_found off;
}
EOF

    cat > "${nginx_conf_dir}"/snippets/general.conf <<EOF
# favicon.ico
location = /favicon.ico {
    log_not_found off;
}

# robots.txt
location = /robots.txt {
    log_not_found off;
}

# assets, media
location ~* \.(?:css(\.map)?|js(\.map)?|jpe?g|png|gif|ico|cur|heic|webp|tiff?|mp3|m4a|aac|ogg|midi?|wav|mp4|mov|webm|mpe?g|avi|ogv|flv|wmv)$ {
    expires 7d;
}

# svg, fonts
location ~* \.(?:svgz?|ttf|ttc|otf|eot|woff2?)$ {
    add_header Access-Control-Allow-Origin "*";
    expires    7d;
}
EOF

    cat > "${nginx_conf_dir}"/snippets/php-fastcgi.conf <<'EOF'
try_files $fastcgi_script_name =404;

include fastcgi_params;

fastcgi_index  index.php;
fastcgi_buffers 8 16k;
fastcgi_buffer_size 32k;

fastcgi_param DOCUMENT_ROOT   $realpath_root;
fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;

fastcgi_param PHP_ADMIN_VALUE "open_basedir=$document_root/:/usr/lib/php/:/tmp/";
EOF

    cat > "${nginx_conf_dir}/snippets/anti-hotlink.conf" <<'EOF'
# anti hotlinking
# Uncomment and modify the following lines to enable hotlink protection
# valid_referers none blocked server_names
#     *.example.com example.* www.example.org/galleries/
#     ~\.google\. ~\.baidu\.;
# 
# if ($invalid_referer) {
#     return 403;
# }
EOF

    cat > "${nginx_conf_dir}/conf.d/rate-limit.conf" <<'EOF'
# limit connections
limit_conn_zone $binary_remote_addr zone=conn_limit:10m;
limit_conn_zone $server_name zone=perserver:10m;

# limit requests
limit_req_zone $binary_remote_addr zone=req_limit:10m rate=10r/s;
limit_req_zone $server_name zone=perserver_req:10m rate=100r/s;

# limit download speed (optional)
# limit_rate 500k;
# limit_rate_after 10m;
EOF

    cat > "${nginx_conf_dir}/sites-available/default.conf" <<'EOF'
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name _;

    root /var/www/html;
    index index.html index.htm index.php;

    access_log /data/wwwlogs/default_access.log main;
    error_log /data/wwwlogs/default_error.log warn;

    include snippets/general.conf;
    include snippets/security.conf;
    include snippets/letsencrypt.conf;

    # limit_conn conn_limit 10;
    # limit_req zone=req_limit burst=20 nodelay;

    location / {
        try_files $uri $uri/ =404;
    }

    error_page 404 /404.html;
    error_page 500 502 503 504 /50x.html;
    location = /50x.html {
        root /usr/share/nginx/html;
    }
}
EOF
    sed -i -e "s@/var/www/html@${nginx_install_dir}/html@g" -e "s@/data/wwwlogs@${wwwlogs_dir}@g" -e "s@/usr/share/nginx/html@${nginx_install_dir}/html@g" ${nginx_conf_dir}/sites-available/default.conf
    ln -s "${nginx_conf_dir}"/sites-available/default.conf "${nginx_conf_dir}"/sites-enabled/default.conf

# logrotate nginx log
cat > /etc/logrotate.d/nginx << EOF
${wwwlogs_dir}/*nginx.log {
daily
rotate 5
missingok
dateext
compress
notifempty
sharedscripts
postrotate
    [ -e /var/run/nginx.pid ] && kill -USR1 \`cat /var/run/nginx.pid\`
endscript
}
EOF

    popd > /dev/null || return 1
    ldconfig
    systemctl start nginx
}

function uninstall_nginx() {
    echo "${CMSG}Uninstalling Nginx...${CRESET}"
    if systemctl is-active --quiet nginx; then
        systemctl stop nginx
        echo "${CMSG}Stopped nginx service${CRESET}"
    fi

    if systemctl is-enabled --quiet nginx 2>/dev/null; then
        systemctl disable nginx
        echo "${CMSG}Disabled nginx service${CRESET}"
    fi

    if [ -f /lib/systemd/system/nginx.service ]; then
        rm -f /lib/systemd/system/nginx.service
        systemctl daemon-reload
        echo "${CMSG}Removed nginx systemd unit${CRESET}"
    fi

    if [ -d "${nginx_install_dir}" ]; then
        rm -rf "${nginx_install_dir}"
        echo "${CMSG}Removed nginx install dir: ${nginx_install_dir}${CRESET}"
    fi

    if [ -d "${nginx_conf_dir}" ]; then
        rm -rf "${nginx_conf_dir}"
        echo "${CMSG}Removed nginx config dir: ${nginx_conf_dir}${CRESET}"
    fi

    if grep -q "${nginx_install_dir}/sbin" /etc/profile; then
        sed -i "\@${nginx_install_dir}/sbin@d" /etc/profile
        echo "${CMSG}Removed nginx PATH from /etc/profile${CRESET}"
    fi

    if [ -d "${wwwlogs_dir}" ]; then
        echo "${CMSG}Notice: nginx log dir preserved at ${wwwlogs_dir}${CRESET}"
    fi

    echo "${CSUCCESS}Nginx uninstalled successfully!${CRESET}"
}


function upgrade_nginx() {
    echo "${CMSG}Upgrading Nginx...${CRESET}"
    systemctl is-active --quiet nginx && systemctl stop nginx
    [ -d "${nginx_install_dir}" ] && mv "${nginx_install_dir}" "${nginx_install_dir}.bak.$(date +%s)"
    install_nginx
    echo "${CSUCCESS}Nginx upgrade completed${CRESET}"
}
