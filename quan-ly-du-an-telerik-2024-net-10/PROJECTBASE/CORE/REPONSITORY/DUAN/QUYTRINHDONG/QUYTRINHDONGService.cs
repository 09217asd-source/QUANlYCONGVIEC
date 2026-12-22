using AutoDependencyRegistration.Attributes;
using ENTITIES.DBContent;
using Microsoft.EntityFrameworkCore;
using MODELS;
using MODELS.DUAN.QUYTRINHDONG.Dtos;
using MODELS.DUAN.QUYTRINHDONG.Requests;
using System.Data;
using System.Text.Json;

namespace REPONSITORY.DUAN.QUYTRINHDONG;

[RegisterClassAsTransient]
public class QUYTRINHDONGService : IQUYTRINHDONGService
{
    private readonly QUANLYDUAN_2024Context _db;
    public QUYTRINHDONGService(QUANLYDUAN_2024Context db) => _db = db;

    private class LoiQuyTrinh(string message) : Exception(message) { }

    private static void KiemTra(bool dung, string loi)
    {
        if (!dung) throw new LoiQuyTrinh(loi);
    }

    private static BaseResponse<object> TraVe(Func<object> thaoTac)
    {
        try { return new() { Error = false, Data = thaoTac() }; }
        catch (LoiQuyTrinh ex) { return new() { Error = true, Message = ex.Message }; }
    }

    private (Guid Id,Guid DonViId) TaiKhoan(string ten)
    {
        var tk = _db.TAIKHOANs.AsNoTracking().Where(x => x.UserName == ten && x.IsActived && !x.IsDeleted)
            .Select(x => new { x.Id,x.DonViId }).Take(2).ToList();
        KiemTra(tk.Count == 1 && tk[0].DonViId.GetValueOrDefault() != Guid.Empty,
            "Không xác định được đơn vị của tài khoản đang hoạt động.");
        return (tk[0].Id,tk[0].DonViId!.Value);
    }

    private List<MODELQuyTrinhDongLuaChon> Nguoi(Guid dv, bool chiNguoiDuyet = true) =>
        _db.Database.SqlQuery<MODELQuyTrinhDongLuaChon>($"""
            SELECT Id, CONCAT(Ten,' (',UserName,')') Ten FROM dbo.TAIKHOAN
            WHERE DonViId={dv} AND IsActived=1 AND IsDeleted=0
              AND ({chiNguoiDuyet}=0 OR (dbo.fn_QTD_Quyen(UserName) & 16)=16)
            ORDER BY Ten
            """).ToList();

    public BaseResponse<object> GetNguoi(string ten) => TraVe(() => Nguoi(TaiKhoan(ten).DonViId));

    public BaseResponse<object> GetList(string ten, bool lapBan = false) => TraVe(() =>
    {
        var (id,dv) = TaiKhoan(ten);
        var duAn = _db.Database.SqlQuery<MODELQuyTrinhDongLuaChon>($"""
            SELECT d.Id, d.TenDuAn Ten FROM dbo.QTD_PhamViDuAn p
            JOIN dbo.DUAN_QUANLYDUAN d ON d.Id=p.DuAnId WHERE p.DonViId={dv} ORDER BY d.TenDuAn
            """).ToList();
        var loai = _db.DM_LOAICONGVIECs.AsNoTracking().Where(x => x.IsActived && !x.IsDeleted)
            .OrderBy(x => x.TenGoi).Select(x => new { x.Id,Ten=x.TenGoi }).ToList();
        var ds = _db.Database.SqlQuery<MODELQuyTrinhDong>($"""
            SELECT p.Id,p.Ma,p.Ten,p.DuAnId,p.LoaiCongViecId,p.PhienBan,p.TrangThai,p.HieuLuc,p.Khoa,p.TuChot,p.CapJson,
                p.GocId,p.NguoiTao,p.NgayTao,p.NguoiDuyet,p.NgayDuyet,p.LyDo,
                (SELECT COUNT(*) FROM dbo.QTD_Viec v WHERE v.PhienBanId=p.Id AND v.TrangThai NOT IN ('XONG','GIO')) DangXuLy,
                (SELECT COUNT(*) FROM dbo.QTD_Viec v WHERE v.PhienBanId=p.Id AND v.TrangThai IN ('XONG','GIO')) DaDong
            FROM dbo.QTD_PhienBan p WHERE p.DonViId={dv} ORDER BY p.NgayTao DESC
            """).ToList();
        var nk = _db.Database.SqlQuery<MODELQuyTrinhDongNhatKy>($"""
            SELECT n.PhienBanId,n.NguoiId,n.Lenh,n.ThoiDiem,n.ChiTiet
            FROM dbo.QTD_NhatKyPhienBan n JOIN dbo.QTD_PhienBan p ON p.Id=n.PhienBanId
            WHERE p.DonViId={dv} ORDER BY n.Id DESC
            """).ToList();
        var nguoi = Nguoi(dv,false);
        {
            var lienQuan = nk.Select(n=>n.NguoiId).ToHashSet();
            foreach (var p in ds)
            {
                lienQuan.Add(p.NguoiTao);
                if (p.NguoiDuyet.HasValue) lienQuan.Add(p.NguoiDuyet.Value);
                foreach (var c in JsonSerializer.Deserialize<List<CapDuyetRequest>>(p.CapJson)!)
                    lienQuan.Add(c.NguoiId);
            }
            nguoi.RemoveAll(a=>!lienQuan.Contains(a.Id));
        }
        return new { Toi=id, DonVi=_db.DM_DONVIs.Where(x=>x.Id==dv).Select(x=>x.TenGoi).FirstOrDefault(),
            DuAn=duAn, Loai=loai, Nguoi=nguoi, NguoiDuyet=lapBan ? Nguoi(dv) : [], DanhSach=ds, NhatKy=nk,
            HienTai=_db.Database.SqlQueryRaw<DateTime>("SELECT SYSDATETIME() AS [Value]").Single() };
    });

    private static string CapJson(PostQuyTrinhDongRequest r) =>
        JsonSerializer.Serialize(r.Cap.Select(c => new { Ten=c.Ten.Trim(),c.NguoiId }));

    private void KiemTraPhamVi(Guid dv, PostQuyTrinhDongRequest r)
    {
        KiemTra(_db.Database.SqlQuery<int>($"SELECT COUNT(*) AS [Value] FROM dbo.QTD_PhamViDuAn WHERE DuAnId={r.DuAnId} AND DonViId={dv}").Single()==1,
            "Dự án không còn thuộc đơn vị hoặc đã ngừng hoạt động.");
        KiemTra(!r.LoaiCongViecId.HasValue || _db.DM_LOAICONGVIECs.Any(x=>x.Id==r.LoaiCongViecId && !x.IsDeleted && x.IsActived),
            "Loại công việc không hợp lệ.");
    }

    private string MoPhong(Guid dv, PostQuyTrinhDongRequest r)
    {
        KiemTraPhamVi(dv,r);
        KiemTra(!r.Khoa || (!r.TuChot && r.Cap.Count==0), "Khóa nhận việc mới không đi kèm tuyến duyệt.");
        KiemTra(r.Khoa || (r.Cap.Count==0) == r.TuChot, "Phải chọn cấp duyệt hoặc cho tự chốt. Không được cấu hình đồng thời.");
        KiemTra(!string.IsNullOrWhiteSpace(r.LyDo), "Ghi lý do thay đổi.");
        KiemTra(r.HieuLuc.Kind == DateTimeKind.Unspecified, "Nhập giờ Việt Nam theo định dạng năm-tháng-ngàyTgiờ:phút.");
        var ids = r.Cap.Select(x => x.NguoiId).ToHashSet();
        KiemTra(ids.Count==r.Cap.Count,"Mỗi cấp cần một người duyệt khác nhau.");
        KiemTra(ids.IsSubsetOf(Nguoi(dv).Select(x => x.Id)), "Người duyệt phải đang hoạt động, cùng đơn vị và có quyền duyệt công việc.");

        // Mỗi phiên bản tham chiếu đúng đầu chuỗi đã duyệt. Hai phạm vi mọi loại và loại cụ thể không cùng hiệu lực.
        var daDuyet = _db.Database.SqlQuery<MODELQuyTrinhDong>($"""
            SELECT p.*,0 DangXuLy,0 DaDong FROM dbo.QTD_PhienBan p
            WHERE p.DonViId={dv} AND p.DuAnId={r.DuAnId} AND p.TrangThai='DUYET'
            ORDER BY p.HieuLuc DESC,p.PhienBan DESC
            """).ToList();
        KiemTra(!daDuyet.Any(p=>p.LoaiCongViecId!=r.LoaiCongViecId && (!p.LoaiCongViecId.HasValue || !r.LoaiCongViecId.HasValue)),
            "Trùng phạm vi mọi loại và loại cụ thể. Chọn đúng phạm vi hiện có.");
        var goc = daDuyet.FirstOrDefault(p=>p.LoaiCongViecId==r.LoaiCongViecId);
        KiemTra(goc?.Id==r.GocId, "Phạm vi đã đổi. Tải lại và sao chép trên phiên bản mới nhất.");
        KiemTra(goc==null || r.HieuLuc>goc.HieuLuc,"Mốc mới phải sau mốc của bản gần nhất.");
        KiemTra(!r.Khoa || goc!=null,"Chưa có quy trình để ngừng nhận mới.");
        var dem = _db.Database.SqlQuery<int>($"""
            SELECT COUNT(*) [Value] FROM dbo.QTD_Viec v JOIN dbo.QTD_PhienBan p ON p.Id=v.PhienBanId
            WHERE p.DonViId={dv} AND p.DuAnId={r.DuAnId}
              AND ISNULL(CONVERT(varchar(36),p.LoaiCongViecId),'')={r.LoaiCongViecId?.ToString() ?? ""}
              AND v.TrangThai NOT IN ('XONG','GIO')
            """).Single();
        var ketQua = r.Khoa ? "Chặn tạo mới" : r.TuChot ? "Tự chốt khi đủ quyền" : $"Qua {r.Cap.Count} cấp, trả lại thì trình từ cấp 1";
        return $"Việc mới: {ketQua}. {dem} việc đang xử lý giữ bản cũ. Việc đã đóng chỉ tra cứu.";
    }

    private void Ghi(Guid id,Guid tk,string lenh,string noiDung) =>
        _db.Database.ExecuteSqlInterpolated($"""
            INSERT dbo.QTD_NhatKyPhienBan(PhienBanId,NguoiId,Lenh,ChiTiet) VALUES({id},{tk},{lenh},{noiDung})
            """);

    public BaseResponse<object> Insert(string ten,PostQuyTrinhDongRequest r) => TraVe(() =>
    {
        using var tx = _db.Database.BeginTransaction(IsolationLevel.Serializable);
        var (tk,dv) = TaiKhoan(ten);
        KiemTraPhamVi(dv,r);
        var id = Guid.NewGuid();
        var loai = r.LoaiCongViecId?.ToString() ?? "";
        var v = _db.Database.SqlQuery<int>($"""
            SELECT ISNULL(MAX(PhienBan),0)+1 AS [Value] FROM dbo.QTD_PhienBan WITH(UPDLOCK,HOLDLOCK)
            WHERE DonViId={dv} AND DuAnId={r.DuAnId} AND ISNULL(CONVERT(varchar(36),LoaiCongViecId),'')={loai}
            """).Single();
        if (r.GocId.HasValue)
            KiemTra(_db.Database.SqlQuery<int>($"""
                SELECT COUNT(*) AS [Value] FROM dbo.QTD_PhienBan
                WHERE Id={r.GocId} AND DonViId={dv} AND DuAnId={r.DuAnId} AND TrangThai='DUYET'
                AND ISNULL(CONVERT(varchar(36),LoaiCongViecId),'')={loai}
                """).Single()==1, "Bản gốc không thuộc phạm vi đã chọn.");
        _db.Database.ExecuteSqlInterpolated($"""
            INSERT dbo.QTD_PhienBan(Id,DonViId,DuAnId,LoaiCongViecId,Ma,Ten,PhienBan,TrangThai,HieuLuc,Khoa,TuChot,
                CapJson,GocId,NguoiTao,NgayTao,LyDo)
            VALUES({id},{dv},{r.DuAnId},{r.LoaiCongViecId},{r.Ma.Trim()},{r.Ten.Trim()},{v},'NHAP',{r.HieuLuc},
                {r.Khoa},{r.TuChot},{CapJson(r)},{r.GocId},{tk},SYSDATETIME(),{r.LyDo})
            """);
        Ghi(id,tk,"NHAP",r.LyDo ?? "Lưu nháp");
        tx.Commit();
        return new {Id=id,PhienBan=v};
    });

    public BaseResponse<object> XuLy(string ten, LenhQuyTrinhDongRequest r,string lenh) => TraVe(() =>
    {
        using var tx = _db.Database.BeginTransaction(IsolationLevel.Serializable);
        var (tk,dv) = TaiKhoan(ten);
        var p = _db.Database.SqlQuery<MODELQuyTrinhDong>($"""
            SELECT p.*,0 DangXuLy,0 DaDong FROM dbo.QTD_PhienBan p WITH(UPDLOCK,HOLDLOCK) WHERE p.Id={r.Id} AND p.DonViId={dv}
            """).SingleOrDefault() ?? throw new LoiQuyTrinh("Không tìm thấy phiên bản trong đơn vị.");
        var duyet = lenh is "DUYET" or "TRA";
        KiemTra(duyet ? p.TrangThai=="CHO" && p.NguoiTao!=tk : p.TrangThai=="NHAP" && p.NguoiTao==tk,
            "Kiểm tra trạng thái và người lập. Người lập không được duyệt bản của mình.");
        var lyDo = r.LyDo?.Trim() ?? "";
        KiemTra(lyDo.Length<=1000 && (!duyet || lyDo.Length>0),"Nhập lý do phê duyệt hoặc trả lại, tối đa 1.000 ký tự.");
        if (lenh == "TRA")
        {
            _db.Database.ExecuteSqlInterpolated($"UPDATE dbo.QTD_PhienBan SET TrangThai='TRA',NguoiDuyet={tk},NgayDuyet=SYSDATETIME() WHERE Id={p.Id}");
        }
        else
        {
            var request = new PostQuyTrinhDongRequest
            {
                DuAnId=p.DuAnId,LoaiCongViecId=p.LoaiCongViecId,GocId=p.GocId,Ma=p.Ma,Ten=p.Ten,HieuLuc=p.HieuLuc,
                Khoa=p.Khoa,TuChot=p.TuChot,Cap=JsonSerializer.Deserialize<List<CapDuyetRequest>>(p.CapJson)!,LyDo=p.LyDo
            };
            var moPhong = MoPhong(dv,request);
            if (lenh == "THU") lyDo = moPhong;
            else
            {
                KiemTra(_db.Database.SqlQuery<int>($"SELECT COUNT(*) [Value] FROM dbo.QTD_NhatKyPhienBan WHERE PhienBanId={p.Id} AND Lenh='THU' AND NguoiId={p.NguoiTao}").Single()>0,
                    "Cần chạy thử thành công trước khi gửi.");
                if (lenh == "GUI")
                {
                    _db.Database.ExecuteSqlInterpolated($"UPDATE dbo.QTD_PhienBan SET TrangThai='CHO' WHERE Id={p.Id}");
                    lyDo = moPhong;
                }
                else if (lenh == "DUYET")
                    _db.Database.ExecuteSqlInterpolated($"""
                        DECLARE @lucDuyet datetime2=SYSDATETIME();
                        UPDATE dbo.QTD_PhienBan SET TrangThai='DUYET',NguoiDuyet={tk},NgayDuyet=@lucDuyet,
                            HieuLuc=IIF(HieuLuc<@lucDuyet,@lucDuyet,HieuLuc) WHERE Id={p.Id}
                        """);
                else throw new LoiQuyTrinh("Lệnh không hợp lệ.");
            }
        }
        Ghi(p.Id,tk,lenh,lyDo);
        tx.Commit();
        return lyDo;
    });
}
