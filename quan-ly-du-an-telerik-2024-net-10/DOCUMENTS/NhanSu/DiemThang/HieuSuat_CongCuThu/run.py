import sys,re
from q import con
k=con({'D':'QUANLYDUAN_2024_DEV'}[sys.argv[1]]);c=k.cursor()
for lo in re.split(r'^\s*GO\s*$',open(sys.argv[2],encoding='utf-8-sig').read(),flags=re.M|re.I):
    if lo.strip(): c.execute(lo)
k.commit();print('ok')
