import q,sys; k=q.ket(q.DB['dev']);c=k.cursor(); K="'B74C07ED-FBD5-44CD-8FDC-8D6F0186F31A'"; D="'F1ACBC52-1DFB-4F50-9D85-E0D98C168FE9'"
T=[('DUAN_KEHOACH_CHIPHI','Id='+K),('DUAN_KEHOACH_CHIPHI_CHITIET','KeHoachId='+K),('DUAN_KEHOACH_CHIPHI_CONGVIEC','KeHoachId='+K),('DUAN_KEHOACH_TIENDO','KeHoachId='+K)]
if sys.argv[1]=='chup':
    for t,w in T: c.execute(f"IF OBJECT_ID('_thu_khnl_{t}') IS NULL SELECT * INTO _thu_khnl_{t} FROM {t} WHERE {w}")
else:
    c.execute(f"DELETE x FROM DUAN_KEHOACH_CHIPHI_CHITIET x JOIN DUAN_KEHOACH_CHIPHI_LICHSU l ON l.Id=x.KeHoachId WHERE l.DuAnId={D} AND l.LyDoDieuChinh LIKE N'Duyệt bản kế hoạch thực hiện%'")
    c.execute(f"DELETE x FROM DUAN_KEHOACH_TIENDO x JOIN DUAN_KEHOACH_CHIPHI_LICHSU l ON l.Id=x.KeHoachId WHERE l.DuAnId={D} AND l.LyDoDieuChinh LIKE N'Duyệt bản kế hoạch thực hiện%'")
    c.execute(f"DELETE DUAN_KEHOACH_CHIPHI_LICHSU WHERE DuAnId={D} AND LyDoDieuChinh LIKE N'Duyệt bản kế hoạch thực hiện%'"); print('ls',c.rowcount)
    c.execute(f"DELETE DUAN_KEHOACH_CHIPHI_CONGVIEC_LS WHERE KeHoachId={K} AND NgaySua>='20261216'"); print('cvls',c.rowcount)
    c.execute(f"DELETE KT_DINHKEM WHERE RefType='KHNLT'"); print('tep',c.rowcount)
    c.execute("DELETE DUAN_THONGBAO_NHACVIEC WHERE NguoiTao='he-thong:nhacbs-khnl'"); print('chuong',c.rowcount)
    for t,w in T:
        c.execute(f"DELETE {t} WHERE {w}"); c.execute(f"INSERT {t} SELECT * FROM _thu_khnl_{t}"); print(t,c.rowcount); c.execute(f"DROP TABLE _thu_khnl_{t}")
k.commit()
