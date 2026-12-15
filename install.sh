#!/usr/bin/env bash
# ============================================================================
# ai_dev_setup — auto_dev_loop 공유 개발환경 원샷 설치
# (Android Termux + Ubuntu proot, aarch64 전용)
#
# 사용법:
#   curl -fsSL https://raw.githubusercontent.com/akthfdyd/termux_ai_dev_setup/main/install.sh | bash
#   (또는 이 파일을 내려받아 bash install.sh)
#
# 설치/구성되는 것:
#   1. apt 패키지        : git, curl, ca-certificates, php-cli (시스템 설치, apt 최신 버전)
#   2. OpenCode 에이전트 : opencode.ai 공식 설치 스크립트 — 완전 무인 실행 (설치 위치 ~/.opencode/bin).
#                          이미 opencode 가 있으면 설치 위치를 직접 찾아 건너뜀.
#                          (브라우저 단계용 Node.js 22+ 는 시스템 설치 없이 ~/.local/share/adl-node 아래 단독 설치)
#   3. browser-test      : github.com/akthfdyd/browser-test 클론 후 자동화 환경 구성
#                          - playwright-core (npm)
#                          - Chromium headless shell (~/.cache/ms-playwright)
#                          - 실행 라이브러리 sysroot (레포의 .deb 75개를 압축만 품 — 설치 아님)
#   4. auto_dev_loop     : github.com/akthfdyd/auto_dev_loop 클론 (feature/termux)
#   5. OpenCode 설정     : ~/.config/opencode/AGENTS.md (전역 규칙 + 브라우저 도구 규칙),
#                          opencode.json (자동 승인 모드 — 권한 확인 창 없이 끝까지 진행, 없을 때만 생성),
#                          PATH 등록(~/.bashrc 마커 블록), devloop 단축 명령(어디서든 auto_dev_loop 에서 opencode 시작)
#
# 설치 끝나면 auto_dev_loop 폴더에서 opencode 가 자동 실행됨 (OPENCODE_AUTOSTART=0 으로 끌 수 있음)
#
# 재실행 = 업데이트: 이미 있는 것은 건너뛰고, git 저장소는 pull 로 갱신(멱등)
#
# 지원 아키텍처: aarch64(검증 환경 — 레포 포함 .deb 사용), x86_64(자동 대응 —
#               Chromium 은 playwright 가 호스트용을 자동 받고, sysroot 는 설치 시점 apt 로 구성).
#               그 외(armv7, riscv64 등)는 playwright 가 리눅스 Chromium 빌드를 제공하지 않아
#               브라우저(browser-test)만 건너뛰고, opencode · auto_dev_loop 등 나머지는 그대로 설치.
#               (브라우저를 굳이 시도해 보려면 FORCE_BROWSER=1 로 재실행)
#
# 환경변수로 조정 가능 (기본값):
#   WORKSPACE_DIR=/root/workspace                    작업 루트
#   BT_REPO_URL=https://github.com/akthfdyd/termux_browser_test.git
#   ADL_REPO_URL=https://github.com/akthfdyd/auto_dev_loop.git
#   ADL_BRANCH=feature/termux
#   SKIP_APT=1 SKIP_OPENCODE=1 SKIP_BROWSER=1 SKIP_ADL=1 SKIP_OCCONF=1 SKIP_SERVICES=1 SKIP_VERIFY=1
#                                                    해당 단계 건너뛰기 (SKIP_SERVICES: PHP 서버/크롬 자동 시작 등록)
#   NODE_VERSION=22.23.0                                           단독 설치할 Node.js 버전
#
# 용량: 약 350MB 내외 (apt 패키지 + Chromium shell + Node.js + 레포 클론)
# 네트워크: ports.ubuntu.com, opencode.ai, npm registry, playwright CDN, github.com
# ============================================================================
set -u

# ---------------- 설정 ----------------
WORKSPACE_DIR="${WORKSPACE_DIR:-/root/workspace}"
BT_DIR="$WORKSPACE_DIR/browser-test"
ADL_DIR="$WORKSPACE_DIR/auto_dev_loop"
BT_DIR_DEFAULT="/root/workspace/browser-test"
BT_REPO_URL="${BT_REPO_URL:-https://github.com/akthfdyd/termux_browser_test.git}"
ADL_REPO_URL="${ADL_REPO_URL:-https://github.com/akthfdyd/auto_dev_loop.git}"
ADL_BRANCH="${ADL_BRANCH:-feature/termux}"
OC_CONFIG_DIR="$HOME/.config/opencode"
NODE_HOME="$HOME/.local/share/adl-node"

# browser-test sysroot 를 구성할 .deb 패키지 75개 (Ubuntu 26.04 기준 패키지 이름).
# aarch64 는 레포에 포함된 arm64 .deb 을 쓰고(부족분만 apt 보충), 다른 아키텍처는
# 호스트 아키텍처 .deb 를 apt 에서 내려받는다. sysroot 에는 "압축만" 푼다 — 시스템 설치 아님.
# 다른 우분투 릴리스는 패키지 이름이 달라 일부 누락될 수 있음 → ldd 확인 후 README 4.3 절차.
DEB_PACKAGES="
alsa-topology-conf alsa-ucm-conf at-spi2-common at-spi2-core dbus dbus-bin dbus-daemon
dbus-session-bus-common dbus-system-bus-common dbus-user-session
dconf-gsettings-backend dconf-service dmsetup gsettings-desktop-schemas
libapparmor1 libasound2-data libasound2t64 libatk1.0-0t64 libatomic1 libatspi2.0-0t64
libcryptsetup12 libdbus-1-3 libdconf1 libdevmapper1.02.1 libdrm-amdgpu1 libdrm-common
libdrm2 libelf1t64 libgbm1 libglib2.0-0t64 libglib2.0-data libjson-c5 libkmod2 libllvm21
libnspr4 libnss-systemd libnss3 libpam-systemd libpython3-stdlib libsensors-config
libsensors5 libsystemd-shared libx11-xcb1 libxcb-dri3-0 libxcb-present0 libxcb-randr0
libxcb-sync1 libxcb-xfixes0 libxcomposite1 libxdamage1 libxfixes3 libxi6 libxkbcommon0
libxml2-16 libxrandr2 libxrender1 libxres1 libxshmfence1 libxtst6 linux-sysctl-defaults
mesa-libgallium python3 python3-minimal python3.14 python3.14-minimal shared-mime-info
systemd systemd-cryptsetup systemd-resolved systemd-sysv systemd-timesyncd
user-session-migration x11-common xdg-user-dirs xkb-data
libsqlite3-0
"

# ---------------- 공통 유틸 ----------------
step()  { echo; echo "==> [$1] $2"; }
ok()    { echo "    OK: $1"; }
warn()  { echo "    경고: $1" >&2; }
die()   { echo "    오류: $1" >&2; exit 1; }

# 단독 설치한 Node.js bin 디렉터리를 PATH 앞에 붙임 (이 스크립트 내 node/npm/npx 확보용)
# (예전 설치가 쓰던 pi-node 폴더도 계속 인식한다)
ensure_node_path() {
    local d base
    for base in "$NODE_HOME" "$HOME/.local/share/pi-node"; do
        d="$(ls -d "$base"/node-v*/bin 2>/dev/null | sort -V | tail -1)"
        if [ -z "$d" ] && [ -d "$base/current/bin" ]; then
            d="$base/current/bin"
        fi
        [ -n "$d" ] && break
    done
    NODE_BIN_DIR="${d:-}"
    if [ -n "$d" ]; then
        case ":$PATH:" in
            *":$d:"*) ;;
            *) export PATH="$d:$PATH" ;;
        esac
    fi
}

# opencode 실행파일 탐색: PATH 외에 opencode 설치기가 쓰는 알려진 위치를 직접 확인.
# (설치기의 PATH 추가는 셸 rc 파일에만 반영되므로, 비로그인 셸인 이 스크립트는 셸 재시작 없이는 못 본다)
find_oc_bin() {
    command -v opencode >/dev/null 2>&1 && return 0
    local d
    for d in "$HOME/.opencode/bin" "$HOME/.local/bin" "/usr/local/bin"; do
        [ -x "$d/opencode" ] || continue
        case ":$PATH:" in
            *":$d:"*) ;;
            *) export PATH="$d:$PATH" ;;
        esac
        command -v opencode >/dev/null 2>&1 && return 0
    done
    return 1
}

# Node.js 22+ 단독 설치 (browser-test 의 playwright 용). 시스템 설치 없이 ~/.local/share/adl-node 아래에만 풀어 씀.
# 기존 node 가 22 미만이면 PATH 우선순위로 대체.
ensure_standalone_node() {
    if command -v node >/dev/null 2>&1 && command -v npm >/dev/null 2>&1; then
        cur="$(node -v 2>/dev/null | sed 's/^v//')"
        if [ -n "$cur" ] && [ "${cur%%.*}" -ge 22 ] 2>/dev/null; then
            return 0
        fi
        warn "node $(node -v 2>/dev/null || echo '?') 은(는) 22 미만 — Node.js 22 단독 설치를 추가합니다 (시스템 미수정)"
    fi
    local na
    case "$(uname -m)" in
        x86_64)        na=x64 ;;
        aarch64|arm64) na=arm64 ;;
        armv7l|armv8l) na=armv7l ;;
        *) die "Node.js 자동 설치 미지원 아키텍처: $(uname -m) (수동 설치 후 재실행)" ;;
    esac
    local ver="${NODE_VERSION:-22.23.0}"
    local ndir="$NODE_HOME/node-v${ver}-linux-${na}"
    if [ ! -x "$ndir/bin/node" ]; then
        echo "    Node.js v${ver} (${na}) 단독 설치 중 (~40MB, adl-node 아래에만 설치)..."
        mkdir -p "$ndir"
        curl -fsSL "https://nodejs.org/dist/v${ver}/node-v${ver}-linux-${na}.tar.gz" \
            | tar -xzf - -C "$ndir" --strip-components=1 \
            || die "Node.js 다운로드 실패 (nodejs.org 에서 v${ver} linux-${na} 확인)"
    fi
    if [ -e "$NODE_HOME/current" ] && [ ! -L "$NODE_HOME/current" ]; then
        warn "$NODE_HOME/current 가 심볼릭 링크가 아니라 건드리지 않음"
    else
        ln -sfn "$ndir" "$NODE_HOME/current"
    fi
    ensure_node_path
    command -v node >/dev/null 2>&1 || die "Node.js 설치 후에도 node 를 찾지 못했습니다"
}

# git 저장소 확보 공통 함수: 없으면 클론, 있으면 pull(멱등 업데이트)
# 사용: ensure_repo <디렉터리> <저장소URL> [브랜치]
ensure_repo() {
    local dir="$1" url="$2" branch="${3:-}"
    if [ -d "$dir/.git" ]; then
        if (cd "$dir" && git pull --ff-only -q >/dev/null 2>&1); then
            ok "git pull 갱신 ($(git -C "$dir" log --oneline -1 | head -c 60))"
        else
            warn "git pull 실패(로컬 변경/네트워크?) — 기존 상태 유지"
        fi
    elif [ -e "$dir" ] && [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then
        warn "$dir 가 이미 존재(git 저장소 아님) — 건드리지 않음"
    else
        mkdir -p "$WORKSPACE_DIR"
        if [ -n "$branch" ]; then
            git clone -q -b "$branch" "$url" "$dir" || die "클론 실패: $url (브랜치 '$branch', 레포 공개 여부 확인)"
        else
            git clone -q "$url" "$dir" || die "클론 실패: $url (레포 공개 여부 확인)"
        fi
        ok "클론 완료 ($(git -C "$dir" log --oneline -1 | head -c 60))"
    fi
}

# 멀티아크 트리플렛 (sysroot 라이브러리 경로용 — 아키텍처마다 디렉터리 이름이 다름)
multiarch() {
    case "$(uname -m)" in
        x86_64)        echo x86_64-linux-gnu ;;
        aarch64|arm64) echo aarch64-linux-gnu ;;
        armv7*|armv8l) echo arm-linux-gnueabihf ;;
        i686|i386)     echo i386-linux-gnu ;;
        riscv64)       echo riscv64-linux-gnu ;;
        ppc64le)       echo powerpc64le-linux-gnu ;;
        *)             echo "$(uname -m)-linux-gnu" ;;
    esac
}
MA="$(multiarch)"

# ---------------- STEP 0: 사전 점검 ----------------
step 0 "사전 점검"

ARCH="$(uname -m)"
[ "$(uname -s)" = "Linux" ] || die "이 설치 스크립트는 Linux 전용입니다 (현재: $(uname -s))."
BROWSER_ARCH_OK=1
case "$ARCH" in
    aarch64) ok "아키텍처: aarch64 — 검증된 기본 환경 (레포 포함 .deb 사용)" ;;
    x86_64)  warn "아키텍처: x86_64 — Chromium 은 자동으로 x64 용을 받고, sysroot 는 설치 시점 apt 로 구성합니다 (레포의 .deb 는 arm64 용이라 미사용). 검증 환경은 arm64 입니다." ;;
    *)       BROWSER_ARCH_OK=0
             warn "아키텍처: $ARCH — playwright 의 리눅스 Chromium 빌드는 x64/arm64 만 제공됩니다."
             warn "→ STEP 3 (브라우저)는 건너뛰고, 나머지 구성요소(opencode, auto_dev_loop 등)는 그대로 설치합니다." ;;
esac
[ "$(id -u)" = "0" ] || warn "root 가 아닙니다. 기본 경로(/root/workspace)를 쓰려면 WORKSPACE_DIR 을 지정하세요."
[ -d /data/data/com.termux ] || warn "Termux proot 환경으로 보이지 않습니다 (이 설치 세트는 Termux+Ubuntu proot 전용 설계입니다)."

command -v git >/dev/null 2>&1 && ok "git 준비됨" || echo "    (git 이 아직 없음 — STEP 1 에서 설치됨)"

# ---------------- STEP 1: apt 패키지 ----------------
if [ "${SKIP_APT:-0}" = "1" ]; then
    step 1 "apt 패키지 — 건너뜀 (SKIP_APT=1)"
else
    step 1 "apt 패키지 설치 (git, curl, ca-certificates, php-cli)"

    MISSING=""
    for p in git curl ca-certificates php-cli; do
        dpkg -s "$p" >/dev/null 2>&1 || MISSING="$MISSING $p"
    done

    if [ -z "$MISSING" ]; then
        ok "필요 apt 패키지가 모두 이미 설치되어 있음"
    else
        echo "    설치 대상:$MISSING"
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -qq || die "apt-get update 실패 — 네트워크/저장소 확인"
        apt-get install -y -qq $MISSING || die "apt-get install 실패"
    fi

    command -v git >/dev/null 2>&1 || die "git 설치 확인 실패"
    command -v php >/dev/null 2>&1 || die "php 설치 확인 실패"
    ok "git $(git --version | awk '{print $3}') / php $(php -r 'echo PHP_VERSION;')"
fi

# ---------------- STEP 2: OpenCode 코딩 에이전트 ----------------
ensure_node_path
if [ "${SKIP_OPENCODE:-0}" = "1" ]; then
    step 2 "OpenCode — 건너뜀 (SKIP_OPENCODE=1)"
elif find_oc_bin; then
    step 2 "OpenCode — 이미 설치됨"
    ok "opencode $(opencode --version 2>/dev/null || echo '?') ($(command -v opencode))"
else
    step 2 "OpenCode 설치 (opencode.ai 공식 설치 스크립트 — 완전 무인)"
    command -v curl >/dev/null 2>&1 || die "curl 이 없습니다. STEP 1 이 정상 실행됐는지 확인하세요."

    # --no-modify-path: 셸 rc 수정은 STEP 5 에서 마커 블록으로 직접 한다 (중복 등록 방지)
    OC_LOG=/tmp/ai_dev_setup_opencode_install.log
    echo "    설치 로그: $OC_LOG"
    set -o pipefail
    curl -fsSL https://opencode.ai/install | bash -s -- --no-modify-path 2>&1 | tee "$OC_LOG" \
        || warn "opencode 설치 스크립트가 실패로 끝났습니다 (로그: $OC_LOG)"
    set +o pipefail

    if ! find_oc_bin; then
        warn "설치 후에도 opencode 실행 파일을 찾지 못했습니다 (로그: $OC_LOG)"
        die "opencode 설치 실패 — 아키텍처($ARCH) 미지원일 수 있습니다. opencode 를 직접 설치한 뒤 재실행하면 자동 감지해 건너뜁니다."
    fi
    ok "opencode $(opencode --version 2>/dev/null || echo '?') ($(command -v opencode))"
fi
# Node.js 22+ 확보 (browser-test 의 playwright 용 — 이미 충분하면 건너뜀)
ensure_standalone_node
ensure_node_path
if command -v node >/dev/null 2>&1 && command -v npm >/dev/null 2>&1; then
    ok "node $(node --version) / npm $(npm --version)"
elif [ "$BROWSER_ARCH_OK" = "1" ]; then
    command -v node >/dev/null 2>&1 || die "node 를 찾지 못했습니다 (Node.js 단독 설치 확인 필요)"
    command -v npm  >/dev/null 2>&1 || die "npm 을 찾지 못했습니다 (Node.js 단독 설치 확인 필요)"
else
    warn "node/npm 를 찾지 못했습니다 — 브라우저 단계는 이미 건너뛰어지므로 계속 진행합니다."
fi

# ---------------- STEP 3: browser-test (헤드리스 브라우저 환경) ----------------
BT_READY=0   # 브라우저 설치 완료 여부 (STEP 5/6, 완료 안내에서 참조)
if [ "${SKIP_BROWSER:-0}" = "1" ]; then
    step 3 "browser-test — 건너뜀 (SKIP_BROWSER=1)"
elif [ "$BROWSER_ARCH_OK" != "1" ] && [ "${FORCE_BROWSER:-0}" != "1" ]; then
    step 3 "browser-test — 건너뜀 (아키텍처 $ARCH 는 Chromium 미지원)"
    warn "playwright 의 리눅스 Chromium 빌드는 x64/arm64 만 제공되므로 이 아키텍처($ARCH)에서는 설치할 수 없습니다."
    warn "browser-test 를 제외한 나머지 구성요소를 계속 설치합니다. (강제로 시도하려면 FORCE_BROWSER=1 로 재실행)"
else
    step 3 "browser-test 설치/갱신 ($BT_DIR — 시스템 미수정 로컬 sysroot 방식)"

    # 3-0. 클론 또는 갱신 (래퍼/README/deb 는 레포가 진실의 원천)
    ensure_repo "$BT_DIR" "$BT_REPO_URL"
    [ -f "$BT_DIR/bin/webread" ] || die "$BT_DIR/bin/webread 없음 — 레포 내용 확인 필요: $BT_REPO_URL"
    chmod +x "$BT_DIR"/bin/* 2>/dev/null || true

    # playwright 가 Chromium 빌드를 제공하는 리눅스 아키텍처인지 확인
    case "$ARCH" in
        aarch64|x86_64) ;;
        *) die "playwright 가 $ARCH 용 리눅스 Chromium 빌드를 제공하지 않습니다 (지원: x64, arm64)." ;;
    esac

    # 3-1. playwright-core
    if [ -d "$BT_DIR/node_modules/playwright-core" ]; then
        ok "playwright-core 이미 설치됨"
    else
        echo "    npm install playwright-core 진행 중..."
        (cd "$BT_DIR" && npm install --no-fund --no-audit) || die "playwright-core npm 설치 실패"
        ok "playwright-core 설치 완료"
    fi

    # 3-2. Chromium headless shell (~/.cache/ms-playwright)
    if ls -d "$HOME"/.cache/ms-playwright/chromium_headless_shell-* >/dev/null 2>&1; then
        ok "Chromium headless shell 이미 설치됨 ($HOME/.cache/ms-playwright)"
    else
        echo "    Chromium headless shell 다운로드 중 (수 분 소요)..."
        (cd "$BT_DIR" && npx playwright-core install chromium --only-shell) || die "Chromium headless shell 설치 실패"
        ok "Chromium headless shell 설치 완료"
    fi

    # 3-3. sysroot: .deb 들을 압축만 품 (설치 아님).
    #      aarch64 : 레포에 포함된 검증된 arm64 .deb 사용 (부족분만 apt 보충)
    #      그 외   : 레포 .deb 는 arm64 용이라 쓸 수 없음 → 호스트 아키텍처 .deb 를 apt 에서 내려받음
    LIBP="$BT_DIR/sysroot/usr/lib/$MA:$BT_DIR/sysroot/lib/$MA"
    STAMP="$BT_DIR/sysroot/.sysroot-built"
    if [ "$ARCH" = "aarch64" ]; then
        DEB_DIR="$BT_DIR/debs";      DEB_SRC="레포 포함 .deb (arm64)"
    else
        DEB_DIR="$BT_DIR/debs-host"; DEB_SRC="apt 내려받기 (호스트 아키텍처 $ARCH)"
    fi
    NEED_BUILD=1
    if [ -f "$STAMP" ] && [ "$(cat "$STAMP" 2>/dev/null)" = "$ARCH" ]; then
        NEWER="$(find "$DEB_DIR" -name '*.deb' -newer "$STAMP" -print -quit 2>/dev/null || true)"
        # 목록(DEB_PACKAGES)에 새로 추가돼 .deb 가 아직 없는 패키지가 있으면 재생성 (기존 설치 업그레이드용)
        MISSING_DEB=""
        for p in $DEB_PACKAGES; do
            ls "$DEB_DIR/${p}_"*.deb >/dev/null 2>&1 || { MISSING_DEB="$p"; break; }
        done
        if [ -z "$NEWER" ] && [ -z "$MISSING_DEB" ]; then
            NEED_BUILD=0
            ok "sysroot 이미 최신 (아키텍처 $ARCH, 새 .deb 없음)"
        elif [ -n "$MISSING_DEB" ]; then
            echo "    sysroot 갱신 필요 — 새 라이브러리 패키지 추가됨 ($MISSING_DEB 등)"
        fi
    fi
    if [ "$NEED_BUILD" = "1" ]; then
        echo "    실행 라이브러리 준비 중 ($DEB_SRC)..."

        # aarch64: 레포에 없는 패키지만 apt 보충 / 그 외: 전부 apt 에서 내려받음
        # (릴리스가 바뀌어 사라진 패키지 이름은 기록만 하고 계속)
        FAILED=""
        ( mkdir -p "$DEB_DIR"; cd "$DEB_DIR"
          for p in $DEB_PACKAGES; do
              if [ "$ARCH" = "aarch64" ]; then
                  ls "${p}_"*.deb >/dev/null 2>&1 || apt-get download -q "$p" >/dev/null 2>&1 || FAILED="$FAILED $p"
              else
                  apt-get download -q "$p" >/dev/null 2>&1 || FAILED="$FAILED $p"
              fi
          done
          echo "$FAILED" > /tmp/ai_dev_setup_deb_failed
        )
        FAILED="$(cat /tmp/ai_dev_setup_deb_failed 2>/dev/null || echo '')"

        rm -rf "$BT_DIR/sysroot"; mkdir -p "$BT_DIR/sysroot"
        n_extracted=0
        for d in "$DEB_DIR"/*.deb; do
            [ -e "$d" ] || continue
            dpkg -x "$d" "$BT_DIR/sysroot/" || warn "압축 해제 실패: $(basename "$d")"
            n_extracted=$((n_extracted + 1))
        done
        echo "$ARCH" > "$STAMP"
        ok "sysroot 구성 완료 — .deb ${n_extracted}개 압축 해제 ($DEB_SRC, 설치 아님, 시스템 무영향)"

        [ -n "$FAILED" ] && warn "apt 다운로드 실패:$FAILED (대부분 무방 — 아래 ldd 확인 참조)"

        # 누락 라이브러리 검증
        SHELL_BIN="$(ls -d "$HOME"/.cache/ms-playwright/chromium_headless_shell-*/chrome-headless-shell-linux*/chrome-headless-shell 2>/dev/null | tail -1)"
        if [ -n "$SHELL_BIN" ]; then
            NOTFOUND="$(LD_LIBRARY_PATH="$LIBP" ldd "$SHELL_BIN" 2>/dev/null | grep 'not found' || true)"
            if [ -n "$NOTFOUND" ]; then
                warn "Chromium 실행 라이브러리 일부 누락:"
                echo "$NOTFOUND" | sed 's/^/        /' >&2
                warn "→ README(트러블슈팅 4.3)대로 부족한 패키지 .deb 를 debs/ 에 추가하고 재실행하세요."
            else
                ok "Chromium 공유 라이브러리 전부 해소됨"
            fi
        fi
    fi

    # 3-4. 기본 경로가 아닌 곳에 설치한 경우 문서 내 경로 조정
    #      (래퍼는 자기 위치 기준 동작하므로 README 만 치환하면 충분)
    if [ "$BT_DIR" != "$BT_DIR_DEFAULT" ] && grep -q "$BT_DIR_DEFAULT" "$BT_DIR/README.md" 2>/dev/null; then
        sed -i "s|$BT_DIR_DEFAULT|$BT_DIR|g" "$BT_DIR/README.md"
        ok "README 경로를 실제 설치 위치($BT_DIR)로 조정"
    fi
    BT_READY=1
fi

# ---------------- STEP 4: auto_dev_loop ----------------
if [ "${SKIP_ADL:-0}" = "1" ]; then
    step 4 "auto_dev_loop — 건너뜀 (SKIP_ADL=1)"
else
    step 4 "auto_dev_loop 설치/갱신 ($ADL_DIR, 브랜치 $ADL_BRANCH)"
    ensure_repo "$ADL_DIR" "$ADL_REPO_URL" "$ADL_BRANCH"
fi

# ---------------- STEP 5: OpenCode 설정 (브라우저 도구 규칙 등) ----------------
if [ "${SKIP_OCCONF:-0}" = "1" ]; then
    step 5 "OpenCode 설정 — 건너뜀 (SKIP_OCCONF=1)"
else
    step 5 "OpenCode 설정 ($OC_CONFIG_DIR)"

    mkdir -p "$OC_CONFIG_DIR"

    # 5-1. 전역 AGENTS.md (브라우저 도구 사용 규칙 포함). 먼저 임시 파일(.new)에 쓰고,
    #      기존 것과 내용이 같으면 그대로 두고, 다르면 백업 후 교체 (재실행해도 백업이 쌓이지 않음)
    AGENTS_NEW="$OC_CONFIG_DIR/AGENTS.md.new"
    if [ "$BT_READY" = "1" ]; then
        cat <<'EOF' | sed "s|__BT_DIR__|$BT_DIR|g" > "$AGENTS_NEW"
# 글로벌 규칙

## 환경변수 규칙
- `.bashrc` 파일을 읽는 행위를 금지한다.
- `env` 명령이나 `echo`(또는 `printenv` 등)로 환경변수를 읽으려는 행위를 금지한다.
- 환경변수 값이 필요한 작업이 있으면 사용자에게 직접 문의한다.

## 설치 규칙
- 프로그램이나 라이브러리를 설치할 때에는 설치 실행 전에 다음을 안내하고 사용자의 허락을 구할 것:
  1. 기능 — 설치하려는 것이 무엇을 하는지
  2. 설치 사유 — 왜 이 작업에 필요한지
  3. 설치 방법 — 사용할 패키지 관리 도구(npm, pip, apt 등), 저장소/출처, 예상 용량, 시스템에 미치는 영향
- 허락 없이 임의로 설치를 진행하지 않는다.

## 헤드리스 브라우저 규칙
- 웹페이지 읽기, JS 렌더링, 검색 결과 확인 등 브라우저가 필요하면 `__BT_DIR__/README.md`를 먼저 읽고 그 방법대로 사용한다.
- 기본 도구: `bin/webread <URL>` (텍스트 추출), `bin/chrome-headless --dump-dom <URL>` (DOM 분석).
- 이 구성은 시스템 미수정(로컬 sysroot) 방식이므로, apt 시스템 설치 등으로 대체하거나 보완하려고 시도하지 않는다.
- 브라우저 관련 문제가 생기면 README.md의 트러블슈팅 절을 따른다.
EOF
        AGENTS_NOTE="전역 규칙 + 헤드리스 브라우저 도구 규칙"
    else
        # 브라우저 미설치 환경(미지원 아키텍처 등) — 없는 도구를 가리키는 규칙은 뺀다
        cat <<'EOF' > "$AGENTS_NEW"
# 글로벌 규칙

## 환경변수 규칙
- `.bashrc` 파일을 읽는 행위를 금지한다.
- `env` 명령이나 `echo`(또는 `printenv` 등)로 환경변수를 읽으려는 행위를 금지한다.
- 환경변수 값이 필요한 작업이 있으면 사용자에게 직접 문의한다.

## 설치 규칙
- 프로그램이나 라이브러리를 설치할 때에는 설치 실행 전에 다음을 안내하고 사용자의 허락을 구할 것:
  1. 기능 — 설치하려는 것이 무엇을 하는지
  2. 설치 사유 — 왜 이 작업에 필요한지
  3. 설치 방법 — 사용할 패키지 관리 도구(npm, pip, apt 등), 저장소/출처, 예상 용량, 시스템에 미치는 영향
- 허락 없이 임의로 설치를 진행하지 않는다.
EOF
        AGENTS_NOTE="전역 규칙만 — 브라우저 미설치라 브라우저 규칙 제외"
    fi
    if [ -f "$OC_CONFIG_DIR/AGENTS.md" ] && cmp -s "$AGENTS_NEW" "$OC_CONFIG_DIR/AGENTS.md"; then
        rm -f "$AGENTS_NEW"
        ok "AGENTS.md 이미 최신 — 변경 없음"
    else
        if [ -f "$OC_CONFIG_DIR/AGENTS.md" ]; then
            BAK="$OC_CONFIG_DIR/AGENTS.md.bak.$(date +%Y%m%d%H%M%S)"
            cp -a "$OC_CONFIG_DIR/AGENTS.md" "$BAK"
            warn "기존 AGENTS.md 백업: $BAK"
        fi
        mv -f "$AGENTS_NEW" "$OC_CONFIG_DIR/AGENTS.md"
        ok "AGENTS.md 기록 완료 ($AGENTS_NOTE)"
    fi

    # 5-2. opencode.json — 자동 승인 모드 (권한 확인 창 없이 끝까지 진행). 없을 때만 기록 (기존 설정 존중)
    #      프로젝트 밖 디렉터리(/tmp/chrome-driver 등) 접근도 묻지 않도록 external_directory 포함
    if [ -f "$OC_CONFIG_DIR/opencode.json" ]; then
        ok "opencode.json 이미 존재 — 건드리지 않음"
    else
        cat > "$OC_CONFIG_DIR/opencode.json" <<'EOF'
{
  "$schema": "https://opencode.ai/config.json",
  "permission": {
    "*": "allow",
    "external_directory": "allow",
    "doom_loop": "allow"
  }
}
EOF
        ok "opencode.json 기록 완료 (자동 승인 모드 — 권한 확인 없이 진행)"
    fi

    # 5-3. PATH 등록 — 설치기는 --no-modify-path 로 실행했으므로
    #      여기서 .bashrc 에 마커 블록으로 추가 (중복 실행 방지)
    if command -v opencode >/dev/null 2>&1; then
        OC_BIN_DIR="$(dirname "$(command -v opencode)")"
        if grep -qF "[ai_dev_setup opencode PATH]" "$HOME/.bashrc" 2>/dev/null; then
            ok "PATH 등록 이미 있음 (~/.bashrc)"
        else
            printf '\n# [ai_dev_setup opencode PATH]\nexport PATH="%s:$PATH"\n' "$OC_BIN_DIR" >> "$HOME/.bashrc"
            ok "PATH 등록 완료 (~/.bashrc — 새 셸부터 opencode 명령 사용 가능)"
        fi
    fi

    # 5-3b. 단독 설치한 Node.js 도 새 셸 PATH 에 등록 — 에이전트가 bin/webread (node 필요) 를 쓰려면 필요.
    #       버전이 바뀌어도 유지되도록 심볼릭 링크(current)를 우선 사용. 시스템 설치는 하지 않음.
    ensure_node_path
    NODE_RC_DIR=""
    if [ -d "$NODE_HOME/current/bin" ]; then NODE_RC_DIR="$NODE_HOME/current/bin"
    elif [ -n "${NODE_BIN_DIR:-}" ]; then NODE_RC_DIR="$NODE_BIN_DIR"; fi
    if [ -n "$NODE_RC_DIR" ]; then
        if grep -qF "[ai_dev_setup node PATH]" "$HOME/.bashrc" 2>/dev/null; then
            ok "Node PATH 등록 이미 있음 (~/.bashrc)"
        else
            printf '\n# [ai_dev_setup node PATH]\n[ -d "%s" ] && export PATH="%s:$PATH"\n' "$NODE_RC_DIR" "$NODE_RC_DIR" >> "$HOME/.bashrc"
            ok "Node PATH 등록 완료 (~/.bashrc — 새 셸부터 node/npm 사용 가능)"
        fi
    fi

    # 5-4. devloop 단축 명령 — 한 줄로 auto_dev_loop 폴더에서 opencode 시작 (초보자용 진입점)
    DEVLOOP_BIN=""
    for DD in /usr/local/bin "$HOME/.local/bin"; do
        if [ -d "$DD" ] && [ -w "$DD" ]; then DEVLOOP_BIN="$DD/devloop"; break; fi
    done
    if [ -n "$DEVLOOP_BIN" ]; then
        cat > "$DEVLOOP_BIN" <<DEVLOOP_EOF
#!/usr/bin/env bash
# devloop — auto_dev_loop 폴더에서 opencode 코딩 에이전트 실행 (ai_dev_setup 설치 스크립트가 생성)
# 사용법: devloop [opencode 옵션/인수...]  (인수는 opencode 에 그대로 전달 — 예: devloop --version)
set -u
ADL_DIR="$ADL_DIR"
cd "\$ADL_DIR" 2>/dev/null || { echo "auto_dev_loop 폴더(\$ADL_DIR)가 없습니다 — ai_dev_setup 을 먼저 실행하세요" >&2; exit 1; }
# opencode 위치 자동 탐색 (비로그인 셸/PATH 미등록 환경 대비)
for d in "\$HOME/.opencode/bin" "\$HOME/.local/bin" /usr/local/bin; do
    [ -x "\$d/opencode" ] || continue
    PATH="\$d:\$PATH"
    break
done
# 단독 설치 Node.js (bin/webread 등 브라우저 도구용)
for d in "\$HOME"/.local/share/adl-node/current/bin "\$HOME"/.local/share/adl-node/node-v*/bin "\$HOME"/.local/share/pi-node/current/bin "\$HOME"/.local/share/pi-node/node-v*/bin; do
    [ -x "\$d/node" ] || continue
    PATH="\$d:\$PATH"
    break
done
command -v opencode >/dev/null 2>&1 || { echo "opencode 를 찾을 수 없습니다 — ai_dev_setup 설치 스크립트를 재실행하세요" >&2; exit 1; }
exec opencode "\$@"
DEVLOOP_EOF
        chmod +x "$DEVLOOP_BIN"
        ok "devloop 명령 생성: $DEVLOOP_BIN (어디서든 'devloop' 로 opencode 시작)"
    else
        warn "devloop 생성 위치를 찾지 못했습니다 (/usr/local/bin 쓰기 불가?)"
    fi

    echo "    ※ 기본 무료 모델로 바로 쓸 수 있습니다. 다른 모델/키는 opencode 안에서 /connect, /models 로 설정하세요."
    echo "    ※ 인증 정보(auth.json)는 이 설치 스크립트가 절대 만지지 않습니다."
fi

# ---------------- STEP 5a: UTF-8 로케일 ----------------
# proot 로그인 셸은 LANG 이 비어 ASCII 로케일이 되어, 한글 명령줄 편집/파일 이름 표시가 어긋난다.
# ko_KR 패키지(locales)는 불필요 — 우분투 기본 C.UTF-8 로 충분. 이미 UTF-8 이면 건드리지 않는다.
step "5a" "UTF-8 로케일 설정 (한글 명령줄 편집/파일 이름 표시)"
if grep -qF "[ai_dev_setup locale]" "$HOME/.bashrc" 2>/dev/null; then
    ok "로케일 설정 이미 있음 (~/.bashrc)"
else
    cat >> "$HOME/.bashrc" <<'LOCALE_EOF'

# [ai_dev_setup locale]
case "${LANG:-}" in *UTF-8*|*utf8*|*UTF8*) ;; *) export LANG=C.UTF-8 ;; esac
LOCALE_EOF
    ok "로케일 설정 완료 (~/.bashrc — 새 셸부터 LANG=C.UTF-8)"
fi

# ---------------- STEP 5b: 개발 서버/헤드리스 크롬 자동 시작 ----------------
# devloop-services: PHP 서버(8000) + 헤드리스 크롬(9222) 을 "꺼져 있을 때만" 백그라운드 기동 (멱등).
# ~/.bashrc 마커 블록이 셸 진입 시마다 호출 → Termux/proot 가 정리돼도 셸을 열면 복구된다.
if [ "${SKIP_SERVICES:-0}" = "1" ]; then
    step "5b" "서비스 자동 시작 — 건너뜀 (SKIP_SERVICES=1)"
else
    step "5b" "서비스 자동 시작 등록 (PHP 서버 8000 + 헤드리스 크롬 9222)"
    SVC_BIN=""
    for DD in /usr/local/bin "$HOME/.local/bin"; do
        if [ -d "$DD" ] && [ -w "$DD" ]; then SVC_BIN="$DD/devloop-services"; break; fi
    done
    if [ -z "$SVC_BIN" ]; then
        warn "devloop-services 생성 위치를 찾지 못했습니다 — 자동 시작 등록 건너뜀"
    else
        cat > "$SVC_BIN" <<'SVC_EOF'
#!/usr/bin/env bash
# devloop-services — PHP 개발 서버(8000)와 헤드리스 크롬(9222)을 꺼져 있을 때만 기동 (ai_dev_setup 이 생성)
# 사용법: devloop-services   (이미 떠 있으면 아무것도 안 함. PHP_SERVER_PORT 로 서버 포트 변경 가능)
set -u
ADL_DIR="__ADL_DIR__"
BT_DIR="__BT_DIR__"
PORT="${PHP_SERVER_PORT:-8000}"
up() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }   # 포트 응답 확인 (bash 내장)

# 동시에 여러 셸이 열려도 한 번만 기동 (자식 프로세스는 락 fd 9 를 물려받지 않게 9>&- 처리)
exec 9>/tmp/.devloop_services.lock
command -v flock >/dev/null 2>&1 && { flock -n 9 || exit 0; }

if [ -f "$ADL_DIR/start_server.sh" ] && ! up "$PORT"; then
    ( cd "$ADL_DIR" && PHP_SERVER_PORT="$PORT" setsid nohup bash start_server.sh >> /tmp/php-server.log 2>&1 < /dev/null 9>&- & )
fi

if [ -x "$BT_DIR/bin/chrome-headless" ] && ! up 9222; then
    mkdir -p /tmp/chrome-debug-profile
    rm -f /tmp/chrome-debug-profile/Singleton* 2>/dev/null   # 강제 종료 후 남은 잠금 정리
    ( setsid nohup "$BT_DIR/bin/chrome-headless" --remote-debugging-port=9222 \
        --user-data-dir=/tmp/chrome-debug-profile about:blank \
        > /tmp/chrome-debug.log 2>&1 < /dev/null 9>&- & )
fi
SVC_EOF
        sed -i "s#__ADL_DIR__#$ADL_DIR#; s#__BT_DIR__#$BT_DIR#" "$SVC_BIN"
        chmod +x "$SVC_BIN"
        ok "devloop-services 생성: $SVC_BIN"

        # .bashrc 마커 블록 (중복 등록 안 됨) — 백그라운드 + 출력 버림 (셸 시작 속도/화면 영향 없음)
        if grep -qF "[ai_dev_setup services autostart]" "$HOME/.bashrc" 2>/dev/null; then
            ok "자동 시작 이미 등록됨 (~/.bashrc)"
        else
            printf '\n# [ai_dev_setup services autostart]\n[ -x "%s" ] && ( "%s" >/dev/null 2>&1 & )\n' "$SVC_BIN" "$SVC_BIN" >> "$HOME/.bashrc"
            ok "자동 시작 등록 완료 (~/.bashrc — 셸 진입 시 PHP 서버/헤드리스 크롬 자동 기동)"
        fi

        # 지금 바로 기동
        "$SVC_BIN"
        sleep 3
        if (exec 3<>/dev/tcp/127.0.0.1/"${PHP_SERVER_PORT:-8000}") 2>/dev/null; then
            ok "PHP 서버 기동됨 (http://localhost:${PHP_SERVER_PORT:-8000})"
        else
            warn "PHP 서버가 아직 응답하지 않음 — /tmp/php-server.log 확인"
        fi
        if [ "$BT_READY" = "1" ]; then
            if (exec 3<>/dev/tcp/127.0.0.1/9222) 2>/dev/null; then
                ok "헤드리스 크롬 기동됨 (localhost:9222)"
            else
                warn "헤드리스 크롬이 아직 응답하지 않음 — /tmp/chrome-debug.log 확인"
            fi
        fi
    fi
fi

# ---------------- STEP 6: 검증 ----------------
if [ "${SKIP_VERIFY:-0}" = "1" ]; then
    step 6 "검증 — 건너뜀 (SKIP_VERIFY=1)"
else
    step 6 "설치 검증"

    # 6-1. webread 실동작 테스트 (Chromium + sysroot + playwright 전 경로 검증)
    if [ "$BT_READY" = "1" ]; then
        echo "    webread 테스트 (https://example.com)..."
        if WR_OUT="$(timeout 120 "$BT_DIR/bin/webread" https://example.com 2>&1)"; then
            echo "$WR_OUT" | head -1 | sed 's/^/        /'
            case "$WR_OUT" in
                TITLE:*) ok "헤드리스 브라우저 동작 정상" ;;
                *)       warn "응답 형식 예상과 다름 (위 출력 확인)" ;;
            esac
        else
            warn "webread 테스트 실패 — $BT_DIR/README.md 트러블슈팅(4.3) 참조"
            echo "$WR_OUT" | tail -3 | sed 's/^/        /' >&2
        fi
    else
        warn "browser-test 미설치 — 브라우저 검증 건너뜀"
    fi

    # 6-2. auto_dev_loop
    [ -d "$ADL_DIR" ] && ok "auto_dev_loop: $ADL_DIR ($(git -C "$ADL_DIR" branch --show-current 2>/dev/null || echo '?'))" \
                      || warn "auto_dev_loop 없음"

    # 6-3. opencode / php
    command -v opencode >/dev/null 2>&1 && ok "opencode: $(opencode --version 2>/dev/null || echo '설치됨')"
    ok "php: $(php -r 'echo PHP_VERSION;' 2>/dev/null || echo '없음')"
fi

# ---------------- 완료 안내 ----------------
echo
echo "============================================================"
echo " 설치 완료!"
echo "============================================================"
echo "  OpenCode        : $(command -v opencode 2>/dev/null || echo '미설치')"
echo "  Node.js         : $(node --version 2>/dev/null || echo '미설치')"
echo "  PHP             : $(php -r 'echo PHP_VERSION;' 2>/dev/null || echo '미설치')"
if [ "$BT_READY" = "1" ]; then
    echo "  browser-test    : $BT_DIR"
else
    echo "  browser-test    : 미설치 (아키텍처 $ARCH — Chromium 미지원으로 건너뜀)"
fi
echo "  auto_dev_loop   : $ADL_DIR"
echo "  OpenCode 규칙   : $OC_CONFIG_DIR/AGENTS.md"
echo
echo " 다음 단계:"
echo "  1) OpenCode 실행: 어디서든 'devloop' 한 줄 (auto_dev_loop 폴더에서 opencode 바로 시작)."
echo "     무료 모델이 기본 제공됩니다. 다른 모델을 쓰려면 opencode 안에서 /models, /connect."
echo "  2) PHP 서버(8000)와 헤드리스 크롬(9222)은 이미 기동되어 있고, 셸을 열 때마다 자동 복구됩니다."
echo "     수동 기동/점검: devloop-services   (로그: /tmp/php-server.log, /tmp/chrome-debug.log)"
if [ "$BT_READY" = "1" ]; then
echo "  3) 문서: $BT_DIR/README.md (브라우저), $ADL_DIR/README.md · CHROME.md · AGENTS.md (개발 루프)"
else
echo "  3) 문서: $ADL_DIR/README.md · CHROME.md · AGENTS.md (개발 루프)"
echo "     ※ 브라우저(browser-test)는 이 아키텍처($ARCH)에서 미지원이라 설치되지 않았습니다."
fi
echo "============================================================"

# ---------------- 설치 직후 opencode 자동 시작 ----------------
# 터미널에서 실행한 경우 auto_dev_loop 폴더로 이동해 opencode 를 바로 띄운다. 키 입력은 /dev/tty 로 받는다
# (curl | bash 로 실행해도 stdin 이 파이프여도 동작). 끄려면 OPENCODE_AUTOSTART=0.
if [ "${OPENCODE_AUTOSTART:-1}" = "1" ] && command -v opencode >/dev/null 2>&1; then
    if [ -t 1 ] && ( : <>/dev/tty ) 2>/dev/null && [ -d "$ADL_DIR" ]; then
        echo
        echo " auto_dev_loop 폴더에서 opencode 를 시작합니다... (끄려면 OPENCODE_AUTOSTART=0 으로 재실행)"
        sleep 1
        cd "$ADL_DIR" && exec opencode </dev/tty >/dev/tty 2>&1
    fi
fi
echo
echo " opencode 시작: 'devloop' 입력 (auto_dev_loop 폴더에서 opencode 실행)"
