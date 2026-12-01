#!/usr/bin/env python3
"""10 · 나만의 미션 (과제 템플릿)

1) 아래 waypoints 를 바꿔 원하는 경로를 만드세요.
2) 시뮬레이션(uamsim)에서 먼저 확인한 뒤 실기체(uamreal)로 비행합니다.
   실기체 비행 구역: |x|,|y| ≤ 1.0 m, 0.2 ≤ z ≤ 1.0 m
"""
from uam import start, safe_flight, check_area

H = 0.5
MOVE = 2.5

# (x, y, z) [m] — 이륙 지점 기준이 아니라 '세계 좌표'입니다.
waypoints = [
    (0.0, 0.0, H),
    (0.4, 0.0, H),
    (0.4, 0.4, 0.7),
    (0.0, 0.0, H),
]

swarm, cf, th = start()
check_area(waypoints)

with safe_flight(swarm):
    cf.takeoff(targetHeight=H, duration=3.0)
    th.sleep(4.0)

    for p in waypoints:
        print('→', p)
        cf.goTo(list(p), yaw=0.0, duration=MOVE)
        th.sleep(MOVE + 0.5)

    # TODO: 여기에 원하는 동작을 추가해 보세요 (예: 제자리 회전 yaw, 원 비행 ...)

    cf.land(targetHeight=0.04, duration=3.0)
    th.sleep(4.0)

print('완료!')
