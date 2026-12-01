#!/usr/bin/env python3
"""04 · cmdFullState 로 원 비행 (반지름 0.3 m)

cmdFullState(위치, 속도, 가속도, yaw, 각속도) 는 '스트리밍' 명령입니다.
짧은 간격(여기서는 20 Hz)으로 계속 보내야 하고, 끝나면 notifySetpointsStop() 으로
고수준 명령(goTo · land) 모드로 돌아가야 합니다.

원 운동:  위치 p = c + R(cos θ, sin θ),  속도 v = Rω(-sin θ, cos θ),  가속도 a = -Rω²(cos θ, sin θ)
"""
import math

from uam import start, safe_flight, check_area

H = 0.5          # 고도 [m]
R = 0.3          # 반지름 [m]
PERIOD = 8.0     # 한 바퀴 시간 [s]
LAPS = 2         # 바퀴 수
RATE = 20.0      # 명령 주기 [Hz]

swarm, cf, th = start()
cx, cy, _ = cf.initialPosition
check_area([(cx + R * math.cos(a / 10), cy + R * math.sin(a / 10), H) for a in range(63)])

with safe_flight(swarm):
    cf.takeoff(targetHeight=H, duration=3.0)
    th.sleep(4.0)

    print('원의 시작점으로 이동')
    cf.goTo([cx + R, cy, H], yaw=0.0, duration=2.0)
    th.sleep(2.5)

    print(f'원 비행 {LAPS}바퀴')
    t0 = th.time()
    while True:
        t = th.time() - t0
        if t > PERIOD * LAPS:
            break
        w = 2 * math.pi / PERIOD          # 각속도 ω [rad/s]
        a = w * t                          # 현재 각도 θ
        pos = [cx + R * math.cos(a), cy + R * math.sin(a), H]
        vel = [-R * w * math.sin(a), R * w * math.cos(a), 0.0]
        acc = [-R * w * w * math.cos(a), -R * w * w * math.sin(a), 0.0]
        cf.cmdFullState(pos, vel, acc, 0.0, [0.0, 0.0, 0.0])
        th.sleepForRate(RATE)

    # 정확히 시작점(θ = 0)에서 끝나도록 마지막 점을 잠시 유지
    for _ in range(int(RATE)):
        cf.cmdFullState([cx + R, cy, H], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0], 0.0, [0.0, 0.0, 0.0])
        th.sleepForRate(RATE)
    cf.notifySetpointsStop()             # 스트리밍 종료 → land 사용 가능
    # 주의: 시뮬레이터는 스트리밍 직후 goTo 를 지원하지 않습니다 (서버가 꺼짐). land 는 가능합니다.

    print('착륙')
    cf.land(targetHeight=0.04, duration=3.0)
    th.sleep(4.0)

print('완료!')
