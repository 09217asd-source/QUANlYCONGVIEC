exec(open('k3.py').read().split("for t in (")[0])
DA='F1ACBC52-1DFB-4F50-9D85-E0D98C168FE9'
print(hoi("SELECT PhienBan,TrangThai,LyDo,NguoiTrinh,NguoiDuyet,KeHoachId IS_ FROM DUAN_KHNL_BAN WHERE DuAnId='"+DA+"'"))
for r in hoi("SELECT d.Tab,d.NoiDung,d.KhoiLuong,d.ThanhTien,d.NhomNS,d.NhanSuId,d.ChucVuId,d.TaiSanDs,d.Thue FROM DUAN_KHNL_DONG d JOIN DUAN_KHNL_BAN b ON b.Id=d.BanId WHERE b.DuAnId='"+DA+"' ORDER BY Tab,ThuTu"): print(list(r.values()))
print(hoi("SELECT CAST(Id AS VARCHAR(36)) Id,TrangThai,PhienBan,TongChiPhiKeHoach,ChiPhiTrienKhai,ChiPhiThuong,NguoiDuyet,(SELECT SUM(ThanhTien) FROM DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.KeHoachId=h.Id AND c.IsDeleted=0) ct FROM DUAN_KEHOACH_CHIPHI h WHERE DuAnId='"+DA+"' AND IsDeleted=0"))
print(hoi("SELECT COUNT(*) n FROM DUAN_KEHOACH_CHIPHI_LICHSU WHERE DuAnId='"+DA+"'"),hoi("SELECT TOP 6 LoaiNhac,CAST(NoiDung AS NVARCHAR(200)) nd FROM DUAN_THONGBAO_NHACVIEC WHERE NguoiTao='he-thong:nhacbs-khnl'") if 1 else '')
