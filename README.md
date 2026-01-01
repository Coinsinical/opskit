# 🚀 OpsKit 服务器运维工具箱

![Platform](https://img.shields.io/badge/Platform-Linux-blue?logo=linux) ![License](https://img.shields.io/badge/License-Apache%202.0-green) ![Bash](https://img.shields.io/badge/Language-Bash-4EAA25?logo=gnu-bash&logoColor=white)

> 刚买的 VPS 不知从何下手？想建站不想手动编译？想玩 Docker 嫌配置麻烦？
> 
> **OpsKit** 专为**个人开发者、中小网站站长**量身打造，帮你一键搞定。告别繁琐的手动编译与零散的配置脚本，**一行命令，交互操作，构建安全、高效的生产级基础设施**。你只需要运行脚本，选择你想要的功能，剩下的交给 OpsKit！


### ⚠️ 适用场景
*   ✅ **推荐**：个人博客、论坛、测试环境、学习 Linux、配置闲置/低配 VPS。
*   ❌ **不建议**：大型商业系统、高并发企业级生产环境（建议使用 Ansible/K8s 等专业工具）。

## ✨ 核心特性

*   **🛡 全维度安全加固**：内置 SSH 端口修改、Fail2Ban 防爆破、防火墙配置等安全策略，让服务器在“裸奔”前穿上铠甲。
*   **🐳 容器化生态原生支持**：不止安装 Docker，更集成各类常用容器操作，一键构建云原生底座。
*   **⚡️ 系统级深度调优**：集成 TCP BBR 拥塞控制、Swap 智能配置、软件源镜像加速等工具，优化使用体验。
*   **🛠 模块化应用环境**：支持 Nginx, MySQL, PHP, Redis 等主流软件的**源码编译安装**，灵活适配多版本需求。
*   **🖥 沉浸式交互体验**：精心设计的全彩 CLI 菜单与清晰的进度反馈，让枯燥的运维操作变得直观且可控。

## 🧩 功能菜单

脚本完全菜单化操作，即插即用：

### 1. 🏗 建站环境 (Web Stack)

| 组件 | 版本/说明 | 亮点 |
| :--- | :--- | :--- |
| **Nginx** | `1.28.0` | 源码编译，高性能 |
| **MySQL** | `8.0+` | 支持极速安装与编译安装 |
| **PHP** | `5.6` - `8.x` | 多版本支持，老程序新程序都能跑 |
| **Redis** | Latest | 缓存神器 |

### 2. 🐳 玩转 Docker (Container)
*   **Docker Engine**: 一键安装最新版引擎。
*   **Docker Compose**: 自动安装编排工具。
*   **Portainer**: 部署可视化管理面板，**小白福音**。

### 3. 🛡 安全与系统优化 (System & Security)
| 类别 | 功能说明 |
| :--- | :--- |
| **安全加固** | SSH 端口修改 (防扫描)、**Fail2Ban** (自动封禁)、防火墙配置 |
| **性能优化** | **TCP BBR** (科学提高网速)、**Swap** (合理增加虚拟内存) |
| **基础配置** | 软件源加速 (自动替换源)、时区校正 (解决各类时间问题) |


## 🛠️ 快速开始

### 前置要求
*   **OS**: CentOS / RedHat / Debian / Ubuntu (x86_64/aarch64)
*   **User**: Root 用户权限
*   **Network**: 正常的互联网连接

### 极速部署

1.  **获取代码**
    ```bash
    git clone https://github.com/your-username/opskit.git
    cd opskit
    ```

2.  **个性化配置（可选）**
    如有特殊路径需求，请编辑 `options.conf`：
    ```bash
    vi options.conf
    # 可调整 install_dir (安装目录), data_dir (数据目录) 等参数
    ```

3.  **启动运维工具箱**
    ```bash
    sudo bash opskit.sh
    ```

4.  **交互式选择**
    脚本启动后将展示主菜单，输入对应数字即可开始操作：
    ```text
    [ 1 ] 应用环境管理 (Web/Database/Runtime)
    [ 2 ] 容器环境管理 (Docker/Compose/Portainer)
    [ 3 ] 安全加固配置 (Firewall/Fail2Ban/SSH)
    ...
    ```

## ⚙️ 目录结构说明

为了保持轻量，本项目采用扁平化的配置管理：

*   **`opskit.sh`**: 🚀 **主程序入口**，所有操作由此开始。
*   **`options.conf`**: ⚙️ **全局配置文件**，管理安装路径与核心参数。
*   **`versions.txt`**: 📝 **版本控制文件**，集中管理软件版本号。
*   **`config/`**: 存放 Nginx、MySQL 等服务的默认模板配置。
*   **`include/`**: 功能实现脚本库。

## 🙌 致谢与参考

OpsKit 的诞生离不开开源社区的滋养，特别感谢以下项目提供的灵感与参考：

*   **[OneinStack](https://oneinstack.com/)**: 本项目的架构设计深受 OneinStack 启发，致敬其对 LNMP 生态的贡献。
*   **Open Source Community**: 感谢 Nginx, MySQL, PHP, Redis, Docker 等软件背后的所有贡献者。

## 📝 许可证

本项目基于 **[Apache License 2.0](LICENSE)** 开源。

您拥有自由使用、修改、分发及商业使用的权利，但请保留原始版权声明。
> ⚠️ **免责声明**：本项目涉及的第三方软件（如 Oracle MySQL）可能受其独立许可证约束，请用户在使用前自行核实。
