if [[ -n "${SEEDBOX_CORE_BOOTSTRAP_SOURCED:-}" ]]; then
  return 0
fi
readonly SEEDBOX_CORE_BOOTSTRAP_SOURCED=1

: "${SEEDBOX_ROOT:=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)}"
IFS= read -r SEEDBOX_VERSION <"${SEEDBOX_ROOT}/VERSION"
readonly SEEDBOX_VERSION

source "${SEEDBOX_ROOT}/lib/core/log.bash"
source "${SEEDBOX_ROOT}/lib/core/args.bash"
source "${SEEDBOX_ROOT}/lib/core/validate.bash"
source "${SEEDBOX_ROOT}/lib/core/detect.bash"
source "${SEEDBOX_ROOT}/lib/core/fs.bash"
source "${SEEDBOX_ROOT}/lib/core/state.bash"
source "${SEEDBOX_ROOT}/lib/core/storage.bash"
source "${SEEDBOX_ROOT}/lib/core/hardware.bash"
source "${SEEDBOX_ROOT}/lib/core/download.bash"
source "${SEEDBOX_ROOT}/lib/core/apt.bash"
source "${SEEDBOX_ROOT}/lib/core/user.bash"
source "${SEEDBOX_ROOT}/lib/core/ports.bash"
source "${SEEDBOX_ROOT}/lib/core/systemd.bash"
source "${SEEDBOX_ROOT}/lib/core/secrets.bash"
source "${SEEDBOX_ROOT}/lib/core/diagnose.bash"
source "${SEEDBOX_ROOT}/lib/core/runner.bash"
source "${SEEDBOX_ROOT}/lib/core/public_ip.bash"

for _seedbox_component in "${SEEDBOX_ROOT}"/lib/components/*.bash; do
  [[ -r "${_seedbox_component}" ]] && source "${_seedbox_component}"
done
unset _seedbox_component

for _seedbox_profile in "${SEEDBOX_ROOT}"/lib/profiles/*.bash; do
  [[ -r "${_seedbox_profile}" ]] && source "${_seedbox_profile}"
done
unset _seedbox_profile

source "${SEEDBOX_ROOT}/lib/core/status.bash"
source "${SEEDBOX_ROOT}/lib/core/logs.bash"
source "${SEEDBOX_ROOT}/lib/core/update.bash"

seedbox::version() {
  printf 'seedboxctl %s\n' "${SEEDBOX_VERSION}"
}

seedbox::usage() {
  printf 'seedboxctl - Dedicated-Seedbox %s\n\n' "${SEEDBOX_VERSION}"
  if ui::zh; then
    cat <<'USAGE'
用法：
  seedboxctl install --profile {dedicated|shared} [OPTIONS]
  seedboxctl update
  seedboxctl qbittorrent {add-user|install-self|restart|upgrade|uninstall|status|logs} [OPTIONS]
  seedboxctl deluge {install|add-user|restart|upgrade|uninstall|build-runtime|status|logs} [OPTIONS]
  seedboxctl autobrr {install|restart|upgrade|uninstall|status|logs} [OPTIONS]
  seedboxctl autoremove-torrents {install|restart|upgrade|uninstall|status|logs} [OPTIONS]
  seedboxctl vertex {install|restart|upgrade|uninstall|status|logs} [OPTIONS]
  seedboxctl docker {install|restart|uninstall|status|logs} [OPTIONS]
  seedboxctl tuning {apply|restart|uninstall|status|logs} [OPTIONS]
  seedboxctl bbr {install|uninstall|status|logs} [OPTIONS]
  seedboxctl status [--json] [--check]
  seedboxctl logs COMPONENT [OPTIONS]
  seedboxctl logs installer [--run RUN_ID] [--step STEP_ID] [OPTIONS]
  seedboxctl list qbittorrent
  seedboxctl version

大写单词为占位符，[...] 表示可选，{a|b} 表示选一个值。
所有命令均可在 seedboxctl 后指定 --lang LANG（en|zh-CN）。

示例：
  seedboxctl --lang zh-CN install \
    --profile dedicated \
    --components qbittorrent \
    --user jerry048 \
    --password-stdin \
    --cache 3072 \
    --qb-version 5.3.1 \
    --libtorrent-version v2.1.3 \
    --web-port 8080 \
    --incoming-port 45000 \
    --source static

  seedboxctl --lang zh-CN qbittorrent add-user \
    --user alice \
    --password-stdin \
    --source distro \
    --web-port 8081 \
    --incoming-port 45001

  seedboxctl --lang zh-CN qbittorrent install-self \
    --password-stdin \
    --source static \
    --qb-version 5.3.1 \
    --libtorrent-version v2.1.3 \
    --web-port 8080 \
    --incoming-port 45000 \
    --service-mode auto

  seedboxctl --lang zh-CN qbittorrent upgrade \
    --user alice \
    --source distro
  seedboxctl --lang zh-CN qbittorrent uninstall --user alice

  seedboxctl --lang zh-CN deluge add-user \
    --user delugeuser \
    --password-stdin \
    --deluge-version 2.2.0 \
    --deluge-libtorrent-version 2.0.16

Deluge 1.3.15/1.1.14 仍为默认，属于已停止维护的旧版；详情见 deluge --help。
USAGE
  else
    cat <<'USAGE'
Usage:
  seedboxctl install --profile {dedicated|shared} [OPTIONS]
  seedboxctl update
  seedboxctl qbittorrent {add-user|install-self|restart|upgrade|uninstall|status|logs} [OPTIONS]
  seedboxctl deluge {install|add-user|restart|upgrade|uninstall|build-runtime|status|logs} [OPTIONS]
  seedboxctl autobrr {install|restart|upgrade|uninstall|status|logs} [OPTIONS]
  seedboxctl autoremove-torrents {install|restart|upgrade|uninstall|status|logs} [OPTIONS]
  seedboxctl vertex {install|restart|upgrade|uninstall|status|logs} [OPTIONS]
  seedboxctl docker {install|restart|uninstall|status|logs} [OPTIONS]
  seedboxctl tuning {apply|restart|uninstall|status|logs} [OPTIONS]
  seedboxctl bbr {install|uninstall|status|logs} [OPTIONS]
  seedboxctl status [--json] [--check]
  seedboxctl logs COMPONENT [OPTIONS]
  seedboxctl logs installer [--run RUN_ID] [--step STEP_ID] [OPTIONS]
  seedboxctl list qbittorrent
  seedboxctl version

Uppercase words are metavariables, [...] is optional, {a|b} means choose one.
Every command accepts --lang LANG (en|zh-CN) immediately after seedboxctl.

Examples:
  seedboxctl install \
    --profile dedicated \
    --components qbittorrent \
    --user jerry048 \
    --password-stdin \
    --cache 3072 \
    --qb-version 5.3.1 \
    --libtorrent-version v2.1.3 \
    --web-port 8080 \
    --incoming-port 45000 \
    --source static

  seedboxctl qbittorrent add-user \
    --user alice \
    --password-stdin \
    --source distro \
    --web-port 8081 \
    --incoming-port 45001

  seedboxctl qbittorrent install-self \
    --password-stdin \
    --source static \
    --qb-version 5.3.1 \
    --libtorrent-version v2.1.3 \
    --web-port 8080 \
    --incoming-port 45000 \
    --service-mode auto

  seedboxctl qbittorrent upgrade \
    --user alice \
    --source distro
  seedboxctl qbittorrent uninstall --user alice

  seedboxctl deluge add-user \
    --user delugeuser \
    --password-stdin \
    --deluge-version 2.2.0 \
    --deluge-libtorrent-version 2.0.16

Deluge 1.3.15/1.1.14 remains the unsupported legacy default; see deluge --help.
USAGE
  fi
}

seedbox::install_unexpected_args() {
  local unexpected first component_name
  unexpected="$(args::format_positionals)"
  first="${POSITIONAL[0]:-}"

  ui::error "$(ui::tr "install 不接受位置参数：${unexpected}" "install does not accept positional arguments: ${unexpected}")"

  case "${first}" in
    qb | qbittorrent)
      ui::error "$(ui::tr "安装 qBittorrent 请使用：" "To install qBittorrent, use:")"
      ui::error "  seedboxctl qbittorrent add-user --user USER --password-stdin"
      ui::error "  seedboxctl install --profile dedicated --components qbittorrent --user USER --password-stdin"
      ;;
    vertex)
      ui::error "$(ui::tr "安装 Vertex 请使用：" "To install Vertex, use:")"
      ui::error "  seedboxctl vertex install --user WEBUI_USER --password-stdin"
      ui::error "  seedboxctl install --profile dedicated --components vertex --user WEBUI_USER --password-stdin"
      ;;
    autobrr | autoremove-torrents | autoremove_torrents | tuning | bbr | docker)
      component_name="${first//_/-}"
      ui::error "$(ui::tr "安装组件请使用组件子命令或 --components：" "To install a component, use the component subcommand or --components:")"
      ui::error "  seedboxctl ${component_name} install"
      ui::error "  seedboxctl install --profile dedicated --components ${component_name} ..."
      ;;
    *)
      ui::error "$(ui::tr "请使用 --components 指定要安装的组件。" "Use --components to choose install components.")"
      ui::error "  seedboxctl install --profile dedicated --components qbittorrent,vertex --user USER --password-stdin"
      ;;
  esac

  return 2
}

seedbox::install() {
  args::parse_for install "$@" || return $?
  args::has help && {
    seedbox::usage
    return 0
  }
  if ((${#POSITIONAL[@]} > 0)); then
    seedbox::install_unexpected_args
    return $?
  fi
  if args::has rootless && [[ ${EUID:-$(id -u)} -eq 0 ]]; then
    if declare -F qbittorrent::reject_rootless_as_root >/dev/null; then
      qbittorrent::reject_rootless_as_root
    else
      ui::error "$(ui::tr "rootless qBittorrent 不能以 root/sudo 运行。" "Rootless qBittorrent cannot be run as root/sudo.")"
    fi
    return 2
  fi
  local profile
  profile="$(args::get profile dedicated)"
  case "${profile}" in
    dedicated) profiles::dedicated_install "$@" ;;
    shared) profiles::shared_install "$@" ;;
    *)
      ui::error "$(ui::tr "未知 profile：${profile}" "Unknown profile: ${profile}")"
      return 2
      ;;
  esac
}

seedbox::list() {
  local what="${1:-}"
  [[ $# -gt 0 ]] && shift || true
  args::parse_for none "$@" || return $?
  case "${what}" in
    qbittorrent | qb) qbittorrent::list_available ;;
    *)
      ui::error "$(ui::tr "未知列表目标：${what:-missing}" "Unknown list target: ${what:-missing}")"
      return 2
      ;;
  esac
}

seedbox::apply_global_options() {
  local -a remaining=()
  while (($#)); do
    case "$1" in
      --lang)
        if (($# < 2)); then
          ui::error "$(ui::tr "选项 --lang 需要一个值" "Option --lang requires a value")"
          return 2
        fi
        ui::set_lang "$2" || return $?
        shift 2
        ;;
      --lang=*)
        ui::set_lang "${1#*=}" || return $?
        shift
        ;;
      *)
        remaining+=("$1")
        shift
        ;;
    esac
  done
  SEEDBOX_BOOTSTRAP_ARGS=("${remaining[@]}")
}

seedbox::bootstrap() {
  local -a SEEDBOX_BOOTSTRAP_ARGS=()
  seedbox::apply_global_options "$@" || return $?
  set -- "${SEEDBOX_BOOTSTRAP_ARGS[@]}"
  local cmd="${1:-help}"
  [[ $# -gt 0 ]] && shift || true
  case "${cmd}" in
    install) seedbox::install "$@" ;;
    update) update::cli "$@" ;;
    qbittorrent | qb) qbittorrent::cli "$@" ;;
    deluge) deluge::cli "$@" ;;
    autobrr)
      if declare -F autobrr::cli >/dev/null; then autobrr::cli "$@"; else
        ui::error "$(ui::tr "当前运行环境中没有 autobrr 组件。" "autobrr component is not installed in this runtime.")"
        return 2
      fi
      ;;
    autoremove-torrents | autoremove_torrents)
      if declare -F autoremove_torrents::cli >/dev/null; then autoremove_torrents::cli "$@"; else
        ui::error "$(ui::tr "当前运行环境中没有 autoremove-torrents 组件。" "autoremove-torrents component is not installed in this runtime.")"
        return 2
      fi
      ;;
    vertex)
      if declare -F vertex::cli >/dev/null; then vertex::cli "$@"; else
        ui::error "$(ui::tr "当前运行环境中没有 Vertex 组件。" "vertex component is not installed in this runtime.")"
        return 2
      fi
      ;;
    docker)
      if declare -F docker::cli >/dev/null; then docker::cli "$@"; else
        ui::error "$(ui::tr "当前运行环境中没有 Docker 组件。" "docker component is not installed in this runtime.")"
        return 2
      fi
      ;;
    tuning)
      if declare -F tuning::cli >/dev/null; then tuning::cli "$@"; else
        ui::error "$(ui::tr "当前运行环境中没有 tuning 组件。" "tuning component is not installed in this runtime.")"
        return 2
      fi
      ;;
    bbr)
      if declare -F bbr::cli >/dev/null; then bbr::cli "$@"; else
        ui::error "$(ui::tr "当前运行环境中没有 BBR 组件。" "bbr component is not installed in this runtime.")"
        return 2
      fi
      ;;
    status) status::all "$@" ;;
    logs) status::logs "$@" ;;
    list) seedbox::list "$@" ;;
    version | --version | -V)
      args::parse_for none "$@" || return $?
      seedbox::version
      ;;
    help | --help | -h)
      args::parse_for none "$@" || return $?
      seedbox::usage
      ;;
    *)
      ui::error "$(ui::tr "未知命令：${cmd}" "Unknown command: ${cmd}")"
      seedbox::usage
      return 2
      ;;
  esac
}
