#!/usr/bin/env python3
"""02 · goTo 로 정사각형 비행 (한 변 0.6 m)

goTo(목표[x, y, z], yaw, 시간) : 지정한 시간 동안 부드럽게 목표점으로 이동
relative=True 를 주면 '현재 위치 기준'으로 이동합니다.
"""
from uam import start, safe_flight, check_area

H = 0.5     # 고도 [m]
S = 0.3     # 중심에서 꼭짓점까지 [m] → 한 변 0.6 m
MOVE = 2.5  # 한 변 이동 시간 [s]

swarm, cf, th = start()
x0, y0, _ = cf.initialPosition          # 이륙 지점 (YAML의 initial_position)

waypoints = [
    (x0 + S, y0 + S, H),
    (x0 - S, y0 + S, H),
    (x0 - S, y0 - S, H),
    (x0 + S, y0 - S, H),
    (x0 + S, y0 + S, H),
    (x0, y0, H),
]
check_area(waypoints)

with safe_flight(swarm):
    print('이륙')
    cf.takeoff(targetHeight=H, duration=3.0)
    th.sleep(4.0)

    for i, p in enumerate(waypoints, start=1):
        print(f'  {i}/{len(waypoints)} → ({p[0]:+.2f}, {p[1]:+.2f}, {p[2]:.2f})')
        cf.goTo(list(p), yaw=0.0, duration=MOVE)
        th.sleep(MOVE + 0.5)

    print('착륙')
    cf.land(targetHeight=0.04, duration=3.0)
    th.sleep(4.0)

print('완료!')
