#!/usr/bin/env python3
"""01 · 이륙 → 호버링 → 착륙

터미널 A:  uamsim        (시뮬레이션)   또는   uamreal   (실기체)
터미널 B:  uam && python3 01_hover.py
"""
from uam import start, safe_flight, check_area

HEIGHT = 0.5        # 목표 고도 [m]
TAKEOFF_TIME = 3.0  # 이륙에 걸리는 시간 [s]
HOVER_TIME = 5.0    # 호버링 시간 [s]

swarm, cf, th = start()
check_area([(0.0, 0.0, HEIGHT)])

with safe_flight(swarm):
    print(f'[1/3] 이륙: {HEIGHT} m')
    cf.takeoff(targetHeight=HEIGHT, duration=TAKEOFF_TIME)
    th.sleep(TAKEOFF_TIME + 1.0)

    print(f'[2/3] 호버링: {HOVER_TIME} 초')
    th.sleep(HOVER_TIME)

    print('[3/3] 착륙')
    cf.land(targetHeight=0.04, duration=3.0)
    th.sleep(4.0)

print('완료!')
