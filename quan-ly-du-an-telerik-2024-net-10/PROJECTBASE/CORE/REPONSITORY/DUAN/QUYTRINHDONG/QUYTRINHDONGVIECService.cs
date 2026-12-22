using AutoDependencyRegistration.Attributes;
using ENTITIES.DBContent;
using Microsoft.EntityFrameworkCore;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.DUAN.QUYTRINHDONG;

namespace REPONSITORY.DUAN.QUYTRINHDONG;

public interface IQUYTRINHDONGVIECService
{
    BaseResponse<object> ChiTiet(string user, bool admin, Guid id);
    BaseResponse<object> GetList(string user, bool admin);
    BaseResponse<object> DuKien(string user, Guid duAnId, Guid? loaiCongViecId, Guid? nguoiThucHienId);
    BaseResponse<object> XuLy(string user, bool admin, PostQuyTrinhDongViecRequest r);
}

[RegisterClassAsTransient]
public class QUYTRINHDONGVIECService(QUANLYDUAN_2024Context db) : IQUYTRINHDONGVIECService
{
    public sealed class DongViec
    {
        public Guid Id { get; set; }
        public string? TenCongViec { get; set; }
        public string? Ma { get; set; }
        public int PhienBan { get; set; }
        public int Luot { get; set; }
        public int Cap { get; set; }
        public int Revision { get; set; }
        public string? TrangThai { get; set; }
        public string? NguoiNhan { get; set; }
        public string? LichSu { get; set; }
        public string? ThaoTac { get; set; }
    }

    public BaseResponse<object> DuKien(string user, Guid duAnId, Guid? loaiCongViecId, Guid? nguoiThucHienId)
    {
        if (loaiCongViecId == Guid.Empty) loaiCongViecId=null;
        var text = db.Database.SqlQuery<string>($"""
            SELECT TOP(1) CASE
             WHEN p.LoaiCongViecId IS NOT NULL AND (l.Id IS NULL OR l.n>1) THEN N'Cần chọn loại công việc để xác định tuyến.'
             WHEN p.Khoa=1 THEN N'Đã khóa nhận việc mới trong phạm vi này.'
             ELSE CONCAT(p.Ma,N' · V',p.PhienBan,N' · ',IIF(p.TuChot=1,N'Tự chốt khi đủ quyền',
               CONCAT((SELECT COUNT(*) FROM OPENJSON(p.CapJson)),N' cấp duyệt'))) END AS [Value]
            FROM dbo.QTD_PhienBan p
            JOIN dbo.QTD_PhamViDuAn d ON d.DuAnId=p.DuAnId AND d.DonViId=p.DonViId
            JOIN dbo.TAIKHOAN a ON a.UserName={user} AND a.DonViId=p.DonViId AND a.IsActived=1 AND a.IsDeleted=0
            OUTER APPLY (SELECT TOP(1) t.LoaiCongViecId,COUNT(*) OVER() n FROM dbo.TAIKHOAN_LOAICONGVIEC t
                JOIN dbo.TAIKHOAN n ON n.Id=t.TaiKhoanId AND n.DonViId=p.DonViId WHERE t.TaiKhoanId={nguoiThucHienId}) m
            CROSS APPLY (SELECT COALESCE({loaiCongViecId},m.LoaiCongViecId) Id,IIF({loaiCongViecId} IS NULL,m.n,1) n) l
            WHERE p.DuAnId={duAnId} AND p.TrangThai='DUYET' AND p.HieuLuc<=SYSDATETIME()
             AND (p.LoaiCongViecId IS NULL OR p.LoaiCongViecId=l.Id OR l.Id IS NULL OR l.n>1)
            ORDER BY p.HieuLuc DESC
            """).AsEnumerable().FirstOrDefault();
        return new() { Data = text ?? "Chưa có tuyến động áp dụng." };
    }

    public BaseResponse<object> GetList(string user, bool admin) => DocViec(user, admin, null);

    public BaseResponse<object> ChiTiet(string user, bool admin, Guid id)
    {
        if (id == Guid.Empty) return new() { Error=true, Message="Thiếu mã công việc." };
        return DocViec(user, admin, id);
    }

    private BaseResponse<object> DocViec(string user, bool admin, Guid? id)
    {
        var quyen = db.Database.SqlQuery<int>($"SELECT dbo.fn_QTD_Quyen({user}) [Value]").Single();
        if (!admin && (quyen & 1)==0) return new() { Error=true, Message="Không có quyền xem việc." };
        var rows = db.Database.SqlQuery<DongViec>($"""
            SELECT c.Id,c.TenCongViec,p.Ma,p.PhienBan,v.Luot,v.Cap,v.Revision,
             CASE v.TrangThai WHEN 'LAM' THEN IIF(c.IsXacNhan=1,N'Đang làm',N'Chờ xác nhận tại Công việc')
             WHEN 'CHO' THEN N'Chờ duyệt' WHEN 'THIEU' THEN N'Chờ phân công'
             WHEN 'GIO' THEN N'Hoàn thành · Chờ đối soát giờ' ELSE N'Đã hoàn thành' END TrangThai,
             b.UserName NguoiNhan,CONCAT(h.LichSu,g.ChiTiet) LichSu,
             CONCAT_WS(',',CASE
              WHEN v.TrangThai='GIO' AND {admin}=1 THEN 'DOISOAT'
              WHEN v.NguoiNhan=a.Id AND c.AssignTo=a.Id AND c.IsXacNhan=1 THEN
                CASE WHEN v.TrangThai='LAM' AND p.TuChot=1 AND {quyen} & 20=20 AND NOT EXISTS(SELECT 1 FROM OPENJSON(p.CapJson)) THEN 'TUCHOT'
                WHEN v.TrangThai='LAM' AND p.TuChot=0 AND {quyen} & 4=4 THEN 'GUI'
                WHEN v.TrangThai='CHO' AND {quyen} & 16=16 THEN 'DUYET,TRA' END END,
              CASE WHEN v.TrangThai IN('THIEU','CHO') AND {admin}=1 THEN 'PHANCONG' END) ThaoTac
            FROM dbo.QTD_Viec v JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id=v.CongViecId
            JOIN dbo.QTD_PhienBan p ON p.Id=v.PhienBanId AND p.DuAnId=c.DuAnId
            JOIN dbo.TAIKHOAN a ON a.UserName={user} AND a.IsActived=1 AND a.IsDeleted=0 AND a.DonViId=p.DonViId
            LEFT JOIN dbo.TAIKHOAN b ON b.Id=v.NguoiNhan
            OUTER APPLY (SELECT STRING_AGG(CONVERT(nvarchar(max),CONCAT(CONVERT(varchar(19),l.Ngay,120),
                N' · Lượt ',l.Luot,N' · Cấp ',l.Cap,N' · ',u.UserName,N' · ',l.Lenh,N' · ',l.KetQua,
                IIF(l.SoGio>0,CONCAT(N' · ',l.SoGio,N' giờ'),N''),N' ',l.NoiDung)),NCHAR(10))
                WITHIN GROUP(ORDER BY l.Revision) LichSu
                FROM dbo.QTD_LichSu l LEFT JOIN dbo.TAIKHOAN u ON u.Id=l.NguoiId WHERE l.CongViecId=c.Id) h
            OUTER APPLY (SELECT STRING_AGG(CONVERT(nvarchar(max),CONCAT(NCHAR(10),N'Cấp ',s.Cap,N' · ',t.UserName,
                N' · ',s.SoGio,N' giờ · ',IIF(s.NgayGhi IS NULL,N'Chờ đối soát',N'Đã ghi'),
                N' · Tổng giờ duyệt dự án trong ngày ',ISNULL(tg.SoGio,0))),N'') WITHIN GROUP(ORDER BY s.Cap) ChiTiet
                FROM dbo.QTD_GioDuyet s JOIN dbo.TAIKHOAN t ON t.Id=s.NguoiId
                LEFT JOIN dbo.QTD_TongGioDuyet tg ON tg.NguoiId=s.NguoiId AND tg.Ngay=CONVERT(date,s.NgayDuyet) AND tg.DuAnId=c.DuAnId
                WHERE s.CongViecId=c.Id AND s.Luot=v.Luot) g
            WHERE ({id} IS NULL OR c.Id={id}) AND c.IsDeleted=0 AND ({admin}=1 OR a.Id IN (v.NguoiNhan,c.NguoiThucHienId) OR
                EXISTS(SELECT 1 FROM dbo.QTD_LichSu l WHERE l.CongViecId=c.Id AND l.NguoiId=a.Id))
            ORDER BY v.NgayGan DESC,c.Id
            """).ToList();
        if (id.HasValue && rows.Count == 0 && db.Database.SqlQuery<int>($"""
            SELECT COUNT(*) AS [Value] FROM dbo.QTD_Viec v
            JOIN dbo.QTD_PhienBan p ON p.Id=v.PhienBanId
            JOIN dbo.TAIKHOAN a ON a.DonViId=p.DonViId AND a.UserName={user} AND a.IsActived=1 AND a.IsDeleted=0
            WHERE v.CongViecId={id}
            """).Single() > 0)
            return new() { Error=true, Message="Việc theo quy trình. Bạn không có quyền xem chi tiết phê duyệt." };
        return new() { Data = rows };
    }

    public BaseResponse<object> XuLy(string user, bool admin, PostQuyTrinhDongViecRequest r)
    {
        var noiDung = r.NoiDung?.Trim() ?? "";
        if (r.YeuCauId == Guid.Empty || r.Id == Guid.Empty || r.Revision < 0 || noiDung.Length > 2000
            || r.Lenh is not ("GUI" or "TUCHOT" or "DUYET" or "TRA" or "DOISOAT" or "PHANCONG")
            || (r.Lenh is "GUI" or "TUCHOT" or "TRA" or "PHANCONG" && noiDung.Length == 0)
            || r.SoGio < 0 || r.SoGio > 24 || Math.Round(r.SoGio,2) != r.SoGio)
            return new() { Error=true, Message="Kiểm tra lệnh, kết quả, lý do và số giờ (tối đa hai chữ số thập phân)." };
        try
        {
            var result = db.Database.SqlQuery<string>($"""
                EXEC dbo.sp_QTD_XuLy {r.Id},{r.Revision},{r.Lenh},{r.YeuCauId},{noiDung},{r.NguoiId},{r.SoGio},{user},{admin}
                """).AsEnumerable().Single();
            return new() { Data=result };
        }
        catch (SqlException e) when (e.Number is >= 51100 and <= 51114)
        {
            return new() { Error=true, Message=e.Message };
        }
    }
}
