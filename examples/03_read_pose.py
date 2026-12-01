#!/usr/bin/env python3
"""03 · 호버링하면서 위치 · 배터리 읽기

cf.get_position()        → [x, y, z]   (/cfXXX/pose 토픽, 10 Hz)
cf.get_status()['battery'] → 배터리 전압 V (실기체만)
"""
from uam import start, safe_flight, check_area

H = 0.5

swarm, cf, th = start()
check_area([(0.0, 0.0, H)])

with safe_flight(swarm):
    cf.takeoff(targetHeight=H, duration=3.0)
    th.sleep(4.0)

    print('  시간    x       y       z      배터리')
    t0 = th.time()
    while th.time() - t0 < 6.0:
        x, y, z = cf.get_position()
        volt = cf.get_status().get('battery')
        vtxt = f'{volt:.2f} V' if volt else '-'
        print(f'  {th.time() - t0:4.1f}s {x:+.3f}  {y:+.3f}  {z:+.3f}   {vtxt}')
        th.sleep(0.5)

    cf.land(targetHeight=0.04, duration=3.0)
    th.sleep(4.0)

print('완료!')
