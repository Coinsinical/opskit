#!/bin/bash
# opskit.sh - OpsKit main entry menu, modular call

# check root
[ "$(id -u)" != "0" ] && echo -e "${CFAILURE} Must be run as root!${CRESET}" && exit 1

OPSKIT_ROOT=$(cd "$(dirname "$0")" && pwd)
export OPSKIT_ROOT

. "${OPSKIT_ROOT}/include/color.sh"
. "${OPSKIT_ROOT}/include/utils.sh"
. "${OPSKIT_ROOT}/include/check_os.sh"
. "${OPSKIT_ROOT}/include/check_deps.sh"
. "${OPSKIT_ROOT}/options.conf"
. "${OPSKIT_ROOT}/versions.txt"


# Select version from versions.txt
function select_version() {
    local component=$1
    local pattern=$2
    local versions=()
    
    mapfile -t versions < <(awk -F '=' "/$pattern=/{print \$2}" "${OPSKIT_ROOT}/versions.txt")
    
    if [ ${#versions[@]} -eq 0 ]; then
        echo -e "${CWARNING}No $component versions found!${CRESET}"
        return 1
    fi
    
    echo "Available $component versions:"
    for i in "${!versions[@]}"; do
        echo "$((i+1)). ${versions[$i]}"
    done
    
    while true; do
        echo -n "Select $component version [1-${#versions[@]}]: "
        read -r selection
        
        if validate_number "$selection" "${#versions[@]}"; then
            echo "${versions[$((selection-1))]}"
            return 0
        else
            echo -e "${CWARNING}Invalid selection, please try again!${CRESET}"
        fi
    done
}

# show main menu
function show_main_menu() {
    clear
    echo -e "${CBLUE}########################################################${CRESET}"
    echo -e "${CBLUE}##${CRESET}                                                    ${CBLUE}##${CRESET}"
    echo -e "${CBLUE}##${CCYAN}        ___  ____  ____  _  __ ___ _____ ____       ${CBLUE}##${CRESET}"
    echo -e "${CBLUE}##${CCYAN}       / _ \\|  _ \\/ ___|| |/ /|_ _|_   _/ ___|      ${CBLUE}##${CRESET}"
    echo -e "${CBLUE}##${CCYAN}      | | | | |_) \\___ \\| ' /  | |  | | \\___ \\      ${CBLUE}##${CRESET}"
    echo -e "${CBLUE}##${CCYAN}      | |_| |  __/ ___) | . \\  | |  | |  ___) |     ${CBLUE}##${CRESET}"
    echo -e "${CBLUE}##${CCYAN}       \\___/|_|   |____/|_|\\_\\|___| |_| |____/      ${CBLUE}##${CRESET}"
    echo -e "${CBLUE}##${CRESET}                                                    ${CBLUE}##${CRESET}"
    echo -e "${CBLUE}##${CGREEN}             一款 Linux 服务器运维工具包            ${CBLUE}##${CRESET}"
    echo -e "${CBLUE}##${CRESET}                                                    ${CBLUE}##${CRESET}"
    echo -e "${CBLUE}########################################################${CRESET}"
    echo -e ""

    echo -e "  ${CBLUE}[ 1 ]${CRESET} 应用环境管理 (Web/Database/Runtime)"
    echo -e "  ${CBLUE}[ 2 ]${CRESET} 容器环境管理 (Docker/Compose/Portainer)"
    echo -e "  ${CBLUE}[ 3 ]${CRESET} 安全加固配置 (Firewall/Fail2Ban/SSH)"
    echo -e "  ${CBLUE}[ 4 ]${CRESET} 系统基础配置 (DNS/Repo/Time/Swap)"
    echo -e "  ${CBLUE}[ 5 ]${CRESET} 其他运维工具 (BBR/SpeedTest/Log)"
    echo -e ""
    echo -e "  ${CBLUE}[ 0 ]${CRESET} 退出脚本"
    echo -e ""
    echo -e "${CBLUE}########################################################${CRESET}"
    echo -n "  请选择操作  [0-5]: "
}

# show application environment menu
function show_app_env_menu() {
    clear

    echo -e "${CBLUE}################################################################${CRESET}"
    echo -e "${CBLUE}#${CCYAN}                         应用环境管理                         ${CBLUE}#${CRESET}"
    echo -e "${CBLUE}################################################################${CRESET}"
    echo ""
    
    echo -e "   ${CBLUE}[ 1 ]${CRESET} Web 环境管理  (Nginx)"
    echo -e "   ${CBLUE}[ 2 ]${CRESET} 数据库环境管理 (MySQL/Redis) "
    echo -e "   ${CBLUE}[ 3 ]${CRESET} 运行时环境管理 (PHP)"
    echo -e "   ${CBLUE}[ 4 ]${CRESET} 一键环境部署 (LNMP)"
    echo ""
    
    echo -e "   ${CBLUE}[ 0 ]${CRESET} 返回上一级 (Back)"
    echo ""
    
    echo -e "${CBLUE}################################################################${CRESET}"
    echo -n "   请选择操作 [0-4]: "
}

function show_web_env_menu() {
    clear

    echo -e "${CBLUE}################################################################${CRESET}"
    echo -e "${CBLUE}#${CCYAN}                         Web 环境管理                         ${CBLUE}#${CRESET}"
    echo -e "${CBLUE}################################################################${CRESET}"
    echo ""
    
    echo -e "   ${CBLUE}[ 1 ]${CRESET} Nginx 管理"
    echo ""
    
    echo -e "   ${CBLUE}[ 0 ]${CRESET} 返回上一级 (Back)"
    echo ""
    
    echo -e "${CBLUE}################################################################${CRESET}"
    echo -n "   请选择操作 [0-1]: "
}

function show_nginx_menu() {
    clear

    echo -e "${CBLUE}################################################################${CRESET}"
    echo -e "${CBLUE}#${CCYAN}                           Nginx 管理                         ${CBLUE}#${CRESET}"
    echo -e "${CBLUE}################################################################${CRESET}"
    echo ""
    
    echo -e "   ${CBLUE}[ 1 ]${CRESET} Nginx 运行管理  ${CGREY}(安装/启动/停止/重启)${CRESET}" 
    echo -e "   ${CBLUE}[ 2 ]${CRESET} 网站站点配置管理   ${CGREY}(虚拟主机/根目录)${CRESET}"
    echo -e "   ${CBLUE}[ 3 ]${CRESET} HTTPS/SSL 配置 ${CGREY}(证书申请与绑定)${CRESET}"
    echo ""
    
    echo -e "   ${CBLUE}[ 0 ]${CRESET} 返回上一级 (Back)"
    echo ""
    
    echo -e "${CBLUE}################################################################${CRESET}"
    echo -n "   请选择操作 [0-5]: "
}

function show_nginx_ops_menu () {
    clear

    echo -e "${CBLUE}################################################################${CRESET}"
    echo -e "${CBLUE}#${CCYAN}                       Nginx 运行管理                        ${CBLUE}#${CRESET}"
    echo -e "${CBLUE}################################################################${CRESET}"
    echo ""
    
    echo -e "   ${CBLUE}[ 1 ]${CRESET} 安装 Nginx"
    echo -e "   ${CBLUE}[ 2 ]${CRESET} 启动 Nginx"
    echo -e "   ${CBLUE}[ 3 ]${CRESET} 停止 Nginx"
    echo -e "   ${CBLUE}[ 4 ]${CRESET} 重启 Nginx"
    echo -e "   ${CBLUE}[ 5 ]${CRESET} 卸载 Nginx"
    echo -e "   ${CBLUE}[ 6 ]${CRESET} 查看 Nginx 状态"
    echo -e "   ${CBLUE}[ 7 ]${CRESET} 测试 Nginx 配置文件"
    echo ""
    
    echo -e "   ${CBLUE}[ 0 ]${CRESET} 返回上一级 (Back)"
    echo ""
    
    echo -e "${CBLUE}################################################################${CRESET}"
}

function show_nginx_sites_management_menu() {
    clear

    echo -e "${CBLUE}################################################################${CRESET}"
    echo -e "${CBLUE}#${CCYAN}                       Nginx 站点配置管理                      ${CBLUE}#${CRESET}"
    echo -e "${CBLUE}################################################################${CRESET}"
    echo ""
    
    echo -e "   ${CBLUE}[ 1 ]${CRESET} 创建新站点"
    echo -e "   ${CBLUE}[ 2 ]${CRESET} 删除站点"
    echo -e "   ${CBLUE}[ 3 ]${CRESET} 列出所有站点"
    echo ""
    
    echo -e "   ${CBLUE}[ 0 ]${CRESET} 返回上一级 (Back)"
    echo ""
    
    echo -e "${CBLUE}################################################################${CRESET}"
    echo -n "   请选择操作 [0-3]: "
}

function show_database_env_menu() {
    clear

    echo -e "${CBLUE}################################################################${CRESET}"
    echo -e "${CBLUE}#${CCYAN}                       数据库环境管理                        ${CBLUE}#${CRESET}"
    echo -e "${CBLUE}################################################################${CRESET}"
    echo ""
    
    echo -e "   ${CBLUE}[ 1 ]${CRESET} MySQL 管理"
    echo -e "   ${CBLUE}[ 2 ]${CRESET} Redis 管理"
    echo ""
    
    echo -e "   ${CBLUE}[ 0 ]${CRESET} 返回上一级 (Back)"
    echo ""
    
    echo -e "${CBLUE}################################################################${CRESET}"
    echo -n "   请选择操作 [0-2]: "
}

function database_env_menu() {
    while true; do
        show_database_env_menu
        local database_env_action
        read -r database_env_action
        
        case $database_env_action in
            1) mysql_menu ;;
            2) redis_menu ;;
            0) break ;;
            *) echo -e "${CWARNING}Invalid option, please try again!${CRESET}" ;;
        esac
    done
}

function show_mysql_menu() {
    clear

    echo -e "${CBLUE}################################################################${CRESET}"
    echo -e "${CBLUE}#${CCYAN}                       MySQL 管理                          ${CBLUE}#${CRESET}"
    echo -e "${CBLUE}################################################################${CRESET}"
    echo ""
    
    echo -e "   ${CBLUE}[ 1 ]${CRESET} 安装 MySQL"
    echo -e "   ${CBLUE}[ 2 ]${CRESET} 启动 MySQL"
    echo -e "   ${CBLUE}[ 3 ]${CRESET} 停止 MySQL"
    echo -e "   ${CBLUE}[ 4 ]${CRESET} 重启 MySQL"
    echo -e "   ${CBLUE}[ 5 ]${CRESET} 卸载 MySQL"
    echo -e "   ${CBLUE}[ 6 ]${CRESET} 查看 MySQL 状态"
    echo ""
    
    echo -e "   ${CBLUE}[ 0 ]${CRESET} 返回上一级 (Back)"
    echo ""
    
    echo -e "${CBLUE}################################################################${CRESET}"
}

function mysql_menu() {
    while true; do
        show_mysql_menu
        local mysql_action
        
        while true; do
            echo -n "   Please select an operation [0-6]: "
            read -r mysql_action
            if validate_number "$mysql_action" 6; then
                break
            else
                echo -e "   ${CWARNING}Invalid input, please try again!${CRESET}"
            fi
        done
        
        . "${OPSKIT_ROOT}/include/mysql.sh"
        case $mysql_action in
            1) handle_mysql_install ;;
            2) start_mysql ;;
            3) stop_mysql ;;
            4) restart_mysql ;;
            5) uninstall_mysql ;;
            6) status_mysql ;;
            0) break ;;
        esac
        pause_on_demand
    done
}

function show_redis_menu() {
    clear

    echo -e "${CBLUE}################################################################${CRESET}"
    echo -e "${CBLUE}#${CCYAN}                       Redis 管理                          ${CBLUE}#${CRESET}"
    echo -e "${CBLUE}################################################################${CRESET}"
    echo ""
    
    echo -e "   ${CBLUE}[ 1 ]${CRESET} 安装 Redis"
    echo -e "   ${CBLUE}[ 2 ]${CRESET} 启动 Redis"
    echo -e "   ${CBLUE}[ 3 ]${CRESET} 停止 Redis"
    echo -e "   ${CBLUE}[ 4 ]${CRESET} 重启 Redis"
    echo -e "   ${CBLUE}[ 5 ]${CRESET} 卸载 Redis"
    echo -e "   ${CBLUE}[ 6 ]${CRESET} 查看 Redis 状态"
    echo ""
    
    echo -e "   ${CBLUE}[ 0 ]${CRESET} 返回上一级 (Back)"
    echo ""
    
    echo -e "${CBLUE}################################################################${CRESET}"
}

function redis_menu() {
    while true; do
        show_redis_menu
        local redis_action
        
        while true; do
            echo -n "   Please select an operation [0-6]: "
            read -r redis_action
            if validate_number "$redis_action" 6; then
                break
            else
                echo -e "   ${CWARNING}Invalid input, please try again!${CRESET}"
            fi
        done
        
        . "${OPSKIT_ROOT}/include/redis.sh"
        case $redis_action in
            1) handle_redis_install ;;
            2) start_redis ;;
            3) stop_redis ;;
            4) restart_redis ;;
            5) uninstall_redis_server ;;
            6) status_redis ;;
            0) break ;;
        esac
        pause_on_demand
    done
}

# 安装 PHP
function handle_php_install() {
    . "${OPSKIT_ROOT}/include/php.sh"
    local php_version php_install_dir fpm_port
    
    php_version=$(select_version "PHP" '^php[0-9]+_ver=') || return 1
    
    # 获取安装目录
    local default_dir="/usr/local/php${php_version//./}"
    echo -n "Install directory [default: $default_dir]: "
    read -r php_install_dir
    php_install_dir=${php_install_dir:-$default_dir}
    
    # 获取 FPM 端口
    while true; do
        echo -n "FPM port [default: 9000]: "
        read -r fpm_port
        fpm_port=${fpm_port:-9000}
        
        if [[ "$fpm_port" =~ ^[0-9]+$ ]] && [ "$fpm_port" -ge 1024 ] && [ "$fpm_port" -le 65535 ]; then
            break
        else
            echo -e "${CWARNING}Invalid port number (1024-65535)!${CEND}"
        fi
    done
    
    install_php "$php_version" "$php_install_dir" "$fpm_port"
}

function nginx_sites_management_menu() {
    while true; do
        show_nginx_sites_management_menu
        local nginx_sites_action
        read -r nginx_sites_action
        
        case $nginx_sites_action in
            1) create_nginx_site ;;
            2) delete_nginx_site ;;
            3) list_nginx_sites ;;
            0) break ;;
            *) echo -e "${CWARNING}Invalid option, please try again!${CRESET}" ;;
        esac
    done
}

# 应用环境配置菜单
function app_env_menu() {
    while true; do
        show_app_env_menu
        local app_env_action
        read -r app_env_action
        
        case $app_env_action in
            1) web_env_menu ;;
            2) database_env_menu ;;
            3) handle_php_install ;;
            0) break ;;
            *) echo -e "${CWARNING}Invalid option, please try again!${CRESET}" ;;
        esac
    done
}

# Web 环境配置菜单
function web_env_menu() {
    while true; do
        show_web_env_menu
        local web_env_action
        read -r web_env_action
        
        case $web_env_action in
            1) nginx_menu ;;
            0) break ;;
            *) echo -e "${CWARNING}Invalid option, please try again!${CRESET}" ;;
        esac
    done
}

# Nginx 运行管理菜单
function nginx_ops_menu() {
    while true; do
        show_nginx_ops_menu
        local nginx_ops_action
        
        while true; do
            echo -n "   Please select an operation [0-7]: "
            read -r nginx_ops_action
            if validate_number "$nginx_ops_action" 7; then
                break
            else
                echo -e "   ${CWARNING}Invalid input, please try again!${CRESET}"
            fi
        done
        
        . "${OPSKIT_ROOT}/include/nginx.sh"
        case $nginx_ops_action in
            1) handle_nginx_install ;;
            2) start_nginx ;;
            3) stop_nginx ;;
            4) restart_nginx ;;
            5) uninstall_nginx ;;
            6) status_nginx ;;
            7) test_nginx_config ;;
            0) break ;;
        esac
        pause_on_demand
    done
}

# Nginx 管理菜单
function nginx_menu() {
    while true; do
        show_nginx_menu
        local nginx_action
        read -r nginx_action
        
        case $nginx_action in
            1) nginx_ops_menu ;;
            2) manage_nginx_sites ;;
            3) configure_nginx_ssl ;;
            0) break ;;
            *) echo -e "${CWARNING}Invalid option, please try again!${CRESET}" ;;
        esac
    done
}

# 主循环
function main() {
    while true; do
        show_main_menu
        local main_action
        while true; do
            read -r main_action
            if validate_number "$main_action" 1; then
                break
            else
                echo -e "  ${CWARNING} 无效输入, 请确认后重新输入 ${CRESET}"
                echo -n "  请选择操作  [0-1]: "
            fi
        done

        case $main_action in
            0) echo "Exiting..."; exit 0 ;;
            1) app_env_menu ;;
            *) echo -e "  ${CWARNING} 无效输入, 请确认后重新输入 [0-5]${CRESET}" ;;
        esac
    done
}

trap 'echo -e "${CWARNING}An error occurred. Exiting...${CRESET}"; exit 1' ERR

main
