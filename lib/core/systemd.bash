# systemd helpers.

if [[ -n "${SEEDBOX_CORE_SYSTEMD_SOURCED:-}" ]]; then
  return 0
fi
readonly SEEDBOX_CORE_SYSTEMD_SOURCED=1

systemd::require() {
  if ! detect::has_systemd; then
    ui::error "systemd was not detected. Use --service-mode screen or --service-mode daemon for qBittorrent, or run on a systemd host."
    return 1
  fi
}

systemd::daemon_reload() {
  systemctl daemon-reload
}

systemd::enable_now() {
  local unit="$1"
  systemctl enable --now "${unit}"
}

systemd::restart() {
  systemctl restart "$@"
}

systemd::require_recorded_unit() {
  local component="$1" id="$2" field="$3" unit="$4" path
  path="$(state::path "${component}" "${id}")" || return $?
  if ! fs::assert_privileged_path "${path}" || ! status::read_state "${path}" \
    || [[ "${STATUS_STATE[${field}]:-}" != "${unit}" ]]; then
    ui::error "$(ui::tr "找不到 ${unit} 的有效受管记录。" "No valid managed unit record found for ${unit}.")"
    return 1
  fi
}

systemd::stop_disable() {
  local unit="$1"
  systemctl stop "${unit}" || return $?
  systemctl disable "${unit}" || return $?
}

systemd::is_active() {
  local unit="$1"
  systemctl is-active --quiet "${unit}"
}

systemd::journal_cmd() {
  local unit="$1"
  printf 'journalctl -u %s -n 200 --no-pager\n' "${unit}"
}

systemd::write_unit() {
  local unit="$1"
  fs::write_file "/etc/systemd/system/${unit}" 0644 root root || return $?
  systemd::daemon_reload
}
