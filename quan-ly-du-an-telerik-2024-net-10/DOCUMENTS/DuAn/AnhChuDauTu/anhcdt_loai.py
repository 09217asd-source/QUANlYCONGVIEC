import re, unicodedata
D='/private/tmp/claude-501/s/510928332821/scratchpad/cdtimg/'
def bd(s): return ''.join(c for c in unicodedata.normalize('NFD',s.lower()) if unicodedata.category(c)!='Mn').replace('đ','d')
def loai(t):
    b=bd(t)
    if 'hinova' in b: return 'hinova'
    if b.startswith('evn'): return 'evn'
    if 'phat thanh va truyen hinh' in b and 'vung tau' in b: return 'brt'
    if b.startswith('thanh tra') or 'tong thanh tra' in b: return 'thanhtra'
    if 'mat tran to quoc' in b: return 'mttq'
    if 'chu thap do' in b: return 'chuthapdo'
    if re.search(r'dang uy|dang\b|tinh uy|thanh uy|huyen uy|truong chinh tri', b): return 'danghuy'
    if re.search(r'^(so |stttt|stp |skhcn|sct |ubnd|uy ban nhan dan|hdnd|ban ql|ban quan ly du an|van phong hdnd|van phong hoi dong nhan dan|phong |trung tam (luu tru|phuc vu|dich vu cong|chuyen doi so)|thanh pho phu my|ngan hang nha nuoc|bao tang|xa hoi xa)', b): return 'quochuy'
    return None
