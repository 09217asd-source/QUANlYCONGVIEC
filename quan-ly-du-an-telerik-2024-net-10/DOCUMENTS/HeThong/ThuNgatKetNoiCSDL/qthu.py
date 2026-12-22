import json, urllib.request, socket, time, hashlib, concurrent.futures as cf
from q import ket
import jwt as J
c = ket('DEV').cursor(as_dict=True); U = {}
def id_(u):
    if u not in U: c.execute("SELECT CAST(Id AS VARCHAR(36)) i FROM TAIKHOAN WHERE UserName=%s", (u,)); U[u] = c.fetchone()['i']
    return U[u]
def goi(p, u, duong, d):
    t = time.time()
    try:
        r = urllib.request.urlopen(urllib.request.Request(f'http://127.0.0.1:{p}/api/' + duong, data=json.dumps(d).encode(), headers={'Content-Type': 'application/json', 'Authorization': 'Bearer ' + J.tao(id_(u), u)}), timeout=100).read().decode(); j = json.loads(r)
    except Exception as e: return 'HTTP ' + str(e)[:60], None, round(time.time() - t, 1)
    j = {k.lower(): v for k, v in j.items()}; m = str(j.get('message') or '')
    return ('OK' if j.get('success', j.get('status')) and 'quyền truy cập' not in m else m[:70]), j.get('result', j.get('data')), round(time.time() - t, 1)
def quyen(p, u):
    ok, d, s = goi(p, u, 'taikhoan/get-phan-quyen', {'UserId': id_(u)})
    if not isinstance(d, list): return ok, None, None, s
    d = [{k.lower(): v for k, v in x.items()} for x in d]
    return ok, sum(bool(x.get('isxem')) for x in d if not x['controllername'].startswith('qr:')), sum(x['controllername'].startswith('qr:') for x in d), s
def man(p, u): r = goi(p, u, 'NhanSuDuAn/pvnhom-xem-duan', {}); return r[0], r[2]
def dk(x): s = socket.create_connection(('127.0.0.1', 26890)); s.sendall(x.encode()); n = s.recv(20).decode(); s.close(); return n
NG = ['sontc', 'kimnta', 'hienltt', 'thaoltt88']
for _u in NG: id_(_u)
