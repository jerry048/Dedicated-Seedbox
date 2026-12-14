# Update the managed seedboxctl runtime independently of installed components.

if [[ -n "${SEEDBOX_CORE_UPDATE_SOURCED:-}" ]]; then
  return 0
fi
readonly SEEDBOX_CORE_UPDATE_SOURCED=1

update::usage() {
  printf '%s\n' '  seedboxctl update'
  printf '%s\n' "$(ui::tr '从官方仓库更新受管运行时。' 'Update the managed runtime from the official repository.')"
}

update::cli() {
  args::parse_for none "$@" || return $?
  if args::has help; then
    update::usage
    return 0
  fi
  update::runtime
}

update::valid_version() {
  [[ "$1" =~ ^V(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]
}

update::stage() {
  local base="$1" work="$2"
  # Use the new installer's file list so it can add or remove runtime files.
  runtime_fetch "${base}/Install.sh" "${work}/Install.sh" https || return $?
  env -u BASH_ENV -u ENV bash --noprofile --norc -s -- "${work}/Install.sh" "${base}" "${work}/runtime" <<'BASH'
set -Eeuo pipefail
IFS=$'\n\t'
source "$1"
download_runtime_tree "$2" "$3" https
runtime_tree_owned "$3"
while IFS= read -r file; do
  case "${file}" in
    *.bash | *.sh | bin/seedboxctl) bash -n "$3/${file}" ;;
  esac
done < <(runtime_files)
BASH
}

update::exchange() {
  python3 -I - "$@" <<'PY'
import ctypes
import os
import sys

at_fdcwd = -100
rename_exchange = 2
libc = ctypes.CDLL(None, use_errno=True)
renameat2 = libc.renameat2
renameat2.argtypes = (
    ctypes.c_int,
    ctypes.c_char_p,
    ctypes.c_int,
    ctypes.c_char_p,
    ctypes.c_uint,
)
if renameat2(
    at_fdcwd,
    os.fsencode(sys.argv[1]),
    at_fdcwd,
    os.fsencode(sys.argv[2]),
    rename_exchange,
) != 0:
    sys.exit(os.strerror(ctypes.get_errno()))
PY
}

update::runtime() (
  local parent work commit base latest installed
  parent="$(dirname -- "${SEEDBOX_ROOT}")" || return $?
  if [[ ! -O "${SEEDBOX_ROOT}" || ! -w "${parent}" ]]; then
    ui::error "$(ui::tr '请以安装此 seedboxctl 运行时的账号执行更新。' 'Run update as the account that installed this seedboxctl runtime.')"
    return 1
  fi
  source "${SEEDBOX_ROOT}/Install.sh"
  if ! runtime_tree_owned "${SEEDBOX_ROOT}" || ! runtime_tree_complete "${SEEDBOX_ROOT}"; then
    ui::error "$(ui::tr 'update 仅支持 Install.sh 部署的受管运行时。' 'Update requires a managed runtime deployed by Install.sh.')"
    return 1
  fi
  command -v python3 >/dev/null || {
    ui::error "$(ui::tr '更新运行时需要 Python 3。' 'Python 3 is required to update the runtime.')"
    return 1
  }
  update::valid_version "${SEEDBOX_VERSION}" || return 1

  work="$(mktemp -d "${SEEDBOX_ROOT}.update.XXXXXX")" || return $?
  trap 'rm -rf --one-file-system -- "${work}"' EXIT
  # Read the version and every runtime file from the same upstream commit.
  if ! runtime_fetch 'https://api.github.com/repos/jerry048/Dedicated-Seedbox/commits/main' "${work}/commit.json" https \
    || ! commit="$(python3 -I -c 'import json, sys; print(json.load(sys.stdin)["sha"])' <"${work}/commit.json")" \
    || [[ ! "${commit}" =~ ^[0-9a-f]{40}$ ]]; then
    ui::error "$(ui::tr '无法确定官方运行时的提交。' 'Could not resolve the official runtime commit.')"
    return 1
  fi
  base="https://raw.githubusercontent.com/jerry048/Dedicated-Seedbox/${commit}"
  if ! runtime_fetch "${base}/VERSION" "${work}/VERSION" https \
    || ! latest="$(cat -- "${work}/VERSION")" \
    || ! update::valid_version "${latest}"; then
    ui::error "$(ui::tr '无法读取有效的官方运行时版本。' 'Could not read a valid official runtime version.')"
    return 1
  fi
  if [[ "${latest}" == "${SEEDBOX_VERSION}" ]]; then
    ui::success "$(ui::tr "seedboxctl 已是最新版本：${latest}" "seedboxctl is already up to date (${latest}).")"
    return 0
  fi
  if [[ "$(printf '%s\n' "${SEEDBOX_VERSION}" "${latest}" | LC_ALL=C sort -V | tail -n 1)" != "${latest}" ]]; then
    ui::info "$(ui::tr "当前版本 ${SEEDBOX_VERSION} 高于官方版本 ${latest}。" "Installed version ${SEEDBOX_VERSION} is newer than upstream ${latest}.")"
    return 0
  fi

  ui::info "$(ui::tr "正在下载 seedboxctl ${latest}…" "Downloading seedboxctl ${latest}…")"
  if ! update::stage "${base}" "${work}" \
    || ! installed="$("${work}/runtime/bin/seedboxctl" version)" \
    || [[ "${installed}" != "seedboxctl ${latest}" ]]; then
    ui::error "$(ui::tr '新运行时未通过下载或验证检查。' 'The new runtime failed download or validation.')"
    return 1
  fi
  chmod 0755 -- "${work}/runtime" || return $?

  # After the exchange, the staging path contains the previous runtime.
  # Keep it even if the process is interrupted at the point of activation.
  trap - EXIT
  if ! update::exchange "${work}/runtime" "${SEEDBOX_ROOT}"; then
    ui::error "$(ui::tr "无法切换运行时；请检查 ${work}/runtime。" "Could not exchange runtime directories; inspect ${work}/runtime.")"
    return 1
  fi
  ui::success "$(ui::tr "seedboxctl 已从 ${SEEDBOX_VERSION} 更新至 ${latest}。" "Updated seedboxctl from ${SEEDBOX_VERSION} to ${latest}.")"
  ui::kv "$(ui::tr '原运行时备份' 'Previous runtime')" "${work}/runtime"
)
