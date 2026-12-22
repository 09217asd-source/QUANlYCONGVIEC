import subprocess,json,urllib.request
from kp import *
J='/private/tmp/claude-501/s/574303446119/scratchpad/kt2/jwt.py'
def tok(u):
    i=q(D,"SELECT CAST(Id AS VARCHAR(36)) FROM TAIKHOAN WHERE UserName=%s",u)[0][0]
    return subprocess.check_output(['python3',J,i+':'+u]).decode().split()[1]
def g(t,p,b):
    r=urllib.request.Request('http://127.0.0.1:17497/api/'+p,data=json.dumps(b).encode(),headers={'Authorization':'Bearer '+t,'Content-Type':'application/json'})
    try: return urllib.request.urlopen(r,timeout=60).read().decode()
    except Exception as e: return repr(e)+str(getattr(e,'read',lambda:b'')()[:200])
