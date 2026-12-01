# 강사용 메모

## 수업 전 준비

- **드론**: 라벨 번호 = 이름 `cf7XX` = 주소 `E7E7E7E7XX` 로 맞춰 둡니다 (cfclient → Connect → Configure 2.x).
  채널이 80이 아닌 드론은 학생에게 `uamdrone 7XX <채널>` 로 알려 줍니다.
  같은 공간에서 여러 대가 날면 **드론마다 채널을 나누는 것**이 안정적입니다 (예: 80 / 90 / 100 …, Crazyradio 하나 = 학생 노트북 하나).
- **Lighthouse**: 강의실 기지국 설정은 `docs/lighthouse_classroom.yaml` (cfclient → Lighthouse Positioning → Manage geometry → Load).
  드론마다 한 번 써 두면 플래시에 저장됩니다. 원점(0, 0)이 비행 구역 가운데가 되도록 합니다.
- **비행 구역 제한**: `examples/uam.py` 의 `REAL_LIMIT_XY`, `REAL_LIMIT_Z`, `MIN_BATTERY_V`.
  바꾼 뒤 push 하면 학생은 `git pull && bash install.sh --step 8` 로 `uam.py` 가 갱신됩니다 (uam.py 만 항상 덮어씀).
- **펌웨어 파라미터** (모든 설정 파일 공통): Kalman(estimator 2) + Mellinger(controller 2), high-level commander 사용.
  PID 로 바꾸려면 `config/*.yaml` 의 `controller: 1`.

## 고정된 버전 (install.sh 맨 위)

| 구성 | 버전 |
|---|---|
| crazyswarm2 | `9c722a9` (2026-06-29) |
| motion_capture_tracking | `8b6ccac` |
| crazyflie-firmware (시뮬레이터 바인딩) | 태그 `2026.04` |
| cflib / cfclient | 0.1.34 / 2026.8.1 |
| nicegui | 1.4.21 (더 새 버전은 Crazyswarm2 GUI 깨짐) |

강사 PC(Ubuntu 24.04)에서 검증한 조합입니다. 올릴 때는 강사 PC에서 먼저 확인 후 바꿉니다.

## 확인된 시뮬레이터 특성

- 시뮬레이터는 `/cfXXX/pose` 를 내보내지 않고 `/tf` 만 내보냅니다 → `uam.py` 가 `/tf` 를 받아 `cf.get_position()` 을 채웁니다.
- 시뮬레이터는 `cmdPosition` 을 지원하지 않습니다 → 원 비행은 `cmdFullState` 사용 (실기체도 지원).
- 스트리밍(`cmdFullState`) 직후 `goTo` 를 부르면 시뮬레이터 서버가 죽습니다 (`land` 는 가능).
- 시뮬레이션 속도는 강사 PC 기준 실시간의 약 0.35배(1대), 0.15배(3대). RViz2 가 CPU 를 많이 씁니다.

## 여러 대 실기체 (강사 시연)

`config/real_template.yaml` 을 복사해 robots 에 여러 대를 넣고 `initial_position` 을 실제 놓은 위치로 맞춘 뒤:

```bash
uamreal ~/UAM_CPT/config/my_swarm.yaml
python3 05_formation_3.py
```
