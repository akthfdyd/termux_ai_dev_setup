#!/data/data/com.termux/files/usr/bin/bash
# termux_bootstrap.sh — Termux 에서 proot Ubuntu 진입 직전까지의 준비를 자동화한다.
#
# ⚠️ Ubuntu 안이 아니라 **Termux 셸**에서 실행한다.
#
# 사용법 (Termux):
#   curl -fsSL https://raw.githubusercontent.com/akthfdyd/termux_ai_dev_setup/main/termux_bootstrap.sh | bash
#   (curl 이 없으면 먼저: pkg install -y curl)
#
# 하는 일 (멱등 — 재실행해도 안전):
#   1. 저장소 갱신(update/upgrade) + proot-distro 설치 + Ubuntu 설치 (질문 없이 자동 진행)
#   2. ~/.bashrc 에 'ubuntu' alias + Termux 시작 3초 뒤 Ubuntu 자동 진입(Ctrl+C 로 취소) 등록
#      (마커 블록이 이미 있으면 건너뜀)
#   3. Ubuntu 안에서 install.sh(개발환경 설치)를 자동 실행
#   4. 완료되면 Ubuntu 로 진입
#
# 환경변수:
#   SKIP_INSTALL=1 Ubuntu 안 install.sh 자동 실행을 건너뜀
#   SKIP_ENTER=1   설치 끝난 뒤 Ubuntu 로 진입하지 않음
#   DISTRO=ubuntu  설치/진입할 proot-distro 이름
set -u

DISTRO="${DISTRO:-ubuntu}"
BASHRC="$HOME/.bashrc"
MARKER="# [termux_bootstrap ubuntu autoenter]"
INSTALL_URL="https://raw.githubusercontent.com/akthfdyd/termux_ai_dev_setup/main/install.sh"

log()  { printf '\033[1;36m[bootstrap]\033[0m %s\n' "$*"; }
fail() { printf '\033[1;31m[bootstrap] 오류:\033[0m %s\n' "$*" >&2; exit 1; }

# --- 0. 환경 확인 ---------------------------------------------------------
command -v pkg >/dev/null 2>&1 || fail "Termux 셸에서 실행해야 한다 (pkg 명령 없음). 이미 Ubuntu 안이라면 이 스크립트는 필요 없다."

# --- 1. 저장소 갱신 + proot-distro + Ubuntu 설치 ---------------------------
log "1/4 패키지 저장소 갱신 중... (설정 파일 질문은 기존 설정 유지로 자동 처리)"
export DEBIAN_FRONTEND=noninteractive
APT_OPTS=(-y -o Dpkg::Options::=--force-confold -o Dpkg::Options::=--force-confdef)
apt-get update "${APT_OPTS[@]}" || fail "저장소 갱신 실패 (네트워크 확인, 필요하면 termux-change-repo 로 미러 변경)"
apt-get upgrade "${APT_OPTS[@]}" || fail "패키지 업그레이드 실패"
apt-get install "${APT_OPTS[@]}" proot-distro curl || fail "proot-distro 설치 실패"

ROOTFS="${PREFIX:-/data/data/com.termux/files/usr}/var/lib/proot-distro/installed-rootfs/$DISTRO"
if [ -d "$ROOTFS" ] && [ -n "$(ls -A "$ROOTFS" 2>/dev/null)" ]; then
  log "$DISTRO 는 이미 설치되어 있다 — 건너뜀"
else
  log "$DISTRO 설치 중... ⏳ 굉장히 오래 걸린다(수십 분). 멈춘 게 아니니 끝날 때까지 기다릴 것."
  proot-distro install "$DISTRO" || fail "$DISTRO 설치 실패 (중단됐다면 'proot-distro remove $DISTRO' 후 재실행)"
fi

# --- 2. .bashrc: alias + 3초 뒤 자동 진입 ----------------------------------
if grep -qF "$MARKER" "$BASHRC" 2>/dev/null; then
  log "2/4 .bashrc 에 이미 등록되어 있다 — 건너뜀"
else
  log "2/4 .bashrc 에 alias + 자동 진입 등록"
  cat >> "$BASHRC" <<EOF

$MARKER
alias ubuntu='proot-distro login $DISTRO'
__ubuntu_autoenter() {
  # Termux 셸(대화형)에서만. Ctrl+C 를 누르면 sleep 이 중단되어 진입하지 않는다.
  [ -n "\${TERMUX_VERSION:-}" ] || [ -d /data/data/com.termux ] || return 0
  command -v proot-distro >/dev/null 2>&1 || return 0
  case \$- in *i*) ;; *) return 0 ;; esac
  local i
  for i in 3 2 1; do
    printf '\r$DISTRO 자동 진입까지 %s초... (Ctrl+C 로 취소) ' "\$i"
    sleep 1 || { printf '\n취소됨. 수동 진입: ubuntu\n'; return 0; }
  done
  printf '\n'
  proot-distro login $DISTRO
}
__ubuntu_autoenter
# [/termux_bootstrap ubuntu autoenter]
EOF
fi

# --- 3. Ubuntu 안에서 install.sh 실행 --------------------------------------
# curl | bash 로 실행되면 stdin 이 파이프이므로 터미널을 명시해 준다
TTY_IN=/dev/stdin; [ -r /dev/tty ] && TTY_IN=/dev/tty

if [ "${SKIP_INSTALL:-0}" = "1" ]; then
  log "3/4 install.sh 자동 실행 건너뜀 (SKIP_INSTALL=1)"
else
  log "3/4 Ubuntu 안에서 개발환경 설치(install.sh) 실행"
  proot-distro login "$DISTRO" -- bash -c "
    set -e
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y && apt-get install -y curl ca-certificates
    curl -fsSL '$INSTALL_URL' | bash
  " <"$TTY_IN" || log "⚠️ install.sh 가 실패했다. Ubuntu 안에서 다시 실행: curl -fsSL $INSTALL_URL | bash"
fi

# --- 4. 진입 ---------------------------------------------------------------
if [ "${SKIP_ENTER:-0}" = "1" ]; then
  log "4/4 완료. 'ubuntu' 로 진입하세요."
  exit 0
fi
log "4/4 완료. $DISTRO 로 진입합니다. (다음엔 'ubuntu' 한마디, 또는 Termux 시작 시 자동 진입)"
exec proot-distro login "$DISTRO" <"$TTY_IN"
