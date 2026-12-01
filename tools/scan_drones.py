#!/usr/bin/env python3
"""uamscan · Crazyradio로 드론 찾기 + 내 드론 상태(배터리 · Lighthouse 위치) 확인

  uamscan            기본 주소 드론 + my_drone.yaml 의 내 드론을 찾고 상태 출력
  uamscan 707        cf707 (주소 E7E7E7E707) 을 모든 채널에서 찾기
"""
import os
import sys
import time

try:
    import yaml
    import cflib.crtp
    from cflib.crazyflie import Crazyflie
    from cflib.crazyflie.log import LogConfig
    from cflib.crazyflie.syncCrazyflie import SyncCrazyflie
    from cflib.crazyflie.syncLogger import SyncLogger
except ImportError as e:
    sys.exit(f'라이브러리 없음: {e}  →  uamcheck 로 설치 상태를 확인하세요.')

MY = os.path.expanduser('~/UAM_CPT/config/my_drone.yaml')


def my_uri():
    if not os.path.exists(MY):
        return None
    with open(MY) as f:
        robots = yaml.safe_load(f)['robots']
    return next(iter(robots.values()))['uri']


def status(uri):
    print(f'\n{uri} 에 연결해 상태를 읽습니다...')
    lg = LogConfig(name='chk', period_in_ms=100)
    for v in ('pm.vbat', 'stateEstimate.x', 'stateEstimate.y', 'stateEstimate.z'):
        lg.add_variable(v, 'float')
    try:
        with SyncCrazyflie(uri, cf=Crazyflie(rw_cache=os.path.expanduser('~/.cache/uam_cf'))) as scf:
            with SyncLogger(scf, lg) as logger:
                t0 = time.time()
                for _, data, _ in logger:
                    if time.time() - t0 > 2.0:
                        break
            v = data['pm.vbat']
            x, y, z = (data[f'stateEstimate.{k}'] for k in 'xyz')
            print(f'  배터리 : {v:.2f} V  ' + ('✔' if v >= 3.8 else '✘ 충전 필요 (3.8 V 이상 권장)'))
            print(f'  위치   : ({x:+.2f}, {y:+.2f}, {z:+.2f}) m  '
                  + ('✔ Lighthouse 좌표 정상' if abs(z) < 0.15 and abs(x) < 3 and abs(y) < 3
                     else '✘ 바닥에 두었는데도 이상하면 Lighthouse 기지국 · 설정 확인'))
    except Exception as e:
        print(f'  ✘ 연결 실패: {e}')
        print('    cfclient 나 uamreal 이 이 드론에 연결 중이면 먼저 끄세요.')


def main():
    cflib.crtp.init_drivers()
    targets = []
    if len(sys.argv) > 1:
        num = sys.argv[1].lower().removeprefix('cf')
        if not num.isdigit():
            sys.exit('사용법: uamscan [드론번호]   예) uamscan 707')
        addr = int('E7E7E7E7' + num[-2:].zfill(2), 16)
        targets = [addr]
    else:
        targets = [0xE7E7E7E7E7]
        u = my_uri()
        if u:
            targets.append(int(u.rsplit('/', 1)[1], 16))

    print('Crazyradio 로 검색 중... (드론 전원을 켜 두세요)')
    found = []
    for addr in dict.fromkeys(targets):
        for uri, _ in cflib.crtp.scan_interfaces(addr):
            if uri.startswith('radio') and uri not in found:
                found.append(uri)
    if not found:
        print('드론을 찾지 못했습니다.')
        print('  · 드론 전원 / 배터리   · Crazyradio 꽂힘 (lsusb)   · cfclient · uamreal 종료')
        print('  · 권한: 설치 후 로그아웃/로그인 했는지 (groups 에 plugdev)')
        sys.exit(1)
    for uri in found:
        print('찾음:', uri)

    mine = my_uri()
    if mine and mine in found:
        status(mine)
    elif mine:
        print(f'\n! my_drone.yaml 의 주소({mine})는 검색되지 않았습니다. 번호 · 채널을 확인하세요.')
    elif len(found) == 1:
        status(found[0])
        print('\n다음: 이 드론 번호로  uamdrone <번호>  를 실행해 내 드론을 등록하세요.')


if __name__ == '__main__':
    main()
