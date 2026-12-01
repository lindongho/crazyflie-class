#!/usr/bin/env python3
"""05 · 드론 3대 편대 비행 (시뮬레이션: uamsim 3)

allcfs.takeoff / allcfs.land : 모든 드론에 한 번에 명령 (브로드캐스트)
cf.goTo                      : 드론마다 따로 명령
"""
from uam import start, safe_flight, check_area

H = 0.5
GAP = 0.5        # 이웃 드론 간격 [m]
MOVE = 3.0

swarm, _, th = start()
allcfs = swarm.allcfs
cfs = allcfs.crazyflies
if len(cfs) < 3:
    raise SystemExit(f'드론 3대가 필요합니다 (현재 {len(cfs)}대). 터미널 A에서  uamsim 3  으로 실행하세요.')
cfs = cfs[:3]

# 편대 중심이 지나갈 점들 (x, y, z)
path = [(0.0, 0.0, H), (0.0, 0.6, H), (0.0, 0.6, 0.8), (0.0, 0.0, 0.8), (0.0, 0.0, H)]
offsets = [-GAP, 0.0, GAP]     # 편대 중심에서 각 드론의 x 거리 (일렬)

check_area([(c[0] + dx, c[1], c[2]) for c in path for dx in offsets])

with safe_flight(swarm):
    print('함께 이륙')
    allcfs.takeoff(targetHeight=H, duration=3.0)
    th.sleep(4.0)

    for i, (x, y, z) in enumerate(path, start=1):
        print(f'  편대 이동 {i}/{len(path)}: 중심 ({x:+.1f}, {y:+.1f}), 고도 {z} m')
        for cf, dx in zip(cfs, offsets):
            cf.goTo([x + dx, y, z], yaw=0.0, duration=MOVE)
        th.sleep(MOVE + 0.5)

    print('V자 편대로 변경')
    for cf, (dx, dy) in zip(cfs, [(-GAP, -GAP), (0.0, 0.0), (GAP, -GAP)]):
        cf.goTo([dx, dy, H], yaw=0.0, duration=MOVE)
    th.sleep(MOVE + 2.0)

    print('함께 착륙')
    allcfs.land(targetHeight=0.04, duration=3.0)
    th.sleep(4.0)

print('완료!')
