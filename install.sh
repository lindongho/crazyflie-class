#!/usr/bin/env bash
# =====================================================================
#  UAM 제어 · Crazyflie 실습 환경 자동 설치  (Ubuntu 24.04 + ROS 2 Jazzy)
#  https://github.com/lindongho/crazyflie-class
#
#  사용법 (저장소 폴더 안에서)
#    bash install.sh            전체 설치 (처음 한 번, 약 30~40분)
#    bash install.sh --check    설치 상태만 확인 (아무것도 바꾸지 않음)
#    bash install.sh --step 5   특정 Step만 다시 실행 (번호는 --list)
#    bash install.sh --list     Step 목록 보기
#
#  여러 번 실행해도 안전합니다. 이미 설치된 단계는 건너뜁니다.
#  설치 기록: ~/uam_setup.log
# =====================================================================
set -o pipefail

# ---------- 수업에서 고정하는 버전 (강사 PC에서 검증한 조합) ----------
FW_TAG="2026.04"                                          # crazyflie-firmware
CS2_COMMIT="9c722a9857617c68dba63c94a91e1cc2aef4601e"     # IMRCLab/crazyswarm2 (main, 2026-06-29)
MCT_COMMIT="8b6ccacd0a92a799efa08ef459b043b5c6431d35"     # IMRCLab/motion_capture_tracking (ros2)
CFLIB_VER="0.1.34"
CFCLIENT_VER="2026.8.1"
NICEGUI_VER="1.4.21"                  # 이보다 새 버전은 API가 바뀌어 Crazyswarm2 GUI가 깨짐
NUMPY_SPEC="numpy>=2.2,<2.5"          # cfclient 요구 범위(<2.5) 안에서

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"      # 이 저장소 폴더
WS="$HOME/crazyswarm2_ws"
FW="$HOME/crazyflie-firmware"
LOG="$HOME/uam_setup.log"
CPT="$HOME/UAM_CPT"                                       # 학생 실습 폴더 (내 코드는 여기서)
PIP=(python3 -m pip install --user --break-system-packages)

# ---------- 출력 도우미 ----------
if [ -t 1 ]; then
  B=$'\e[1m'; G=$'\e[32m'; R=$'\e[31m'; Y=$'\e[33m'; C=$'\e[36m'; N=$'\e[0m'
else B=; G=; R=; Y=; C=; N=; fi
PASS=0; FAIL=0; WARN=0

title() { printf '\n%s━━━ Step %s · %s ━━━%s\n' "$C$B" "$1" "$2" "$N"; echo "== STEP $1: $2 ($(date))" >>"$LOG"; }
info()  { printf '   %s\n' "$*"; }
ok()    { printf '   %s✔%s %s\n' "$G" "$N" "$*"; PASS=$((PASS+1)); }
bad()   { printf '   %s✘%s %s\n' "$R" "$N" "$*"; FAIL=$((FAIL+1)); }
warn()  { printf '   %s!%s %s\n' "$Y" "$N" "$*"; WARN=$((WARN+1)); }
run()   { # 명령 실행, 출력은 로그로. 실패 시 마지막 로그 몇 줄을 보여 줌
  printf '   %s$ %s%s\n' "$B" "$*" "$N"
  echo "\$ $*" >>"$LOG"
  if ! "$@" >>"$LOG" 2>&1; then
    printf '   %s✘ 실패:%s %s\n' "$R" "$N" "$*"; tail -n 8 "$LOG" | sed 's/^/     │ /'
    return 1
  fi
}
ros_env() { # ROS setup 스크립트는 set -u 와 맞지 않으므로 그대로 source
  [ -f /opt/ros/jazzy/setup.bash ] && source /opt/ros/jazzy/setup.bash
  [ -f "$WS/install/setup.bash" ] && source "$WS/install/setup.bash"
  return 0
}
clone_pinned() { # clone_pinned URL 폴더 커밋 [브랜치]
  local url=$1 dir=$2 commit=$3
  if [ ! -d "$dir/.git" ]; then
    run git clone "$url" "$dir" || return 1
    run git -C "$dir" checkout -q "$commit" && ok "$(basename "$dir") @ ${commit:0:7}"
  elif [ -n "$(git -C "$dir" status --porcelain --untracked-files=no)" ]; then
    warn "$(basename "$dir") 에 직접 고친 파일이 있어 버전 고정을 건너뜀 ($(git -C "$dir" rev-parse --short HEAD))"
  else
    git -C "$dir" cat-file -e "$commit" 2>/dev/null || run git -C "$dir" fetch -q origin
    run git -C "$dir" checkout -q "$commit" && ok "$(basename "$dir") @ ${commit:0:7}"
  fi
}

# =====================================================================
#  설치 단계
# =====================================================================
step0_check() {
  title 0 "기존 설치 확인 · 기본 도구"
  . /etc/os-release
  if [ "${VERSION_ID:-}" = "24.04" ]; then ok "Ubuntu $VERSION_ID ($VERSION_CODENAME) → ROS 2 Jazzy"
  else
    bad "Ubuntu 24.04가 필요합니다 (현재: ${PRETTY_NAME:-알 수 없음})"
    info "Ubuntu 22.04는 ROS 2 Humble용이라 이 수업 환경과 호환되지 않습니다"
    return 1
  fi
  [ "$(uname -m)" = "x86_64" ] && ok "CPU: x86_64" || warn "CPU가 $(uname -m) 입니다 (x86_64 노트북 기준으로 검증됨)"
  if [ -f /opt/ros/jazzy/setup.bash ]; then ok "ROS 2 Jazzy가 이미 있음 → Step 1은 건너뜀"
  else info "ROS 2 없음 → Step 1에서 설치"; fi
  { ping -c1 -W3 github.com >/dev/null 2>&1 || ping -c1 -W3 8.8.8.8 >/dev/null 2>&1; } \
    && ok "인터넷 연결" || warn "인터넷 확인 실패 (방화벽이면 무시 가능)"
  run sudo apt-get update
  run sudo apt-get install -y software-properties-common curl wget gpg git \
      build-essential python3-pip python3-venv python3-yaml locales usbutils \
      libxcb-xinerama0 libxcb-cursor0 libusb-1.0-0 && ok "기본 도구 설치"
}

step1_ros() {
  title 1 "ROS 2 Jazzy 설치"
  if [ -f /opt/ros/jazzy/setup.bash ]; then ok "ROS 2 Jazzy 이미 설치됨 → 건너뜀"; return 0; fi
  run sudo locale-gen en_US en_US.UTF-8
  run sudo update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
  run sudo add-apt-repository -y universe
  if ! ls /etc/apt/sources.list.d/ 2>/dev/null | grep -q '^ros2'; then
    run sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key \
        -o /usr/share/keyrings/ros-archive-keyring.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu noble main" \
      | sudo tee /etc/apt/sources.list.d/ros2.list >/dev/null && ok "ROS 2 저장소 등록"
  else ok "ROS 2 저장소 이미 등록됨"; fi
  run sudo apt-get update
  info "ros-jazzy-desktop 설치 중… (RViz2 · rqt 포함, 5~10분)"
  run sudo apt-get install -y ros-jazzy-desktop && ok "ROS 2 Jazzy 설치 완료"
}

step2_udev() {
  title 2 "Crazyradio USB 권한"
  getent group plugdev >/dev/null || run sudo groupadd plugdev
  if id -nG "$USER" | grep -qw plugdev; then ok "$USER 는 이미 plugdev 그룹"
  else run sudo usermod -a -G plugdev "$USER" && warn "plugdev 그룹 추가됨 → 설치 후 꼭 로그아웃/로그인"; fi
  # Crazyradio PA · Crazyradio 2.0 · Crazyflie USB 케이블
  sudo tee /etc/udev/rules.d/99-crazyradio.rules >/dev/null <<'EOF'
SUBSYSTEM=="usb", ATTRS{idVendor}=="1915", ATTRS{idProduct}=="7777", MODE="0664", GROUP="plugdev"
SUBSYSTEM=="usb", ATTRS{idVendor}=="1915", ATTRS{idProduct}=="0101", MODE="0664", GROUP="plugdev"
SUBSYSTEM=="usb", ATTRS{idVendor}=="35f0", ATTRS{idProduct}=="bad2", MODE="0664", GROUP="plugdev"
SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="5740", MODE="0664", GROUP="plugdev"
EOF
  run sudo udevadm control --reload-rules && run sudo udevadm trigger && ok "udev 규칙 적용 (99-crazyradio.rules)"
}

step3_cflib() {
  title 3 "cflib (crazyflie-lib-python)"
  run "${PIP[@]}" "cflib==$CFLIB_VER" "$NUMPY_SPEC" && ok "cflib $CFLIB_VER"
}

step4_cfclient() {
  title 4 "cfclient (Crazyflie GUI)"
  info "PyQt6 · pyqtgraph · vispy를 함께 받으므로 2~3분 걸립니다"
  run "${PIP[@]}" "cfclient==$CFCLIENT_VER" "cflib==$CFLIB_VER" "$NUMPY_SPEC" && ok "cfclient $CFCLIENT_VER"
}

step5_crazyswarm2() {
  title 5 "Crazyswarm2 설치 · 빌드"
  run sudo apt-get install -y python3-colcon-common-extensions python3-rosdep \
      python3-vcstool ros-jazzy-tf-transformations ros-jazzy-teleop-twist-keyboard \
      ros-jazzy-rviz2 && ok "ROS 의존성"
  mkdir -p "$WS/src"
  clone_pinned https://github.com/IMRCLab/crazyswarm2 "$WS/src/crazyswarm2" "$CS2_COMMIT" || return 1
  run git -C "$WS/src/crazyswarm2" submodule update --init --recursive
  clone_pinned https://github.com/IMRCLab/motion_capture_tracking.git "$WS/src/motion_capture_tracking" "$MCT_COMMIT" || return 1
  run git -C "$WS/src/motion_capture_tracking" submodule update --init --recursive && ok "서브모듈"
  [ -f /etc/ros/rosdep/sources.list.d/20-default.list ] || run sudo rosdep init
  ros_env
  run rosdep update
  run rosdep install --from-paths "$WS/src" --ignore-src -r -y && ok "rosdep"
  info "colcon build 중… (5~10분, 노란 경고는 정상)"
  if ( cd "$WS" && run colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Release ); then
    ok "빌드 완료: $(grep -oE 'Summary: [0-9]+ packages finished' "$LOG" | tail -1)"
  else bad "빌드 실패 (--- FAILED 패키지는 ~/uam_setup.log 에서 확인)"; return 1; fi
}

step6_bashrc() {
  title 6 "터미널 자동 환경 (~/.bashrc)"
  [ -f "$HOME/.bashrc.uam_backup" ] || cp "$HOME/.bashrc" "$HOME/.bashrc.uam_backup" 2>/dev/null
  # 예전 블록 · 중복 줄을 지우고 한 번만 다시 추가
  sed -i -e '/^# >>> UAM_CPT >>>/,/^# <<< UAM_CPT <<</d' \
         -e '\#^source /opt/ros/jazzy/setup.bash#d' \
         -e '\#^source ~/crazyswarm2_ws/install/setup.bash#d' \
         -e '\#^export PATH="$HOME/.local/bin:$PATH"#d' "$HOME/.bashrc"
  cat >>"$HOME/.bashrc" <<EOF
# >>> UAM_CPT >>>  (crazyflie-class/install.sh 가 관리하는 블록 — 직접 고치지 마세요)
export UAM_REPO="$REPO"
export PATH="\$HOME/.local/bin:\$UAM_REPO/bin:\$PATH"
[ -f /opt/ros/jazzy/setup.bash ] && source /opt/ros/jazzy/setup.bash
[ -f ~/crazyswarm2_ws/install/setup.bash ] && source ~/crazyswarm2_ws/install/setup.bash
export ROS_DOMAIN_ID=42                         # 터미널 A·B가 같은 번호여야 통신
export ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST  # 옆자리 PC 드론과 섞이지 않게
alias uam='cd ~/UAM_CPT'
# <<< UAM_CPT <<<
EOF
  ok "~/.bashrc 설정 (원본 백업: ~/.bashrc.uam_backup)"
  chmod +x "$REPO"/bin/* 2>/dev/null
  ok "새 명령: uamcheck · uamsim · uamdrone · uamscan · uamreal · uamstop"
}

step7_sim() {
  title 7 "시뮬레이션 의존성 (rowan · nicegui · cffirmware)"
  # matplotlib: numpy 2.x가 Ubuntu 기본 matplotlib(numpy 1.x용)과 충돌하는 것을 막음
  run "${PIP[@]}" rowan "nicegui==$NICEGUI_VER" "$NUMPY_SPEC" matplotlib \
    && ok "rowan · nicegui $NICEGUI_VER · numpy · matplotlib"
  run sudo apt-get install -y swig python3-dev
  if [ ! -d "$FW/.git" ]; then
    run git clone --branch "$FW_TAG" --single-branch --recursive \
        https://github.com/bitcraze/crazyflie-firmware.git "$FW" || return 1
  else ok "crazyflie-firmware 소스 있음 ($(git -C "$FW" describe --tags 2>/dev/null))"; fi
  ( cd "$FW" && run make cf2_defconfig && run make bindings_python ) || { bad "바인딩 빌드 실패"; return 1; }
  local site so; site="$(python3 -m site --user-site)"; mkdir -p "$site"
  so="$(ls "$FW"/build/_cffirmware*.so 2>/dev/null | head -1)"
  if [ -n "$so" ]; then cp "$so" "$FW/build/cffirmware.py" "$site/" && ok "바인딩을 $site 에 복사"
  else bad "_cffirmware*.so 를 찾지 못함"; return 1; fi
  python3 -c "import cffirmware" 2>/dev/null && ok "cffirmware OK" || bad "import cffirmware 실패"
}

step8_workspace() {
  title 8 "실습 폴더 ~/UAM_CPT · 예제 복사"
  # 예전 설치(바탕화면/UAM_CPT 바로가기)는 그대로 둠
  mkdir -p "$CPT/config" "$CPT/.vscode"
  local f n=0
  for f in "$REPO"/examples/[0-9]*.py; do
    if [ ! -e "$CPT/$(basename "$f")" ]; then cp "$f" "$CPT/"; n=$((n+1)); fi
  done
  cp "$REPO/examples/uam.py" "$CPT/uam.py"        # 도우미는 항상 최신으로
  for f in "$REPO"/config/sim_*.yaml; do
    [ -e "$CPT/config/$(basename "$f")" ] || cp "$f" "$CPT/config/"
  done
  ok "예제 ${n}개 새로 복사 → $CPT  (이미 있는 파일은 덮어쓰지 않음)"
  if [ ! -f "$CPT/.vscode/settings.json" ]; then cat >"$CPT/.vscode/settings.json" <<EOF
{
  "python.defaultInterpreterPath": "/usr/bin/python3",
  "python.analysis.extraPaths": [
    "/opt/ros/jazzy/lib/python3.12/site-packages",
    "$WS/install/crazyflie_py/lib/python3.12/site-packages",
    "$WS/install/crazyflie_interfaces/lib/python3.12/site-packages",
    "$FW/build"
  ],
  "files.autoSave": "afterDelay",
  "editor.fontSize": 15,
  "terminal.integrated.fontSize": 14,
  "editor.rulers": [79]
}
EOF
  ok "VS Code 폴더 설정(.vscode/settings.json)"; fi
}

step9_vscode() {
  title 9 "VS Code · 확장"
  if ! command -v code >/dev/null; then
    # snap 판 VS Code는 터미널에서 RViz2 실행 시 symbol lookup error를 일으키므로 apt(.deb) 판을 설치
    if ! ls /etc/apt/sources.list.d/ | grep -q '^vscode'; then
      wget -qO- https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor >"/tmp/ms_$$.gpg"
      run sudo install -D -o root -g root -m 644 "/tmp/ms_$$.gpg" /usr/share/keyrings/microsoft.gpg
      echo "deb [arch=amd64,arm64,armhf signed-by=/usr/share/keyrings/microsoft.gpg] https://packages.microsoft.com/repos/code stable main" \
        | sudo tee /etc/apt/sources.list.d/vscode.list >/dev/null
      rm -f "/tmp/ms_$$.gpg"
    fi
    run sudo apt-get update && run sudo apt-get install -y code && ok "VS Code 설치"
  else ok "VS Code 이미 설치됨 ($(code --version 2>/dev/null | head -1))"; fi
  local ext
  for ext in ms-python.python ms-python.debugpy redhat.vscode-yaml MS-CEINTL.vscode-language-pack-ko; do
    run code --install-extension "$ext" --force && ok "확장: $ext"
  done
}

# =====================================================================
#  점검 (--check)
# =====================================================================
check_all() {
  printf '\n%s━━━ 설치 점검 ━━━%s\n' "$C$B" "$N"
  PASS=0; FAIL=0; WARN=0
  local v
  . /etc/os-release; [ "${VERSION_ID:-}" = "24.04" ] && ok "Step 0 · Ubuntu 24.04" || bad "Ubuntu 24.04 아님 → Step 0"
  v=$(python3 --version 2>&1); [[ "$v" == *"3.12"* ]] && ok "Step 0 · $v" || bad "Python 3.12 아님 ($v)"
  ros_env
  [ "${ROS_DISTRO:-}" = "jazzy" ] && ok "Step 1 · ROS_DISTRO=jazzy" || bad "ROS 2 Jazzy 없음 → --step 1"
  command -v rviz2 >/dev/null && ok "Step 1 · rviz2" || bad "rviz2 없음 → --step 1"
  ls /etc/udev/rules.d/ 2>/dev/null | grep -qE 'crazyradio|bitcraze' && ok "Step 2 · udev 규칙" || bad "udev 규칙 없음 → --step 2"
  if id -nG | grep -qw plugdev; then ok "Step 2 · groups 에 plugdev"
  elif id -nG "$USER" | grep -qw plugdev; then warn "plugdev 추가됨, 아직 미적용 → 로그아웃/로그인"
  else bad "plugdev 그룹 아님 → --step 2"; fi
  if lsusb 2>/dev/null | grep -qiE '1915:7777|35f0:bad2'; then ok "Step 2 · Crazyradio 꽂혀 있음"
  else warn "Crazyradio 안 보임 (꽂지 않았다면 정상)"; fi
  v=$(python3 -c "import cflib,importlib.metadata as m;print(m.version('cflib'))" 2>/dev/null) \
    && ok "Step 3 · cflib $v" || bad "cflib 없음 → --step 3"
  if command -v cfclient >/dev/null || [ -x "$HOME/.local/bin/cfclient" ]; then
    ok "Step 4 · cfclient ($(python3 -c "import importlib.metadata as m;print(m.version('cfclient'))" 2>/dev/null))"
  else bad "cfclient 명령 없음 → 새 터미널, 그래도 없으면 --step 4"; fi
  command -v colcon >/dev/null && ok "Step 5 · colcon" || bad "colcon 없음 → --step 5"
  v=$(ros2 pkg list 2>/dev/null | grep -cE '^crazyflie(_sim|_py|_examples|_interfaces)?$')
  [ "${v:-0}" -ge 5 ] && ok "Step 5 · crazyflie 패키지 ${v}개" || bad "Crazyswarm2 패키지 부족 (${v:-0}/5) → --step 5"
  grep -q '>>> UAM_CPT >>>' "$HOME/.bashrc" && grep -q 'UAM_REPO=' "$HOME/.bashrc" \
    && ok "Step 6 · ~/.bashrc 자동 환경" || bad "~/.bashrc 설정 없음 → --step 6"
  python3 -c "import rowan, nicegui" 2>/dev/null && ok "Step 7 · rowan · nicegui" || bad "rowan/nicegui 없음 → --step 7"
  python3 -c "import numpy, matplotlib.pyplot" 2>/dev/null && ok "Step 7 · numpy $(python3 -c 'import numpy;print(numpy.__version__)') + matplotlib" \
    || bad "numpy/matplotlib 충돌 → --step 7"
  python3 -c "import cffirmware" 2>/dev/null && ok "Step 7 · cffirmware" || bad "cffirmware 없음 → --step 7"
  [ -f "$CPT/uam.py" ] && ok "Step 8 · 실습 폴더 ~/UAM_CPT" || bad "실습 폴더 없음 → --step 8"
  if command -v code >/dev/null; then ok "Step 9 · VS Code $(code --version 2>/dev/null | head -1)"
  else warn "VS Code 없음 (선택) → --step 9"; fi

  printf '\n   %s통과 %d · 경고 %d · 실패 %d%s\n' "$B" "$PASS" "$WARN" "$FAIL" "$N"
  if [ "$FAIL" -eq 0 ]; then
    printf '   %s모든 필수 항목 통과! 새 터미널에서 uamsim 을 입력해 보세요.%s\n' "$G$B" "$N"
  else
    printf '   %s✘ 항목 옆의 --step 번호로 해당 Step만 다시 실행하세요:  bash %s/install.sh --step 번호%s\n' "$R" "$REPO" "$N"
  fi
  [ "$FAIL" -eq 0 ]
}

# =====================================================================
STEPS=(step0_check step1_ros step2_udev step3_cflib step4_cfclient
       step5_crazyswarm2 step6_bashrc step7_sim step8_workspace step9_vscode)
NAMES=("기존 설치 확인 · 기본 도구" "ROS 2 Jazzy (RViz2 포함)" "Crazyradio USB 권한" "cflib" "cfclient"
       "Crazyswarm2 설치 · 빌드" "~/.bashrc 자동 환경 · uam 명령" "시뮬레이션 의존성 · cffirmware"
       "실습 폴더 ~/UAM_CPT · 예제" "VS Code · 확장")

need_sudo() {
  [ "$(id -u)" -eq 0 ] && { echo "sudo 없이 일반 사용자로 실행하세요:  bash install.sh"; exit 1; }
  echo "관리자 비밀번호를 한 번 입력하세요 (입력해도 화면에 표시되지 않습니다)."
  sudo -v || exit 1
  while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &
}

case "${1:-}" in
  --check) check_all; exit $? ;;
  --list)  for i in "${!NAMES[@]}"; do printf '  Step %d  %s\n' "$i" "${NAMES[$i]}"; done; exit 0 ;;
  --step)
    n="${2:-}"; [[ "$n" =~ ^[0-9]$ ]] || { echo "사용법: bash install.sh --step 0~9"; exit 1; }
    need_sudo; "${STEPS[$n]}"; check_all; exit $? ;;
  ""|--all) ;;
  -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
  *) echo "알 수 없는 옵션: $1  (bash install.sh --help)"; exit 1 ;;
esac

echo "${B}UAM 제어 · Crazyflie 실습 환경 설치를 시작합니다.${N}  기록: $LOG"
echo "== install.sh $(date)" >"$LOG"
need_sudo
for s in "${STEPS[@]}"; do
  "$s" || { [ "$s" = step0_check ] && exit 1; warn "이 Step에 문제가 있었습니다. 끝까지 진행 후 점검합니다."; }
done
check_all
echo
echo "${Y}${B}마지막으로: 로그아웃 → 다시 로그인 (Crazyradio 권한 적용) 후 새 터미널에서  uamcheck${N}"
