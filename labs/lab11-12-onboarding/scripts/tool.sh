#!/usr/bin/env bash
set -euo pipefail
trap 'echo "tool.sh: error on line $LINENO" >&2' ERR

usage() {
  echo "Usage: tool.sh [entry] [username]"
  echo "  disk           disk usage"
  echo "  users          who is logged on"
  echo "  check NAME     show one account and its groups"
  echo "  newuser NAME   onboard a new employee (run with sudo)"
  echo "  -h             show this help"
}

bad_call() {
  echo "tool.sh: $1" >&2
  usage >&2
  exit 2
}

check_name() {
  local entry="$1"
  local user="$2"
  if [[ -z "$user" ]]; then
    bad_call "give a user name, for example: tool.sh $entry dabenova"
  fi
  if [[ ! "$user" =~ ^[a-z][a-z0-9]{2,15}$ ]]; then
    bad_call "user name must be 3-16 lowercase letters or digits, got '$user'"
  fi
}

show_disk() {
  df -h
}

show_users() {
  # who prints nothing on this Ubuntu, so loginctl is added
  who
  loginctl list-sessions --no-pager
}

check_user() {
  local user="$1"
  check_name check "$user"
  if ! id "$user" 2>/dev/null; then
    echo "tool.sh: account '$user' does not exist" >&2
    exit 1
  fi
}

new_user() {
  local user="$1"
  check_name newuser "$user"
  if [[ "$EUID" -ne 0 ]]; then
    echo "tool.sh: newuser needs root, run it with sudo" >&2
    exit 1
  fi
  if id "$user" &>/dev/null; then
    echo "tool.sh: account '$user' already exists - nothing changed" >&2
    exit 3
  fi
  getent group staff >/dev/null || groupadd staff
  useradd -m -s /bin/bash -G staff "$user"
  chmod 750 "/home/$user"
  passwd "$user"
  chage -d 0 "$user"
  echo "tool.sh: account '$user' created"
}

menu() {
  local choice user
  echo "1) Disk usage"
  echo "2) Who is logged on"
  echo "3) Show one account and its groups"
  echo "4) Onboard a new employee"
  read -r -p "Choose: " choice
  case "$choice" in
    1) show_disk ;;
    2) show_users ;;
    3) read -r -p "User name: " user
       check_user "$user" ;;
    4) read -r -p "User name: " user
       new_user "$user" ;;
    *) bad_call "'$choice' is not in the menu" ;;
  esac
}

case "${1:-}" in
  "") menu ;;
  disk) show_disk ;;
  users) show_users ;;
  check) check_user "${2:-}" ;;
  newuser) new_user "${2:-}" ;;
  -h) usage ;;
  *) bad_call "'$1' is not an entry. Use disk, users, check or newuser." ;;
esac
