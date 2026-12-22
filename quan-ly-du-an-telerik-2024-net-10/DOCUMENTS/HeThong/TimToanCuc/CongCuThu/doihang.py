import json
from do import kn
from jwtx import jwt
from hd4 import hoi
def tt(v):
    k=kn('QUANLYDUAN_2024_DEV');c=k.cursor();c.execute("UPDATE HT_CAUHINH_CHUNG SET GiaTri=JSON_MODIFY(GiaTri,'$.ThuTu',%s) WHERE Khoa='AI_CONGVIEC'",(v,));k.commit();k.close()
T={u:jwt(u)[0] for u in('nhidh','vietlq','ceo')}
def thu(ten,u,cau,phien='d4'):
    open('yeucau.jsonl','w').close()
    o,ch,m=hoi(T[u],cau,phien)
    goi=[json.loads(l).get('hang','CL') for l in open('yeucau.jsonl')]
    sk=[e for e,_ in o];print(f"[{ten}] goi={goi} sk={sk} {m[-1]:.1f}s\n    {ch[:150]!r}",[d for e,d in o if e=='loi'])
if __name__=='__main__':
    try:
        tt('openai,claude')
        thu('A openai','vietlq','Điểm KPI và công ngày của tôi')
        thu('A2 nho phien','vietlq','Cảm ơn nhé')
        thu('C loi luot1','vietlq','HỎNGOA1 Điểm KPI')
        thu('D loi luot2 → claude nhan tiep','vietlq','HỎNGOA2 tải việc nhóm')
        thu('E cat giua chung','vietlq','CẮTOA xin chào')
        thu('F chan','vietlq','CHẶNOA xin chào')
        tt('google,openai,claude')
        thu('B google 2 cong cu','vietlq','Điểm KPI và công ngày của tôi')
        thu('B2 google che ten','vietlq','Việc của Đào Hoàng Nhi')
        thu('B3 google→openai luot2','vietlq','HỎNGGG2 tải việc nhóm')
        thu('B4 chuoi 3 hang','vietlq','HỎNGGG2 HỎNGOA2 tải việc nhóm')
        thu('B5 chan','vietlq','CHẶNGG xin chào')
        thu('Q nhan vien hoi nguoi khac','nhidh','Việc của Lương Quốc Việt')
        thu('Q nhan vien tai nhom','nhidh','Tải việc nhóm')
        thu('Q ceo du an','ceo','Dự án BRVT 12')
        tt('claude,google')
        thu('G claude→google','vietlq','LỖI Điểm KPI')
        thu('G2 claude tam ngung, di thang google','vietlq','Điểm KPI')
        tt('openai')
        thu('H 429 het hang','vietlq','HẾTOA Điểm KPI')
        thu('H2 dang tam ngung','vietlq','Điểm KPI')
    finally: tt(None)
