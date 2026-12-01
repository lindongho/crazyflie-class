"""
UAM 제어 수업 도우미 (이 파일은 고치지 마세요)

    from uam import start, safe_flight, check_area

    swarm, cf, th = start()          # 서버 확인 → 시뮬레이션/실기체 자동 판단 → 비행 전 점검
    check_area([(0, 0, 0.5)])        # 이륙 전에 경로가 비행 구역 안인지 검사
    with safe_flight(swarm):         # Ctrl+C 나 오류가 나면 자동으로 착륙
        cf.takeoff(targetHeight=0.5, duration=3.0)
        ...

같은 코드가 시뮬레이션(uamsim)과 실기체(uamreal) 양쪽에서 그대로 동작합니다.
"""
import math
import subprocess
import sys
from contextlib import contextmanager

# 실기체 비행 구역 (Lighthouse 좌표, 단위 m). 수업 공간에 맞게 강사가 조정합니다.
REAL_LIMIT_XY = 1.0       # |x|, |y| 최대
REAL_LIMIT_Z = (0.2, 1.0)  # 고도 최소 · 최대
SIM_LIMIT_XY = 3.0
SIM_LIMIT_Z = (0.1, 2.5)
MIN_BATTERY_V = 3.7

SIM = None          # start() 후 True(시뮬레이션) / False(실기체)
_swarm = None


def _ros2(*args):
    try:
        out = subprocess.run(['ros2', *args], capture_output=True, text=True, timeout=20)
        return out.stdout.split()
    except (FileNotFoundError, subprocess.TimeoutExpired):
        return []


def _stop(msg):
    print(f'\n[중단] {msg}\n', flush=True)
    sys.exit(1)


def start(name=None):
    """서버에 연결하고 (swarm, cf, timeHelper) 를 돌려줍니다.

    name: 사용할 드론 이름 (예: 'cf707'). 비우면 YAML의 첫 번째 드론.
    """
    global SIM, _swarm
    print('서버 확인 중...', flush=True)
    if '/crazyflie_server' not in _ros2('node', 'list'):
        _stop('crazyflie_server 가 없습니다.\n'
              '       다른 터미널(터미널 A)에서 먼저  uamsim  또는  uamreal  을 실행해 두세요.')
    SIM = '/clock' in _ros2('topic', 'list')
    if SIM and 'use_sim_time' not in ' '.join(sys.argv):
        sys.argv += ['--ros-args', '-p', 'use_sim_time:=True']

    from crazyflie_py import Crazyswarm
    import rclpy.signals
    swarm = Crazyswarm()
    # Ctrl+C 를 눌러도 ROS 연결을 끊지 않고 KeyboardInterrupt 로만 받음 → 착륙 명령을 보낼 수 있음
    rclpy.signals.uninstall_signal_handlers()
    _swarm = swarm
    th = swarm.timeHelper

    names = list(swarm.allcfs.crazyfliesByName)
    if not names:
        _stop('YAML에 enabled: true 인 드론이 없습니다.')
    if name is None:
        name = names[0]
    elif name not in names:
        _stop(f'{name} 이(가) 없습니다. 현재 드론: {names}')
    cf = swarm.allcfs.crazyfliesByName[name]

    if SIM:
        _sim_position_from_tf(swarm)

    mode = '시뮬레이션' if SIM else '실기체'
    print(f'[{mode}] 연결 완료 · 드론: {", ".join(names)}', flush=True)
    if not SIM:
        _preflight(swarm, th)
    return swarm, cf, th


def _sim_position_from_tf(swarm):
    """시뮬레이터는 /cfXXX/pose 대신 /tf 만 내보내므로, cf.get_position() 이 같은 값을 주도록 연결."""
    from tf2_msgs.msg import TFMessage
    by_name = swarm.allcfs.crazyfliesByName

    def on_tf(msg):
        for t in msg.transforms:
            cf = by_name.get(t.child_frame_id)
            if cf is not None:
                p = t.transform.translation
                cf.position = [p.x, p.y, p.z]

    swarm._uam_tf_sub = swarm.allcfs.create_subscription(TFMessage, '/tf', on_tf, 10)


def _preflight(swarm, th):
    """실기체: 위치(Lighthouse) · 배터리를 확인하고 3초 카운트다운."""
    print('비행 전 점검: 위치 추정기(Kalman) 초기화 → 위치 · 배터리 확인', flush=True)
    for cf in swarm.allcfs.crazyflies:
        try:
            cf.setParam('kalman.resetEstimation', 1)
        except Exception as e:
            print(f'  ! {cf.prefix[1:]}: Kalman 초기화 실패 ({e})', flush=True)
    th.sleep(2.0)                                   # 추정기가 Lighthouse 위치로 수렴할 시간
    t0 = th.time()
    while th.time() - t0 < 5.0:
        if all(cf.pose and cf.status for cf in swarm.allcfs.crazyflies):
            break
        th.sleep(0.1)
    for cf in swarm.allcfs.crazyflies:
        n = cf.prefix[1:]
        if not cf.pose:
            _stop(f'{n}: 위치 데이터(/{n}/pose)가 오지 않습니다. 서버 터미널의 오류를 확인하세요.')
        x, y, z = cf.get_position()
        if not all(math.isfinite(v) for v in (x, y, z)):
            _stop(f'{n}: 위치 값이 이상합니다 (Lighthouse 수신 확인).')
        volt = cf.get_status().get('battery')
        vtxt = f'{volt:.2f} V' if volt else '알 수 없음'
        print(f'  {n}: 위치 ({x:+.2f}, {y:+.2f}, {z:+.2f}) m · 배터리 {vtxt}', flush=True)
        if z > 0.25:
            _stop(f'{n}: 이미 떠 있거나 Lighthouse 좌표가 틀렸습니다 (z={z:.2f} m). 드론을 바닥에 두세요.')
        if max(abs(x), abs(y)) > REAL_LIMIT_XY:
            _stop(f'{n}: 비행 구역(±{REAL_LIMIT_XY} m) 밖에 있습니다. 구역 안에 두세요.')
        if volt and volt < MIN_BATTERY_V:
            _stop(f'{n}: 배터리 부족 ({volt:.2f} V < {MIN_BATTERY_V} V). 충전된 배터리로 바꾸세요.')
    for i in (3, 2, 1):
        print(f'  {i}초 후 이륙합니다 (Ctrl+C 로 취소)', flush=True)
        th.sleep(1.0)


def check_area(points):
    """[(x, y, z), ...] 가 모두 비행 구역 안인지 이륙 전에 검사합니다."""
    lim_xy, (zmin, zmax) = ((SIM_LIMIT_XY, SIM_LIMIT_Z) if SIM
                            else (REAL_LIMIT_XY, REAL_LIMIT_Z))
    for p in points:
        x, y, z = p
        if abs(x) > lim_xy or abs(y) > lim_xy or not zmin <= z <= zmax:
            _stop(f'경로 점 {tuple(p)} 가 비행 구역 밖입니다 '
                  f'(|x|,|y| ≤ {lim_xy} m, {zmin} ≤ z ≤ {zmax} m). 이륙하지 않습니다.')
    print(f'경로 {len(points)}개 점 · 비행 구역 안 ✔', flush=True)


def land_all(swarm=None, height=0.04, duration=3.0):
    """모든 드론 착륙 (스트리밍 명령 cmdPosition 을 쓰던 중이어도 안전)."""
    swarm = swarm or _swarm
    th = swarm.timeHelper
    for cf in swarm.allcfs.crazyflies:
        try:
            cf.notifySetpointsStop()
        except Exception:
            pass
    swarm.allcfs.land(targetHeight=height, duration=duration)
    th.sleep(duration + 1.0)


@contextmanager
def safe_flight(swarm=None):
    """이 블록 안에서 Ctrl+C 나 오류가 나면 모든 드론을 착륙시킵니다."""
    swarm = swarm or _swarm
    try:
        yield
    except KeyboardInterrupt:
        print('\nCtrl+C → 착륙합니다', flush=True)
        land_all(swarm)
        print('착륙 명령 완료 · 프로그램을 끝냅니다.', flush=True)
        sys.exit(130)
    except BaseException:
        print('\n오류 발생 → 착륙합니다', flush=True)
        land_all(swarm)
        raise
