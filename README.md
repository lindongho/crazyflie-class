# UAM 제어 · Crazyflie 실습

Ubuntu만 설치된 노트북에서 시작해서 **설치 → RViz2 시뮬레이션 → 실제 드론 비행**까지 터미널 명령어로 진행합니다.

| 항목 | 버전 |
|---|---|
| 운영체제 | **Ubuntu 24.04 LTS** (64bit, x86_64) |
| ROS 2 | Jazzy (RViz2 포함) |
| 드론 | Crazyflie 2.1(+) · Crazyradio · Lighthouse 위치 시스템 |
| 소요 시간 | 처음 설치 30~40분 (인터넷 속도에 따라 다름) |

> 터미널 열기 `Ctrl + Alt + T` · 터미널에 붙여넣기 `Ctrl + Shift + V` · 실행 중인 프로그램 끄기 `Ctrl + C`

---

## 0. 한눈에 보기

```
① 설치 (처음 한 번)   →  ② 시뮬레이션 (RViz2)   →  ③ 실제 비행
   install.sh             uamsim + 예제 코드          uamdrone → uamscan → uamreal + 같은 예제 코드
```

| 명령 | 하는 일 |
|---|---|
| `uamcheck` | 설치 상태 점검 (✔ / ✘) |
| `uam` | 내 실습 폴더 `~/UAM_CPT` 로 이동 |
| `uamsim` / `uamsim 3` | 시뮬레이터 + RViz2 (드론 1대 / 3대) |
| `uamdrone 707` | 내 드론 등록 (드론 라벨의 번호) |
| `uamscan` | Crazyradio 로 드론 찾기 + 배터리 · 위치 확인 |
| `uamreal` | 실제 드론 서버 + RViz2 |
| `uamstop` | 남아 있는 시뮬레이터/서버/RViz2 정리 |

---

## 1. 설치 (처음 한 번)

### 1-1. 저장소 받기 + 설치 실행

터미널에 **아래 한 줄**을 붙여넣고 Enter. 관리자 비밀번호를 한 번 묻습니다 (입력해도 화면에 안 보이는 것이 정상).

```bash
sudo apt update && sudo apt install -y git && git clone https://github.com/lindongho/crazyflie-class.git ~/crazyflie-class && bash ~/crazyflie-class/install.sh
```

설치 내용 (Step 0~9, 자동 진행):

| Step | 내용 |
|---|---|
| 0 | Ubuntu 24.04 확인, git · pip · 빌드 도구 |
| 1 | ROS 2 Jazzy Desktop (RViz2 · rqt 포함) |
| 2 | Crazyradio USB 권한 (plugdev 그룹, udev 규칙) |
| 3 | cflib (드론 통신 라이브러리) |
| 4 | cfclient (드론 GUI 프로그램) |
| 5 | Crazyswarm2 다운로드 · 빌드 (`~/crazyswarm2_ws`) |
| 6 | **환경변수 자동 설정** (`~/.bashrc`: ROS 2 source, `ROS_DOMAIN_ID`, PATH, uam 명령) |
| 7 | 시뮬레이션용 라이브러리 (rowan, nicegui, cffirmware) |
| 8 | 실습 폴더 `~/UAM_CPT` 에 예제 복사 |
| 9 | VS Code + Python 확장 |

마지막에 점검표가 나오고 **`모든 필수 항목 통과!`** 가 보이면 성공입니다.

- 설치 중에는 노트북 **전원을 꽂아 두세요.**
- 노란 경고(warning)가 많이 나오는 것은 정상입니다.

### 1-2. 로그아웃 → 다시 로그인

Crazyradio USB 권한은 다시 로그인해야 적용됩니다. (재부팅해도 됩니다.)

### 1-3. 확인

**새 터미널**을 열고:

```bash
uamcheck
```

`실패 0` 이면 준비 완료. ✘ 가 있으면 줄 끝에 나온 Step 번호만 다시 실행합니다:

```bash
bash ~/crazyflie-class/install.sh --step 5     # 예: Step 5만 다시
```

> 설치 기록은 `~/uam_setup.log` 에 남습니다. 문제가 생기면 이 파일 맨 아래를 확인하세요.

---

## 2. 시뮬레이션 (RViz2)

터미널을 **2개** 엽니다.

**터미널 A** — 시뮬레이터 + RViz2 (계속 켜 둠)

```bash
uamsim
```

RViz2 창이 뜨고 격자 가운데에 드론(cf701)이 보입니다.

**터미널 B** — 비행 코드 실행

```bash
uam
python3 01_hover.py
```

RViz2 에서 드론이 0.5 m 이륙 → 5초 호버링 → 착륙하면 성공!

### 예제 코드 (`~/UAM_CPT`)

| 파일 | 내용 | 배우는 것 |
|---|---|---|
| `01_hover.py` | 이륙 → 호버링 → 착륙 | `takeoff`, `land`, `timeHelper.sleep` |
| `02_square.py` | 한 변 0.6 m 정사각형 | `goTo` 웨이포인트 비행 |
| `03_read_pose.py` | 호버링하며 위치 · 배터리 출력 | `get_position`, `get_status` |
| `04_circle.py` | 반지름 0.3 m 원 2바퀴 | `cmdFullState` 스트리밍 명령, 삼각함수 |
| `05_formation_3.py` | 3대 일렬 → V자 편대 | 여러 대 동시 제어 (**`uamsim 3`** 으로 실행) |
| `10_my_mission.py` | 나만의 경로 (과제 템플릿) | waypoints 를 바꿔 보기 |

3대 편대 예제는 터미널 A 를 `Ctrl + C` 로 끄고 `uamsim 3` 으로 다시 켠 뒤 실행합니다.

```bash
python3 05_formation_3.py
```

코드는 VS Code 로 열어 고칩니다: `code ~/UAM_CPT`

### 코드의 기본 모양

```python
from uam import start, safe_flight, check_area

swarm, cf, th = start()            # 서버 연결 · 시뮬레이션/실기체 자동 판단 · 비행 전 점검
check_area([(0.0, 0.0, 0.5)])      # 이륙 전에 경로가 비행 구역 안인지 검사

with safe_flight(swarm):           # 이 안에서 Ctrl+C 나 오류 → 자동 착륙
    cf.takeoff(targetHeight=0.5, duration=3.0)
    th.sleep(4.0)
    cf.goTo([0.3, 0.0, 0.5], yaw=0.0, duration=2.0)
    th.sleep(2.5)
    cf.land(targetHeight=0.04, duration=3.0)
    th.sleep(4.0)
```

- **같은 코드가 시뮬레이션과 실제 드론에서 그대로 동작합니다.** 터미널 A 에 무엇을 켰는지(`uamsim` / `uamreal`)만 다릅니다.
- `uam.py` 는 수업 도우미 파일이니 고치지 마세요.
- 좌표 단위는 m, 시간 단위는 초입니다. `goTo` / `takeoff` 뒤에는 그 시간만큼 `th.sleep` 으로 기다려야 합니다.
- 시뮬레이션은 PC 성능에 따라 **실제 시간보다 느리게** 흐릅니다 (특히 3대). 정상입니다.
- `Warning: No joystick found!` 메시지는 무시해도 됩니다.

---

## 3. 실제 비행

> ⚠️ **비행 전 안전 수칙**
> - 반드시 **시뮬레이션에서 먼저 성공한 코드**만 실기체로 비행합니다.
> - 드론은 비행 구역 **바닥 가운데**에 두고, 사람은 구역 밖으로 나갑니다.
> - 배터리는 **3.8 V 이상** (uamscan 으로 확인). 프로펠러 방향 · 파손을 확인합니다.
> - 이상하면 바로 터미널 B 에서 **`Ctrl + C`** → 자동 착륙. 그래도 위험하면 드론 전원을 끕니다.
> - 실기체 비행 구역: `|x|, |y| ≤ 1.0 m`, `0.2 m ≤ 고도 ≤ 1.0 m` — 벗어나는 경로는 이륙하지 않습니다.

### 3-1. 내 드론 등록 (처음 한 번, 드론이 바뀌면 다시)

드론에 붙은 **번호 라벨**을 확인하고 (예: 707):

```bash
uamdrone 707            # 채널이 80이 아니면:  uamdrone 707 100
```

→ `~/UAM_CPT/config/my_drone.yaml` 이 만들어집니다. (주소 `radio://0/80/2M/E7E7E7E707`)

### 3-2. 드론 확인

Crazyradio 를 USB 에 꽂고, 드론 전원을 켜서 비행 구역 가운데 바닥에 둡니다.

```bash
uamscan
```

정상이면:

```
찾음: radio://0/80/2M/E7E7E7E707
  배터리 : 4.05 V  ✔
  위치   : (+0.02, -0.01, +0.00) m  ✔ Lighthouse 좌표 정상
```

### 3-3. 비행

**터미널 A** — 실기체 서버 + RViz2 (계속 켜 둠)

```bash
uamreal
```

드론 연결 메시지가 나오고 RViz2 에 드론 위치가 보일 때까지 기다립니다 (5~10초).

**터미널 B** — 시뮬레이션에서 쓰던 코드 그대로

```bash
uam
python3 01_hover.py
```

`start()` 가 자동으로 **위치 · 배터리를 점검**한 뒤 3초 카운트다운 후 이륙합니다. 점검에 실패하면 이유를 알려 주고 이륙하지 않습니다.

추천 순서: `01_hover.py` → `03_read_pose.py` → `02_square.py` → `04_circle.py` → `10_my_mission.py`

비행이 끝나면 드론이 **착륙한 것을 확인한 뒤** 터미널 A 를 `Ctrl + C` 로 끕니다.

---

## 4. 매 수업 시작 루틴

설치 후에는 `source` 같은 명령을 직접 칠 필요가 없습니다. 새 터미널이 열릴 때마다 환경이 자동으로 설정됩니다.

```bash
cd ~/crazyflie-class && git pull      # 강사가 올린 최신 자료 받기 (예제는 ~/UAM_CPT 에 따로 있어 내 코드는 안전)
bash install.sh --step 8              # 새 예제 파일이 추가됐다면 실습 폴더로 복사 (기존 파일은 덮어쓰지 않음)
```

| 상황 | 터미널 A | 터미널 B |
|---|---|---|
| 시뮬레이션 1대 | `uamsim` | `uam` → `python3 파일.py` |
| 시뮬레이션 3대 | `uamsim 3` | `uam` → `python3 05_formation_3.py` |
| 실제 비행 | `uamreal` | `uam` → `python3 파일.py` |
| 드론 GUI 점검 · 펌웨어 | `cfclient` | (uamreal 은 끈 상태에서) |

---

## 5. 문제 해결

| 증상 | 해결 |
|---|---|
| `uamsim: command not found` | 새 터미널을 열었는지 확인 → 그래도 안 되면 `bash ~/crazyflie-class/install.sh --step 6` |
| `crazyflie_server 가 없습니다` | 터미널 A 에서 `uamsim` 또는 `uamreal` 을 먼저 실행 |
| `이미 crazyflie_server 가 실행 중` | 이전에 켠 것이 남아 있음 → `uamstop` |
| 터미널 B 가 멈춰서 아무 일도 없음 | 터미널 A 서버가 죽었는지 확인 (`ros2 node list` 에 `/crazyflie_server`) → `uamstop` 후 다시 |
| 시뮬레이터 터미널에 `goTo from low-level modes not yet supported` 후 종료 | `cmdFullState` 직후에 `goTo` 를 썼음. `notifySetpointsStop()` 뒤에는 `land` 만 사용 (시뮬레이터 제한) → `uamsim` 다시 |
| RViz2 실행 시 `symbol lookup error` | VS Code 터미널 대신 **Ubuntu 기본 터미널**에서 실행 |
| `No module named cffirmware` | `bash ~/crazyflie-class/install.sh --step 7` |
| `uamscan` 에서 드론을 못 찾음 | 드론 전원 · 배터리 / Crazyradio 꽂힘(`lsusb`) / cfclient · uamreal 끄기 / 로그아웃 후 다시 로그인 했는지(`groups` 에 plugdev) / 번호 · 채널 확인(`uamscan 707`) |
| `Crazyradio 가 보이지 않습니다` | 다른 USB 포트에 꽂기, `lsusb \| grep -iE '1915\|35f0'` |
| `배터리 부족` | 충전된 배터리로 교체 (3.8 V 이상) |
| `Lighthouse 좌표가 틀렸습니다` / 위치가 이상 | 드론을 바닥에 두고 다시, Lighthouse 기지국 전원 확인 → 강사에게 문의 |
| 옆 사람 드론이 내 RViz2 에 보임 | 설치 시 `ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST` 로 막혀 있음. `uamcheck` 의 Step 6 확인 |

그래도 안 되면 `uamcheck` 결과와 `~/uam_setup.log` 맨 아래 20줄을 캡처해서 강사에게 보여 주세요.

---

## 폴더 구조

```
~/crazyflie-class/        ← 이 저장소 (git pull 로 업데이트, 직접 고치지 않기)
├── install.sh            설치 · 점검 스크립트
├── bin/                  uamsim · uamreal · uamdrone · uamscan · uamcheck · uamstop
├── config/               sim_1.yaml · sim_3.yaml · real_template.yaml
├── examples/             예제 원본 + uam.py (수업 도우미)
├── tools/scan_drones.py  uamscan 본체
└── docs/TEACHER.md       강사용 메모

~/UAM_CPT/                ← 내 실습 폴더 (여기서 코드를 고치고 실행)
├── 01_hover.py ... 10_my_mission.py, uam.py
└── config/               my_drone.yaml (uamdrone 이 만듦), sim_*.yaml

~/crazyswarm2_ws/         Crazyswarm2 (ROS 2 워크스페이스, 설치 스크립트가 빌드)
~/crazyflie-firmware/     시뮬레이터용 펌웨어 바인딩 소스
```

## 참고

- Crazyswarm2: https://imrclab.github.io/crazyswarm2/
- Bitcraze (Crazyflie) 문서: https://www.bitcraze.io/documentation/
- 이 저장소의 코드는 MIT 라이선스입니다. Crazyswarm2 · crazyflie-firmware · cflib 는 설치 시 각 공식 저장소에서 받으며, 각자의 라이선스를 따릅니다.
