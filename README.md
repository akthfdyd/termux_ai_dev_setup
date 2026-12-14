# ai_dev_setup — auto_dev_loop 공유 개발환경 원샷 설치 스크립트

내가 쓰는 auto_dev_loop 개발/사용 환경(pi 코딩 에이전트 + 헤드리스 브라우저 + auto_dev_loop)을
**다른 사람의 Android Termux + Ubuntu(proot) 환경에 한 줄로** 구축해 주는 설치 스크립트.

## 사전 준비: Termux + Ubuntu(proot) 설치 (최초 1회)

> **왜 Ubuntu(proot) 가 필요한가?** 헤드리스 브라우저(Chromium)가 glibc 기반 리눅스 바이너리라, bionic 기반인 Termux 에서는 직접 실행되지 않기 때문이다.

이미 Termux 안에서 Ubuntu(proot) 로 진입할 수 있다면 이 단계는 건너뛰고 아래 "받은 사람이 할 일" 로 간다.

**1. Termux 설치**

- **F-Droid**(https://f-droid.org/packages/com.termux/) 또는 GitHub Releases(https://github.com/termux/termux-app/releases)에서 설치한다.
- ⚠️ **Google Play 스토어 버전은 쓰지 않는다** — 오래전에 업데이트가 중단되어 패키지 설치가 실패한다.
- 설치 후 Termux 를 열고, 저장공간 약 **2GB 이상**(설치물 350MB + Ubuntu 루트파일시스템)과 안정적인 네트워크를 확보한다.

**2. Termux 에서 proot-distro 설치 후 Ubuntu 설치**

```bash
pkg update -y && pkg upgrade -y     # 중간에 설정 파일 질문이 나오면 Enter(기본값)
pkg install -y proot-distro
proot-distro install ubuntu
```

⏳ **Ubuntu 설치(`proot-distro install ubuntu`)는 굉장히 오래 걸린다.** 루트파일시스템을 내려받아 압축을 푸는 과정이라
네트워크와 기기 성능에 따라 **수십 분**까지 걸릴 수 있고, 출력이 한동안 멈춰 있는 것처럼 보이기도 한다.
멈춘 게 아니니 **끝날 때까지 기다린다** — Termux 를 닫거나 화면을 끄거나 `Ctrl+C` 로 중단하지 말 것
(중단되면 `proot-distro remove ubuntu` 후 처음부터 다시 설치). 충전 중 Wi-Fi 환경을 권장한다.

**3. Ubuntu 로 진입**

```bash
proot-distro login ubuntu
```

프롬프트가 `root@localhost:~#` 형태로 바뀌면 Ubuntu 안에 들어온 것이다. 이후 모든 명령은 **이 Ubuntu 셸 안에서** 실행한다.
(나갈 때는 `exit`, 다시 들어올 때는 같은 `proot-distro login ubuntu`)

**4. Ubuntu 안에서 curl 준비** (새로 설치한 Ubuntu 에는 `curl` 이 없어 아래 설치 한 줄이 실행되지 않는다)

```bash
apt update && apt install -y curl
```

**권장 (선택)**

- 백그라운드에서 Android 가 Termux 를 종료하지 않도록 **Termux 알림창의 `Acquire wakelock`** 을 켜 두고,
  배터리 설정에서 Termux 를 "제한 없음"(최적화 제외)으로 지정한다.

## 받은 사람이 할 일 (전부 이것)

위 사전 준비를 마치고 Termux 에서 Ubuntu(proot) 로 진입한 뒤:

```bash
curl -fsSL https://raw.githubusercontent.com/akthfdyd/termux_ai_dev_setup/main/install.sh | bash
```

끝. **재실행 = 업데이트**(멱등) — 이미 설치된 것은 건너뛰고, git 저장소는 `git pull` 로 갱신된다.

설치 중 **어떤 질문도 묻지 않고** 끝까지 진행된다 (pi 설치기의 "Start pi now?" 등 프롬프트 전부 자동 처리 —
Y 를 눌러 pi 가 실행되어 다음 설치가 멈추는 일이 없다). Node.js 는 시스템 설치 없이 `~/.local/share/pi-node`
아래에 단독으로 깔린다.

설치가 끝나면 **auto_dev_loop 폴더에서 pi 가 바로 실행**된다 (터미널에서 실행한 경우).
이후에도 어디서든 **`devloop`** 한 줄로 auto_dev_loop 폴더에서 pi 를 시작할 수 있다.
자동 실행을 끄려면 `PI_AUTOSTART=0`.

## 설치되는 것 / 만들어지는 것

| 대상 | 위치 | 비고 |
|---|---|---|
| apt 패키지 | 시스템 | git, curl, ca-certificates, php-cli — 설치 시점 apt 최신 버전 |
| pi 코딩 에이전트 | `~/.local/share/pi-node/` | pi.dev 공식 설치 스크립트 (Node.js 22+ 포함) |
| browser-test | `/root/workspace/browser-test/` | [github.com/akthfdyd/termux_browser_test](https://github.com/akthfdyd/termux_browser_test) 클론 후 구성 (아래 상세) |
| auto_dev_loop | `/root/workspace/auto_dev_loop/` | [github.com/akthfdyd/auto_dev_loop](https://github.com/akthfdyd/auto_dev_loop) 클론 (feature/termux) |
| pi 전역 규칙 | `~/.pi/agent/AGENTS.md` | 환경변수/설치/헤드리스 브라우저 규칙. 기존 파일 있으면 백업 후 교체 |
| pi 기본 설정 | `~/.pi/agent/settings.json` | 없을 때만 생성 (기존 설정 존중) |
| pi PATH 등록 | `~/.bashrc` | 마커 블록(`# [ai_dev_setup pi PATH]`) — 새 셸부터 `pi` 명령 사용 가능, 중복 등록 안 됨 |
| devloop 명령 | `/usr/local/bin/devloop` | 어디서든 `devloop` 한 줄 → auto_dev_loop 폴더에서 pi 실행. pi 위치를 스스로 탐색 |

### browser-test 구성 방식 (시스템 미수정)

시스템에 apt 로 브라우저 관련 패키지를 **하나도 설치하지 않는다**. 전부 `browser-test/` 안에:

- `node_modules/` — playwright-core (npm)
- `$HOME/.cache/ms-playwright/chromium_headless_shell-*/` — Chromium headless shell 바이너리
- `sysroot/` — 실행에 필요한 공유 라이브러리 75개분. `.deb` 를 **압축만 푼 것** (설치 아님, 시스템 무영향).
  aarch64 는 레포 포함 .deb, x86_64 등은 설치 시점 apt 로 호스트 아키텍처 .deb 를 받아 구성
- `bin/webread` — URL → 제목+본문 텍스트 추출 (JS 렌더링 포함)
- `bin/chrome-headless` — chromium CLI 래퍼 (`--dump-dom`, 스크린샷 등)
- `README.md` — 브라우저 도구 사용법 (pi 에이전트가 문제 해결 시 읽는 문서)

래퍼/스크립트는 자기 위치 기준으로 동작하므로 `WORKSPACE_DIR` 을 바꿔 설치해도 된다.

완전 제거: `rm -rf /root/workspace/browser-test ~/.cache/ms-playwright`

## 용량 / 네트워크

- 다운로드 합계 약 350MB 내외 (apt 패키지 + Chromium shell + Node.js + 레포 클론)
- 도달 필요: ports.ubuntu.com, pi.dev, npm registry, playwright CDN, github.com

## 받은 사람이 따로 해야 할 것

- **pi 인증**: 어디서든 `devloop` 로 pi 를 실행해 본인 API 키를 등록 (auth 는 개인별 — 설치 스크립트가 절대 만지지 않음)
- settings.json 의 기본 모델(`z-ai/glm-5.3-flash`, provider nvidia)은 취향대로 수정

## 배포자(나) 절차

이 설치 방식에서는 별도 "키트 조립"이 없다. 세 레포가 곧 배포물:

| 레포 | 역할 |
|---|---|
| `akthfdyd/termux_ai_dev_setup` | 설치 스크립트 (이 폴더) |
| `akthfdyd/termux_browser_test` | 브라우저 자동화 환경 (래퍼·README·.deb 75개) — `/root/workspace/browser-test` |
| `akthfdyd/auto_dev_loop` | 개발 루프 본체 — `/root/workspace/auto_dev_loop` (feature/termux) |

1. 각 폴더에서 작업 → 커밋 → `git push` (SSH 인증)
2. 새로 받는 사람은 위 원라이너 한 줄로 끝

### 커스텀 설치 (환경변수)

```bash
WORKSPACE_DIR=/root/workspace bash install.sh   # 작업 루트 변경
SKIP_APT=1 SKIP_PI=1 SKIP_BROWSER=1 SKIP_ADL=1 SKIP_PICONF=1 SKIP_VERIFY=1 bash install.sh
                                                # 단계별 건너뛰기 (재실행/부분 재설치)
ADL_BRANCH=main bash install.sh                 # auto_dev_loop 브랜치 변경
FORCE_BROWSER=1 bash install.sh                 # 미지원 아키텍처에서도 브라우저 설치 강제 시도
PI_NODE_VERSION=22.23.0 bash install.sh         # 단독 설치할 Node.js 버전 지정
PI_AUTOSTART=0 bash install.sh                  # 설치 후 pi 자동 실행 끄기
```

## 문제 해결

- **"클론 실패"** → 세 레포가 모두 공개(public)인지, 브랜치 이름(`feature/termux`)이 맞는지 확인
- **Chromium 실행 시 라이브러리 not found** → `browser-test/README.md` §4.3 (부족한 패키지 .deb 를 `debs/` 에 추가 후 재실행)
- **pi 설치 실패 / 설치 후에도 pi 를 못 찾음** → 설치 로그 `/tmp/ai_dev_setup_pi_install.log` 확인.
  pi 를 직접 설치한 뒤 이 스크립트를 다시 실행하면 설치 위치(`~/.pi/agent/bin`, `~/.local/bin`,
  `~/.local/share/pi-node/*/bin`)를 자동 감지해 재설치를 건너뛴다
- **pi 를 못 찾음 (일상 사용)** → 설치 스크립트가 `~/.bashrc` 에 pi PATH 를 등록하므로 새 셸에서 다시 시도.
  어디서든 `devloop` 명령도 사용 가능 (pi 위치를 스스로 탐색)
- **아키텍처** → aarch64(검증 환경, 레포의 arm64 .deb 사용), x86_64(자동 대응 — sysroot 를 설치 시점 apt 로 구성),
  그 외(armv7, riscv64 등)는 playwright 가 리눅스 Chromium 빌드를 제공하지 않아 **브라우저만 자동 건너뛰고**
  pi · auto_dev_loop 등 나머지는 그대로 설치된다 (굳이 시도하려면 `FORCE_BROWSER=1` 로 재실행)
- **스크린샷/PDF 의 글자가 □ 로 깨짐** → 폰트 미설치 때문 (텍스트 추출에는 영향 없음). `browser-test/README.md` §2.3 참조
