using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYDUAN.Requests;
using Newtonsoft.Json;
using System.Data;

namespace BE.Controllers.DUAN;

// 09/12/2026 tối — SIẾT QUYỀN màn Quản lý tổng thể dự án (quanlyduan/index). Chủ dự án duyệt 4 quyết định:
//   (1) chủ trì KHÔNG còn quyền Xoá / Đóng dự án (chỉ Sửa dự án mình chủ trì);
//   (2) PHẠM VI: chỉ CEO / toàn quyền QLDA / Kế toán thấy 100% dự án; người khác (kể cả có quyền Xem màn) chỉ dự án mình
//       chủ trì ∪ thành viên ∪ được giao việc ∪ quản lý chấm công (dbo.fn_DUAN_PhamViCuaToi / fn_DUAN_TrongPhamVi);
//   (3) «PM triển khai / Site PIC» = Người quản lý chấm công dự án (CL_CHAMNHANH_QUANLY) — được Sửa dự án mình quản lý;
//   (4) Kế toán: xem 100% + hợp đồng, CHỈ XEM — riêng nhóm trường hợp đồng / tài chính được sửa.
// Ma trận: Thêm / Xoá / Đóng = HasFullProjectControl. Sửa = Full ∨ chủ trì ∨ quản lý chấm công dự án đó (Kế toán: chỉ trường hợp đồng).
// Xem hợp đồng = CanViewProjectContract (= Full ∨ Kế toán). Nhật ký: DUAN_QUANLYDUAN_THAOTAC_LOG (thêm / xoá / sửa hợp đồng / đổi trạng thái).
public partial class QuanLyDuAnController
{
    private const string KHOA_FULL = "sb_qlda_full", KHOA_KT = "sb_qlda_ketoan";

    private static object? Scalar(HttpContext http, string sql, params (string ten, object? gt)[] ts)
    {
        var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
        var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
        using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
        cn.Open();
        using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 30 };
        foreach (var (ten, gt) in ts) cmd.Parameters.AddWithValue(ten, gt ?? DBNull.Value);
        return cmd.ExecuteScalar();
    }

    private static string Nguoi(HttpContext http) => http.User.Identity?.Name ?? "";

    /// <summary>CEO (dbo.fn_HT_LaCeo; admin thật qua CoQuyen) HOẶC đủ Thêm ∧ Sửa ∧ Xoá màn Quản lý dự án. Nhớ theo request.</summary>
    internal static bool HasFullProjectControl(HttpContext http)
    {
        if (http.Items.TryGetValue(KHOA_FULL, out var v) && v is bool b) return b;
        bool kq = false;
        try
        {
            kq = (AttributePermission.CoQuyen(http, "quanlyduan", ActionType.THEMMOI)
                  && AttributePermission.CoQuyen(http, "quanlyduan", ActionType.CAPNHAT)
                  && AttributePermission.CoQuyen(http, "quanlyduan", ActionType.XOA));
            if (!kq && !string.IsNullOrWhiteSpace(Nguoi(http)))
                kq = Convert.ToInt32(Scalar(http, "SELECT CAST(dbo.fn_HT_LaCeo(@u) AS INT)", ("@u", Nguoi(http))) ?? 0) == 1;
            if (!kq) kq = global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(http, "duan_moiduancontroller");   // 12/12/2026 P1-1 đợt 2: admin phân công «Quản lý dự án · Toàn quyền mọi dự án»
        }
        catch { kq = false; }
        http.Items[KHOA_FULL] = kq;
        return kq;
    }

    /// <summary>Kế toán = xem được chi phí (dashboard tài chính HOẶC chi + thu + lương — XemChiPhi).</summary>
    internal static bool LaKeToanDuAn(HttpContext http)
    {
        if (http.Items.TryGetValue(KHOA_KT, out var v) && v is bool b) return b;
        bool kq; try { kq = XemChiPhi(http, out _); } catch { kq = false; }
        http.Items[KHOA_KT] = kq;
        return kq;
    }

    /// <summary>Xem thông tin hợp đồng / tài chính dự án.</summary>
    internal static bool CanViewProjectContract(HttpContext http) => HasFullProjectControl(http) || LaKeToanDuAn(http) || global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(http, "duan_hopdongcontroller");   // 12/12/2026 P1-1 đợt 2

    /// <summary>Thấy 100% dự án (không thu hẹp phạm vi).</summary>
    internal static bool XemToanBoDuAn(HttpContext http) => HasFullProjectControl(http) || LaKeToanDuAn(http);

    /// <summary>Dự án nằm trong phạm vi người gọi (chủ trì ∪ thành viên ∪ có việc ∪ quản lý chấm công) — hoặc người gọi thấy toàn bộ.</summary>
    internal static bool TrongPhamViDuAn(HttpContext http, Guid? duAnId)
    {
        if (XemToanBoDuAn(http)) return true;
        if (duAnId == null || duAnId == Guid.Empty) return false;
        try { return Convert.ToInt32(Scalar(http, "SELECT CAST(dbo.fn_DUAN_TrongPhamVi(@u, @d) AS INT)", ("@u", Nguoi(http)), ("@d", duAnId)) ?? 0) == 1; }
        catch { return false; }
    }

    /// <summary>Tập DuAnId trong phạm vi người gọi (chủ trì ∪ thành viên ∪ có việc ∪ quản lý chấm công) — lọc các API trả nhiều dự án không qua SP danh sách.</summary>
    private HashSet<Guid> PhamViCuaToiIds()
    {
        var kq = new HashSet<Guid>();
        try
        {
            var enc = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand(@"SELECT DuAnId FROM dbo.fn_DUAN_PhamViCuaToi(@u)
                UNION SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id), 0) & 1 = 1", cn) { CommandTimeout = 60 };
            cmd.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = Nguoi(HttpContext);
            using var rd = cmd.ExecuteReader();
            while (rd.Read()) kq.Add(rd.GetGuid(0));
        }
        catch { }
        return kq;
    }

    /// <summary>Được SỬA thông tin chung dự án: Full ∨ chủ trì ∨ người quản lý chấm công dự án đó (PM / Site PIC).</summary>
    internal static bool SuaDuocDuAn(HttpContext http, Guid duAnId)
    {
        if (HasFullProjectControl(http)) return true;
        if (duAnId == Guid.Empty) return false;
        try
        {
            return Convert.ToInt32(Scalar(http,
                "SELECT CASE WHEN ISNULL(dbo.fn_DUAN_LaChuTri(@u, @d), 0) = 1 OR ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, @d), 0) & 1 = 1 THEN 1 ELSE 0 END",
                ("@u", Nguoi(http)), ("@d", duAnId)) ?? 0) == 1;
        }
        catch { return false; }
    }

    /// <summary>Người không thấy toàn bộ → đặt cờ thu hẹp danh sách (service truyền @iChuTriCCUser — SP lọc theo fn_DUAN_PhamViCuaToi).</summary>
    private void ThuHepPhamViDanhSach()
    {
        if (XemToanBoDuAn(HttpContext)) return;
        var u = Nguoi(HttpContext);
        if (!string.IsNullOrWhiteSpace(u)) HttpContext.Items[ChuTriQuyen.KHOA_DS] = u;
    }

    // «Đóng» dự án = chuyển giai đoạn Hoàn thành hoặc trạng thái 6 (cùng định nghĩa guard tài sản ở QUANLYDUANService.Update)
    private static readonly Guid GiaiDoanHoanThanhDuAn = Guid.Parse("DCE06D7E-5DD7-4823-B8CE-37AAE3163762");
    private static bool LaDong(PostQuanLyDuAnRequest r) => r != null && (r.GiaiDoanId == GiaiDoanHoanThanhDuAn || r.TrangThaiDuAnId is 6 or 9);   // 9 = Đã huỷ (16/12/2026)

    private static void AnHopDongInfo(MODELS.DUAN.QUANLYDUAN.Dtos.ProjectInfoVm? m)
    {
        if (m == null) return;
        m.GiaTriHD = 0; m.TongDuToan = 0; m.ChiPhiHoSo = 0; m.ChiPhiTrienKhai = 0; m.ChiPhiCode = 0; m.SoHopDong = null; m.HopDongSo = null;
    }

    private IActionResult Cam(string thongBao) => StatusCode(403, new ApiResponse(false, 403, thongBao));

    /// <summary>IDOR: chặn đọc / sửa một dự án ngoài phạm vi. null = cho qua.</summary>
    private IActionResult? ChanNgoaiPhamVi(Guid? duAnId)
        => TrongPhamViDuAn(HttpContext, duAnId) ? null : Cam("Bạn không tham gia dự án này nên không xem được thông tin.");

    /// <summary>Kế toán (không phải người sửa được dự án): chỉ ghi nhóm trường hợp đồng / tài chính, mọi trường khác giữ nguyên bản hiện tại.</summary>
    private static PostQuanLyDuAnRequest ChiGhiHopDong(PostQuanLyDuAnRequest gui, PostQuanLyDuAnRequest hienTai)
    {
        var moi = JsonConvert.DeserializeObject<PostQuanLyDuAnRequest>(JsonConvert.SerializeObject(hienTai))!;
        moi.Id = hienTai.Id;
        moi.SoHopDong = gui.SoHopDong; moi.HopDongSo = gui.HopDongSo; moi.LoaiHopDongId = gui.LoaiHopDongId;
        moi.DonViKyHD = gui.DonViKyHD; moi.KyNgay = gui.KyNgay; moi.PhuLuc = gui.PhuLuc;
        moi.GiaTriHD = gui.GiaTriHD; moi.TongDuToan = gui.TongDuToan;
        moi.ChiPhiHoSo = gui.ChiPhiHoSo; moi.ChiPhiTrienKhai = gui.ChiPhiTrienKhai; moi.ChiPhiCode = gui.ChiPhiCode;
        moi.BaoCaoHoanThanhHopDong = gui.BaoCaoHoanThanhHopDong; moi.BaoCaoHoanThanhHopDongJSON = gui.BaoCaoHoanThanhHopDongJSON;
        moi.ListChiPhiThucHien = gui.ListChiPhiThucHien;
        var giu = new HashSet<string>(_truongHopDong, StringComparer.OrdinalIgnoreCase);
        moi.TruongGui = gui.TruongGui == null ? _truongHopDong.ToList() : gui.TruongGui.Where(giu.Contains).ToList();
        return moi;
    }

    // ---- Nhật ký thao tác (bảng DUAN_QUANLYDUAN_THAOTAC_LOG — DOCUMENTS/DuAn/duan_nhatky_thaotac_10-12.sql; 10/12: tên cũ DUAN_QUANLYDUAN_NHATKY trùng bảng nhật ký thi công nên chưa từng ghi được). Lỗi ghi nhật ký không chặn thao tác.
    private void GhiNhatKyDuAn(Guid? duAnId, string hanhDong, object? noiDung)
    {
        try
        {
            Scalar(HttpContext,
                "IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_THAOTAC_LOG') IS NOT NULL INSERT dbo.DUAN_QUANLYDUAN_THAOTAC_LOG (DuAnId, HanhDong, NoiDung, Nguoi, NguoiThat, IP) VALUES (@d, @h, @n, @u, @t, @ip)",
                ("@d", duAnId), ("@h", hanhDong), ("@n", noiDung == null ? null : JsonConvert.SerializeObject(noiDung)),
                ("@u", Nguoi(HttpContext)), ("@t", HttpContext.Items[UyQuyenLamThayMiddleware.KHOA]?.ToString()),
                ("@ip", HttpContext.Connection.RemoteIpAddress?.ToString()));
        }
        catch (Exception ex) { LogError(Nguoi(HttpContext) + " / Lỗi ghi nhật ký dự án", ex); }
    }

    private static object HopDongTomTat(PostQuanLyDuAnRequest? r) => r == null ? new { } : new
    {
        r.SoHopDong, r.HopDongSo, r.LoaiHopDongId, r.DonViKyHD, r.KyNgay, r.PhuLuc, r.GiaTriHD, r.TongDuToan,
        r.ChiPhiHoSo, r.ChiPhiTrienKhai, r.ChiPhiCode
    };

    /// <summary>So nhóm trường hợp đồng trước / sau; khác thì trả cặp {Truoc, Sau}, giống thì null.</summary>
    private static object? KhacHopDong(PostQuanLyDuAnRequest? truoc, PostQuanLyDuAnRequest? sau)
    {
        var a = JsonConvert.SerializeObject(HopDongTomTat(truoc)); var b = JsonConvert.SerializeObject(HopDongTomTat(sau));
        return a == b ? null : new { Truoc = HopDongTomTat(truoc), Sau = HopDongTomTat(sau) };
    }

    // 10/12 — FE: DuAnId người đăng nhập được SỬA theo vai trò (chủ trì ∪ người quản lý chấm công = PM / Site PIC) → hiện nút Sửa đúng dòng.
    // Chỉ xét CHÍNH người gọi nên không cần quyền màn (NONE). Full không cần gọi (FE đã mở mọi dòng).
    [HttpPost, Route("sua-duoc-cua-toi")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult SuaDuocCuaToi() => Tra("SuaDuocCuaToi", () =>
    {
        var ds = new List<Guid>();
        var u = Nguoi(HttpContext);
        if (!string.IsNullOrWhiteSpace(u))
        {
            var enc = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand(@"SELECT DuAnId FROM dbo.fn_DUAN_ChuTriCuaToi(@u)
                UNION SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id), 0) & 1 = 1", cn) { CommandTimeout = 60 };
            cmd.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = u;
            using var rd = cmd.ExecuteReader();
            while (rd.Read()) ds.Add(rd.GetGuid(0));
        }
        return new MODELS.BaseResponse<List<Guid>> { Data = ds };
    });
}
