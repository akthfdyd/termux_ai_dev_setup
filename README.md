# [auto_dev_loop](https://github.com/akthfdyd/auto_dev_loop) 기반 안드로이드 AI 개발환경

안드로이드 폰만으로 AI 에이전트에게 **"테트리스를 만들어 줘"** 하고 맡기면, 기획부터 구현·테스트·보고까지 알아서 해 주는 개발 환경이다.
Termux 에 **명령어 한 줄**만 붙여 넣으면 필요한 것(OpenCode 코딩 에이전트 + 헤드리스 브라우저 + [auto_dev_loop](https://github.com/akthfdyd/auto_dev_loop))이 모두 설치된다.

## 설치

**1. Termux 설치** — 공식 Termux 를 설치한다: [F-Droid](https://f-droid.org/packages/com.termux/) 또는 [GitHub Releases](https://github.com/termux/termux-app/releases). (⚠️ Google Play 버전에는 설치 불가)
대부분의 갤럭시 등 국내 폰은 이것으로 한글 입력이 잘 된다.

> 📱 **외산폰 등에서 Termux 한글 입력이 안 된다면** 한글 입력을 고친 수정판 **[termux-app-ko](https://github.com/akthfdyd/termux-app-ko/releases)** 를 대신 설치한다.
> 공식 Termux 가 이미 깔려 있다면 서명이 달라 덮어쓰기가 안 되니 **먼저 삭제**해야 하고, 데이터도 함께 지워진다.
> (디버그 서명 테스트 빌드라 이후 버전은 덮어 설치가 안 될 수 있다.)

**2. Termux 에서** 아래 한 줄을 실행:

```bash
curl -fsSL https://raw.githubusercontent.com/akthfdyd/termux_ai_dev_setup/main/termux_bootstrap.sh | bash
```

proot Ubuntu 설치부터 개발환경 구성까지 전부 자동이다. ⏳ **굉장히 오래 걸리니**(Ubuntu 설치만 수십 분) 충전 중 Wi-Fi 에서 끝까지 기다릴 것 (저장공간 2GB 이상, 중단했다면 재실행).

## 설치 후 할 일

설치가 끝나면 OpenCode 가 열린다(나중에는 어디서든 `devloop`). 무료 모델이 기본으로 제공되어 **API 키 없이 바로 쓸 수 있다.**

**모델 선택** — **`/models`** 명령을 쳐서 모델을 선택한다. 현 시점 무료 모델은 Deepseek v4.1 Flash 추천.

**대시보드 앱 설치** — 모바일 브라우저(크롬 추천)로 `http://127.0.0.1:8000` 에 접속해 **메뉴 → 설치 및 바로가기 만들기 → '설치'** 를 눌러 둔다.
개발 프로젝트들의 상태를 지켜보고 실행해 보려면 이 대시보드 앱이 꼭 필요하다.

## 개발 예시

1. OpenCode 에 **"프로젝트명 tetris로, 테트리스 게임을 만들어 줘"** 라고 이야기한다.
2. **기획 → 구현 → 테스트 → 최종 보고** 전 과정이 끝나면, 대시보드 앱에서 **실행**으로 완성된 프로젝트를 직접 써 보고, **문서보기**로 개발 과정의 모든 문서를 열람할 수 있다.

| 대시보드 앱 | 완성된 테트리스 |
|---|---|
| <img src="docs/images/dashboard.png" width="300" alt="대시보드 화면"> | <img src="docs/images/tetris.png" width="300" alt="테트리스 화면"> |

| 문서 목록 (**문서보기**) | 문서 렌더링 |
|---|---|
| <img src="docs/images/docs-list.png" width="300" alt="문서 목록 화면"> | <img src="docs/images/docs-view.png" width="300" alt="문서 렌더링 화면"> |

※ 두 화면 모두 실제 폰에서 캡처한 화면이다.

## Termux 재실행 시 구동 명령어

Termux 를 다시 켜면 (Ubuntu 로 자동 진입한 뒤) 명령어를 입력할 수 있는 상태가 되었을 때 **`devloop`** 를 입력해 OpenCode 를 실행한다.

```bash
devloop
```

(PHP 서버와 헤드리스 크롬은 셸에 진입할 때 자동으로 복구된다.)

<br><br><br>

---

<br><br>

# 🔧 여기서부터는 개발자 / 원리에 관심 있는 사람을 위한 정보

> 위까지만 따라 하면 사용하는 데는 충분하다. 아래는 **설치되는 내용의 구성, 수동 설치, 환경변수 옵션, 배포 방법, 문제 해결** 등 내부 동작을 알고 싶거나 직접 손보려는 사람을 위한 참고 자료다.

## 다른 에이전트를 사용하고 싶다면

기본 에이전트는 OpenCode 지만, 아래 한 줄 명령으로 다른 에이전트를 추가로 설치해 쓸 수도 있다. (ubuntu 안에서 실행)

| 에이전트 | 설치 명령 |
|---|---|
| **pi** | `curl -fsSL https://pi.dev/install.sh \| sh` |
| **Claude Code** (유료 Claude 계정 필요) | `curl -fsSL https://claude.ai/install.sh \| bash` |

**실행은 반드시 `~/workspace/auto_dev_loop` 폴더로 이동한 뒤에 한다.** 이 폴더에 개발 규칙과 프로젝트 구조가 들어 있어서, 다른 폴더에서 켜면 그 규칙을 읽지 못한다.

```bash
cd ~/workspace/auto_dev_loop
pi          # 또는 claude
```

매번 `cd` 하기 번거롭다면 `devloop` 처럼 한 줄로 켜는 alias 를 `~/.bashrc` 에 등록해 둔다. (아래 명령을 한 번만 실행 → 이후 새 셸부터 `devpi`, `devclaude` 사용)

```bash
echo "alias devpi='cd ~/workspace/auto_dev_loop && pi'" >> ~/.bashrc
echo "alias devclaude='cd ~/workspace/auto_dev_loop && claude'" >> ~/.bashrc
source ~/.bashrc
```

> 이 설치 스크립트는 OpenCode 만 설정한다. pi / Claude Code 는 각자의 설치기와 로그인(인증), 권한 승인 설정을 따로 거쳐야 하며, 자동 승인 설정(`opencode.json`)은 적용되지 않는다.

## 기존 termux ubuntu 사용자들을 위한 ubuntu 내부 전용 설치법

> ⚠️ **위의 부트스트랩 스크립트를 실행한 사람은 이 단락이 필요 없다** — 이미 자동으로 실행되었다. 읽지 말고 넘어갈 것.
> 이미 Termux 에 Ubuntu(proot)를 쓰고 있는 사람이 **Ubuntu 안에서** 개발환경만 설치/업데이트할 때 쓴다.

```bash
curl -fsSL https://raw.githubusercontent.com/akthfdyd/termux_ai_dev_setup/main/install.sh | bash
```

끝. **재실행 = 업데이트**(멱등) — 이미 설치된 것은 건너뛰고, git 저장소는 `git pull` 로 갱신된다.

설치 중 **어떤 질문도 묻지 않고** 끝까지 진행된다. 브라우저 환경용 Node.js 는 시스템 설치 없이
`~/.local/share/adl-node` 아래에 단독으로 깔린다.

설치가 끝나면 **auto_dev_loop 폴더에서 OpenCode 가 바로 실행**된다 (터미널에서 실행한 경우).
이후에도 어디서든 **`devloop`** 한 줄로 auto_dev_loop 폴더에서 OpenCode 를 시작할 수 있다.
자동 실행을 끄려면 `OPENCODE_AUTOSTART=0`.

## 설치되는 것 / 만들어지는 것

| 대상 | 위치 | 비고 |
|---|---|---|
| apt 패키지 | 시스템 | git, curl, ca-certificates, php-cli — 설치 시점 apt 최신 버전 |
| OpenCode 코딩 에이전트 | `~/.opencode/bin/` | opencode.ai 공식 설치 스크립트 |
| Node.js 22+ | `~/.local/share/adl-node/` | 브라우저(playwright)용 단독 설치 — 시스템 미수정, 새 셸 PATH 에만 등록 (예전 `pi-node` 폴더도 인식) |
| browser-test | `/root/workspace/browser-test/` | [github.com/akthfdyd/termux_browser_test](https://github.com/akthfdyd/termux_browser_test) 클론 후 구성 (아래 상세) |
| auto_dev_loop | `/root/workspace/auto_dev_loop/` | [github.com/akthfdyd/auto_dev_loop](https://github.com/akthfdyd/auto_dev_loop) 클론 (feature/termux) |
| OpenCode 전역 규칙 | `~/.config/opencode/AGENTS.md` | 환경변수/설치/헤드리스 브라우저 규칙. 내용이 달라질 때만 백업 후 교체 (재실행해도 백업이 쌓이지 않음) |
| OpenCode 기본 설정 | `~/.config/opencode/opencode.json` | 자동 승인 모드(권한 확인 창 없이 진행). 없을 때만 생성 (기존 설정 존중) |
| OpenCode PATH 등록 | `~/.bashrc` | 마커 블록(`# [ai_dev_setup opencode PATH]`) — 새 셸부터 `opencode` 명령 사용 가능, 중복 등록 안 됨 |
| devloop 명령 | `/usr/local/bin/devloop` | 어디서든 `devloop` 한 줄 → auto_dev_loop 폴더에서 opencode 실행. opencode 위치를 스스로 탐색 |
| 서비스 자동 시작 | `/usr/local/bin/devloop-services` + `~/.bashrc` | PHP 서버(8000)와 헤드리스 크롬(9222)을 설치 직후 기동하고, 셸 진입 시마다 꺼져 있으면 복구. 마커 블록(`# [ai_dev_setup services autostart]`), 중복 등록 안 됨 |

### browser-test 구성 방식 (시스템 미수정)

시스템에 apt 로 브라우저 관련 패키지를 **하나도 설치하지 않는다**. 전부 `browser-test/` 안에:

- `node_modules/` — playwright-core (npm)
- `$HOME/.cache/ms-playwright/chromium_headless_shell-*/` — Chromium headless shell 바이너리
- `sysroot/` — 실행에 필요한 공유 라이브러리 75개분. `.deb` 를 **압축만 푼 것** (설치 아님, 시스템 무영향).
  aarch64 는 레포 포함 .deb, x86_64 등은 설치 시점 apt 로 호스트 아키텍처 .deb 를 받아 구성
- `bin/webread` — URL → 제목+본문 텍스트 추출 (JS 렌더링 포함)
- `bin/chrome-headless` — chromium CLI 래퍼 (`--dump-dom`, 스크린샷 등)
- `README.md` — 브라우저 도구 사용법 (OpenCode 에이전트가 문제 해결 시 읽는 문서)

래퍼/스크립트는 자기 위치 기준으로 동작하므로 `WORKSPACE_DIR` 을 바꿔 설치해도 된다.

완전 제거: `rm -rf /root/workspace/browser-test ~/.cache/ms-playwright`

## 용량 / 네트워크

- 다운로드 합계 약 350MB 내외 (apt 패키지 + Chromium shell + Node.js + 레포 클론)
- 도달 필요: ports.ubuntu.com, opencode.ai, npm registry, playwright CDN, github.com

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
SKIP_APT=1 SKIP_OPENCODE=1 SKIP_BROWSER=1 SKIP_ADL=1 SKIP_OCCONF=1 SKIP_SERVICES=1 SKIP_VERIFY=1 bash install.sh
                                                # 단계별 건너뛰기 (재실행/부분 재설치)
ADL_BRANCH=main bash install.sh                 # auto_dev_loop 브랜치 변경
FORCE_BROWSER=1 bash install.sh                 # 미지원 아키텍처에서도 브라우저 설치 강제 시도
NODE_VERSION=22.23.0 bash install.sh            # 단독 설치할 Node.js 버전 지정
OPENCODE_AUTOSTART=0 bash install.sh            # 설치 후 opencode 자동 실행 끄기
```

## 문제 해결

- **"클론 실패"** → 세 레포가 모두 공개(public)인지, 브랜치 이름(`feature/termux`)이 맞는지 확인
- **Chromium 실행 시 라이브러리 not found** → `browser-test/README.md` §4.3 (부족한 패키지 .deb 를 `debs/` 에 추가 후 재실행)
- **opencode 설치 실패 / 설치 후에도 opencode 를 못 찾음** → 설치 로그 `/tmp/ai_dev_setup_opencode_install.log` 확인.
  opencode 를 직접 설치한 뒤 이 스크립트를 다시 실행하면 설치 위치(`~/.opencode/bin`, `~/.local/bin`)를
  자동 감지해 재설치를 건너뛴다
- **opencode 를 못 찾음 (일상 사용)** → 설치 스크립트가 `~/.bashrc` 에 opencode PATH 를 등록하므로 새 셸에서 다시 시도.
  어디서든 `devloop` 명령도 사용 가능 (opencode 위치를 스스로 탐색)
- **아키텍처** → aarch64(검증 환경, 레포의 arm64 .deb 사용), x86_64(자동 대응 — sysroot 를 설치 시점 apt 로 구성),
  그 외(armv7, riscv64 등)는 playwright 가 리눅스 Chromium 빌드를 제공하지 않아 **브라우저만 자동 건너뛰고**
  opencode · auto_dev_loop 등 나머지는 그대로 설치된다 (굳이 시도하려면 `FORCE_BROWSER=1` 로 재실행)
- **스크린샷/PDF 의 글자가 □ 로 깨짐** → 폰트 미설치 때문 (텍스트 추출에는 영향 없음). `browser-test/README.md` §2.3 참조

## 참고사항

- **모델 선택** — OpenCode 에서 **`/models`** 명령으로 사용할 모델을 고른다 (무료 모델 목록이 보인다).
- **다른 서비스의 모델 사용** — **`/connect`** 명령으로 API KEY 를 등록한다 (인증은 개인별 — 설치 스크립트는 건드리지 않음).
- **자동 승인 모드** — 설치 스크립트가 `~/.config/opencode/opencode.json` 에 모든 권한을 허용(`allow`)하도록 기록해 두어, 개발 도중 "허용하시겠습니까?" 확인 창에서 멈추지 않는다. 확인을 받고 싶다면 이 파일의 `permission` 값을 `ask` 로 바꾼다.
