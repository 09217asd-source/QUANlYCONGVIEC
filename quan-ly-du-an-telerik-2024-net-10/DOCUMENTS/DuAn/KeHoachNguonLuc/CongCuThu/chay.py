import sys,re
sys.path.insert(0,'/private/tmp/claude-501/s/974738206220/scratchpad/kh')
import q
assert sys.argv[1]=='dev','PROD phai duoc duyet'
k=q.ket(q.DB['dev']);c=k.cursor()
for lo in re.split(r'^\s*GO\s*$',open(sys.argv[2],encoding='utf-8-sig').read(),flags=re.M|re.I):
    if lo.strip(): c.execute(lo)
k.commit();print('ok')
