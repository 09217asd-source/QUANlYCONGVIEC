using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.DUAN.TRANGTHAICONGVIEC.Request;
using REPONSITORY.DUAN.QUANLYDUAN;

namespace BE.Controllers.DUAN;

[Route("api/[controller]")]
[ApiController]
public partial class QuanLyDuAnController : BaseController<QuanLyDuAnController>
{
    private readonly IQUANLYDUANService _service;

    public QuanLyDuAnController(IQUANLYDUANService service)
    {
        _service = service;
    }
    // Phương án tài chính hợp đồng theo quy chế; số thực chi chỉ trả cho người được xem lợi nhuận
    // Xem chi phí: dashboard tài chính, hoặc đủ thu, chi, lương. Số lương từng người chỉ cho người xem được bảng lương
    internal static bool XemChiPhi(HttpContext http, out bool xemLuong)
    {
        xemLuong = false;
        var claim = http.User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
        if (!Guid.TryParse(claim, out var userId)) return false;
        var quyen = http.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>().GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
        bool Co(string ten) => !quyen.Error && quyen.Data != null && quyen.Data.Any(x => x.IsXem && string.Equals(x.ControllerName, ten, StringComparison.OrdinalIgnoreCase));
        xemLuong = Co("payrollcontroller");
        return Co("dashboardtaichinhcontroller") || (Co("quanlychicontroller") && Co("quanlythucontroller") && xemLuong);
    }

    // Số thực chi chỉ cho người xem được dashboard tài chính hoặc có đủ quyền thu, chi, lương
    internal static MODELS.BaseResponse<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELPhuongAnTongHop> LayPhuongAn(HttpContext http, Guid? duAnId)
    {
        var xemThuc = XemChiPhi(http, out _);
        return http.RequestServices.GetRequiredService<REPONSITORY.TAICHINH.QUANLYCHI.IQUANLYCHIService>().PhuongAnHopDong(duAnId == Guid.Empty ? null : duAnId, xemThuc);
    }

    private REPONSITORY.TAICHINH.QUANLYCHI.IQUANLYCHIService ChiService => HttpContext.RequestServices.GetRequiredService<REPONSITORY.TAICHINH.QUANLYCHI.IQUANLYCHIService>();

    // 09/12/2026 — NGƯỜI ĐƯỢC XEM THÔNG TIN HỢP ĐỒNG / TÀI CHÍNH của dự án. Không có quyền này thì BE GÁN NULL mọi trường
    // hợp đồng/tài chính ở get-list / get-by-id / get-by-post (chống over-fetch + lọt Excel; lớp ẩn cột FE chỉ là che thêm).
    //   = Xem được chi phí (XemChiPhi: dashboard tài chính HOẶC chi+thu+lương — nhóm Kế toán)
    //     HOẶC TOÀN QUYỀN Quản lý dự án (đủ Thêm∧Sửa∧Xoá — gồm admin thật) HOẶC ceo (dbo.fn_HT_LaCeo; admin chỉ khi cờ ADMIN_LA_CEO).
    // Chủ trì / PM / nhân viên (không thuộc nhóm trên) KHÔNG thấy số hợp đồng/tài chính, dù vẫn thấy dự án theo phạm vi.
    internal static bool XemHopDong(HttpContext http) => CanViewProjectContract(http);   // 09/12 tối: gom về hàm chung (QuanLyDuAnController.PhamVi.cs)
    private static bool XemHopDongCu(HttpContext http)
    {
        try
        {
            if (XemChiPhi(http, out _)) return true;
            if (AttributePermission.CoQuyen(http, "quanlyduan", ActionType.THEMMOI)
                && AttributePermission.CoQuyen(http, "quanlyduan", ActionType.CAPNHAT)
                && AttributePermission.CoQuyen(http, "quanlyduan", ActionType.XOA)) return true;
            var nguoi = http.User.Identity?.Name;
            if (!string.IsNullOrWhiteSpace(nguoi))
            {
                var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
                var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new Microsoft.Data.SqlClient.SqlCommand("SELECT CAST(dbo.fn_HT_LaCeo(@u) AS INT)", cn) { CommandTimeout = 30 };
                cmd.Parameters.Add("@u", System.Data.SqlDbType.NVarChar, 100).Value = nguoi;
                if (Convert.ToInt32(cmd.ExecuteScalar() ?? 0) == 1) return true;
            }
        }
        catch { }
        return false;
    }

    // 09/12/2026 — ẩn TUYỆT ĐỐI trường hợp đồng/tài chính trên bản ĐỌC (get-list từng dòng / get-by-id).
    internal static void AnHopDong(MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuanLyDuAn m)   // 12/12: internal — dùng chung Phân công dự án
    {
        if (m == null) return;
        m.LoaiHD = null; m.SoHopDong = null; m.HopDongSo = null; m.LoaiHopDongId = null; m.DonViKyHD = null; m.KyNgay = null; m.PhuLuc = null;
        m.GiaTriHD = null; m.SoTienThuChi = null; m.ConLaiThuChi = null; m.TongDuToan = null;
        m.ChiPhiHoSo = null; m.ChiPhiTrienKhai = null; m.ChiPhiCode = null;
        m.VATHoaDon = null; m.DoanhThuHoaDon = null; m.NgayHoaDon = null; m.SoHoaDon = null; m.QuyHoaDon = null;
        m.NgayThu = null; m.Quy = null;
        m.BaoCaoHoanThanhHopDong = null;
        m.ListChiPhiThucHien = new();
    }

    // 09/12/2026 — ẩn hợp đồng/tài chính trên form Sửa (get-by-post). GIỮ LoaiHopDongId để form không vỡ [Required]; khi Lưu luôn khôi phục số cũ (GiuHopDong).
    internal static void AnHopDongForm(MODELS.DUAN.QUANLYDUAN.Requests.PostQuanLyDuAnRequest r)   // 12/12: internal — dùng chung Phân công dự án
    {
        if (r == null) return;
        r.SoHopDong = null; r.HopDongSo = null; r.DonViKyHD = null; r.KyNgay = null; r.PhuLuc = null;
        r.GiaTriHD = null; r.TongDuToan = null; r.ChiPhiHoSo = null; r.ChiPhiTrienKhai = null; r.ChiPhiCode = null;
        r.BaoCaoHoanThanhHopDong = null; r.BaoCaoHoanThanhHopDongJSON = null;
        r.ListChiPhiThucHien = null;   // null = giữ nguyên khi ghi
    }

    private static readonly string[] _truongHopDong = { "SoHopDong", "HopDongSo", "LoaiHopDongId", "DonViKyHD", "KyNgay", "PhuLuc", "GiaTriHD", "TongDuToan", "ChiPhiHoSo", "ChiPhiTrienKhai", "ChiPhiCode", "BaoCaoHoanThanhHopDong", "BaoCaoHoanThanhHopDongJSON", "ListChiPhiThucHien" };

    // 09/12/2026 — người KHÔNG có quyền xem hợp đồng không được SỬA các số này: chép giá trị HIỆN TẠI vào request + loại khỏi TruongGui (giữ nguyên khi ghi).
    private static void GiuHopDong(MODELS.DUAN.QUANLYDUAN.Requests.PostQuanLyDuAnRequest dest, MODELS.DUAN.QUANLYDUAN.Requests.PostQuanLyDuAnRequest cur)
    {
        if (dest == null || cur == null) return;
        dest.SoHopDong = cur.SoHopDong; dest.HopDongSo = cur.HopDongSo; dest.LoaiHopDongId = cur.LoaiHopDongId;
        dest.DonViKyHD = cur.DonViKyHD; dest.KyNgay = cur.KyNgay; dest.PhuLuc = cur.PhuLuc;
        dest.GiaTriHD = cur.GiaTriHD; dest.TongDuToan = cur.TongDuToan;
        dest.ChiPhiHoSo = cur.ChiPhiHoSo; dest.ChiPhiTrienKhai = cur.ChiPhiTrienKhai; dest.ChiPhiCode = cur.ChiPhiCode;
        dest.BaoCaoHoanThanhHopDong = cur.BaoCaoHoanThanhHopDong; dest.BaoCaoHoanThanhHopDongJSON = cur.BaoCaoHoanThanhHopDongJSON;
        dest.ListChiPhiThucHien = null;   // không đụng chi phí thực hiện
        if (dest.TruongGui != null)
        {
            var bo = new HashSet<string>(_truongHopDong, StringComparer.OrdinalIgnoreCase);
            dest.TruongGui = dest.TruongGui.Where(t => !bo.Contains(t)).ToList();
        }
    }

    // Chạy service, ghi log lỗi, trả theo khuôn chung
    private IActionResult Tra<T>(string ten, Func<MODELS.BaseResponse<T>> goi)
    {
        try
        {
            var result = goi();
            if (result.Error) throw new Exception(result.Message);
            return Ok(new ApiOkResponse(result.Data));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi " + ten), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("phuong-an")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult PhuongAn(GetByIdRequest request) => Tra("PhuongAn", () => LayPhuongAn(HttpContext, request?.Id));

    [HttpPost, Route("cau-hinh-hop-dong")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult CauHinhHopDong(GetByIdRequest request) => Tra("CauHinhHopDong", () => ChiService.CauHinhHopDong(request?.Id == Guid.Empty ? null : request?.Id));

    [HttpPost, Route("luu-cau-hinh")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult LuuCauHinh(MODELS.TAICHINH.QUANLYCHI.Dtos.LuuCauHinhRequest request) => Tra("LuuCauHinh", () => ChiService.LuuCauHinh(request));

    [HttpPost, Route("chi-phi-cac-du-an")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ChiPhiCacDuAn() => Tra("ChiPhiCacDuAn", () => XemChiPhi(HttpContext, out _) ? ChiService.ChiPhiCacDuAn() : new MODELS.BaseResponse<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELChiPhiTongHop> { Error = true, Message = "Bạn chưa được cấp quyền xem chi phí dự án." });

    [HttpPost, Route("chi-phi-du-an")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ChiPhiDuAn(GetByIdRequest request) => Tra("ChiPhiDuAn", () => XemChiPhi(HttpContext, out var luong) ? ChiService.ChiPhiDuAn(request.Id ?? Guid.Empty, luong) : new MODELS.BaseResponse<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELChiPhiDuAn> { Error = true, Message = "Bạn chưa được cấp quyền xem chi phí dự án." });

    // Lập kế hoạch công việc: quyền theo chức năng Kế hoạch
    private bool QuyenKeHoach(Func<MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen, bool> dk)
    {
        if (!Guid.TryParse(User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value, out var userId)) return false;
        var pq = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>().GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
        return !pq.Error && pq.Data != null && pq.Data.Any(x => x.ControllerName is "kehoachcontroller" or "quanlycongvieccontroller" && dk(x));
    }

    [HttpPost, Route("ke-hoach-du-lieu")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult KeHoachDuLieu(GetByIdRequest request) => Tra("KeHoachDuLieu", () => QuyenKeHoach(x => x.IsXem) || BE.Helper.ChuTriQuyen.LaChuTri(HttpContext, request.Id, ActionType.XEM) ? _service.KeHoachDuLieu(request.Id ?? Guid.Empty) : new MODELS.BaseResponse<MODELS.DUAN.QUANLYDUAN.Dtos.MODELKeHoachDuLieu> { Error = true, Message = "Bạn chưa được cấp quyền lập kế hoạch." });

    // Đọc mọi trang của tệp thành bảng chữ; ô gộp chỉ giữ ở ô đầu để biết dòng nào là bước của việc phía trên
    [HttpPost, Route("ke-hoach-doc-tep")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult KeHoachDocTep(IFormFile tep) => Tra("KeHoachDocTep", () =>
    {
        var kq = new MODELS.BaseResponse<List<MODELS.DUAN.QUANLYDUAN.Dtos.MODELKeHoachTrang>>();
        try
        {
            if (!QuyenKeHoach(x => x.IsXem)) throw new Exception("Bạn chưa được cấp quyền lập kế hoạch.");
            if (tep == null || tep.Length == 0) throw new Exception("Chưa chọn tệp.");
            if (tep.Length > 15 * 1024 * 1024) throw new Exception("Tệp quá 15 MB.");
            if (!new[] { ".xlsx", ".xls", ".xlsm", ".csv", ".ods" }.Contains(Path.GetExtension(tep.FileName).ToLowerInvariant())) throw new Exception("Chỉ đọc được tệp Excel hoặc CSV.");
            const int soDong = 3000, soCot = 40; kq.Data = new();
            using var luong = tep.OpenReadStream(); using var wb = new Aspose.Cells.Workbook(luong);
            foreach (Aspose.Cells.Worksheet ws in wb.Worksheets)
            {
                if (!ws.IsVisible || kq.Data.Count >= 12) continue;
                var c = ws.Cells; var t = new MODELS.DUAN.QUANLYDUAN.Dtos.MODELKeHoachTrang { Ten = ws.Name, CatBot = c.MaxDataRow >= soDong || c.MaxDataColumn >= soCot };
                for (var i = 0; i <= Math.Min(c.MaxDataRow, soDong - 1); i++)
                {
                    var d = new List<string?>();
                    for (var j = 0; j <= Math.Min(c.MaxDataColumn, soCot - 1); j++)
                    {
                        var o = c.CheckCell(i, j);
                        d.Add(o == null ? null : o.Type == Aspose.Cells.CellValueType.IsDateTime ? o.DateTimeValue.ToString("dd/MM/yyyy") : string.IsNullOrWhiteSpace(o.StringValue) ? o.Value?.ToString()?.Trim() : o.StringValue.Trim());
                    }
                    t.Dong.Add(d);
                }
                if (t.Dong.Any(x => x.Any(y => !string.IsNullOrWhiteSpace(y)))) kq.Data.Add(t);
            }
            if (kq.Data.Count == 0) throw new Exception("Tệp không có dữ liệu.");
        }
        catch (Exception ex) { kq.Error = true; kq.Message = ex.Message; }
        return kq;
    });

    [HttpPost, Route("luu-ke-hoach")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult LuuKeHoach(MODELS.DUAN.QUANLYDUAN.Dtos.LuuKeHoachRequest request) => Tra("LuuKeHoach", () =>
    {
        // 07/12/2026: người chủ trì dự án được lập kế hoạch dự án mình chủ trì (BE/Helper/ChuTriQuyen.cs)
        if (!QuyenKeHoach(x => x.IsThem) && !BE.Helper.ChuTriQuyen.LaChuTri(HttpContext, request.DuAnId, ActionType.THEMMOI)) return new MODELS.BaseResponse<MODELS.DUAN.QUANLYDUAN.Dtos.MODELKeHoachKetQua> { Error = true, Message = "Bạn chưa được cấp quyền lập kế hoạch." };
        var kq = _service.LuuKeHoach(request);
        if (!kq.Error)
        {
            LogInfo(HttpContext.User.Identity?.Name + " / LuuKeHoach", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(new { request.DuAnId, kq.Data.Them })));
            // Báo từng người số việc vừa được giao; báo lỗi không làm hỏng việc đã ghi
            if (request.BaoNguoiNhan && kq.Data.Giao.Count > 0)
                try
                {
                    var tb = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.THONGBAO.ITHONGBAOService>(); var ten = _service.KeHoachDuLieu(request.DuAnId).Data?.TenDuAn;
                    foreach (var g in kq.Data.Giao) tb.GuiNhac(new MODELS.HETHONG.HETHONGTHONGBAO.Dtos.GuiNhacRequest { UserIds = new List<Guid> { g.Key }, TieuDe = $"Được giao {g.Value} việc mới", NoiDung = ten, Kieu = "MOTLAN", MucDo = "info", Url = "/TrangThaiCongViec/Index" }, true, _ => true);
                }
                catch (Exception ex) { LogError(HttpContext.User.Identity?.Name + " / Lỗi báo giao việc", ex); }
        }
        return kq;
    });

    // Vị trí đã lưu của công việc, dự án, chấm công; quyền kiểm tra trong service
    [HttpPost, Route("vi-tri")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult ViTri(MODELS.DUAN.QUANLYDUAN.Dtos.ViTriRequest request) => Tra("ViTri", () => { var (quyen, toi) = QuyenCuaToi(); return _service.ViTri(request, quyen.Contains, toi); });

    // Bản đồ chủ đầu tư; ghim vị trí cần quyền cập nhật dự án
    [HttpPost, Route("ban-do-chu-dau-tu")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult BanDoChuDauTu(GetAllRequest request) => Tra("BanDoChuDauTu", () => _service.BanDoChuDauTu());

    [HttpPost, Route("luu-toa-do-chu-dau-tu")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult LuuToaDoChuDauTu(MODELS.DUAN.QUANLYDUAN.Dtos.LuuToaDoChuDauTuRequest request) => Tra("LuuToaDoChuDauTu", () => _service.LuuToaDoChuDauTu(request));

    [HttpPost, Route("vi-tri-thong-ke")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult ViTriThongKe(MODELS.DUAN.QUANLYDUAN.Dtos.ViTriRequest request) => Tra("ViTriThongKe", () => { var (quyen, toi) = QuyenCuaToi(); return _service.ViTriThongKe(request, quyen.Contains, toi); });

    // Chức năng người đăng nhập được xem
    private (HashSet<string>, Guid?) QuyenCuaToi()
    {
        var quyen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        if (!Guid.TryParse(User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value, out var userId)) return (quyen, null);
        var pq = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>().GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
        if (!pq.Error && pq.Data != null) quyen.UnionWith(pq.Data.Where(x => x.IsXem && x.ControllerName != null).Select(x => x.ControllerName));
        return (quyen, userId);
    }

    // Số tệp của từng dòng trên lưới, lọc theo quyền từng chức năng
    [HttpPost, Route("dem-tep")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult DemTep(MODELS.DUAN.HOSODUAN.Dtos.DemTepRequest request) => Tra("DemTep", () =>
    {
        var quyen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        if (Guid.TryParse(User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value, out var userId))
        {
            var pq = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>().GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
            if (!pq.Error && pq.Data != null) quyen.UnionWith(pq.Data.Where(x => x.IsXem && x.ControllerName != null).Select(x => x.ControllerName));
        }
        // 05/12/2026: ceo mặc định xem toàn bộ tệp (không phụ thuộc quyền màn gốc)
        Func<string, bool> xemF = global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CeoHoacCo(HttpContext, "hosoduan_toanquyencontroller") ? (_ => true) : quyen.Contains;
        var loaiDem = (request.Loai ?? "").ToUpperInvariant();
        var kqDem = HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHOSODUANService>().DemTep(loaiDem, request.Ids, xemF);
        // 06/12/2026: Đề xuất mua hàng còn lưu tệp ở kho đính kèm chung KT_DINHKEM (RefType DXMH) → cộng vào số 📎
        if (loaiDem == "DEXUAT" && kqDem.Data != null)
            try { foreach (var (k, n) in HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().DemKt("DXMH", request.Ids ?? new(), xemF)) kqDem.Data[k] = kqDem.Data.GetValueOrDefault(k) + n; } catch { }
        return kqDem;
    });

    // Mọi tệp của một công việc hoặc một dự án, lọc theo quyền từng chức năng
    [HttpPost, Route("tep-tat-ca")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepTatCa(MODELS.DUAN.HOSODUAN.Dtos.TepTatCaRequest request) => Tra("TepTatCa", () =>
    {
        var quyen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        if (Guid.TryParse(User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value, out var userId))
        {
            var pq = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>().GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
            if (!pq.Error && pq.Data != null) quyen.UnionWith(pq.Data.Where(x => x.IsXem && x.ControllerName != null).Select(x => x.ControllerName));
        }
        // 05/12/2026: ceo mặc định xem toàn bộ tệp (không phụ thuộc quyền màn gốc)
        Func<string, bool> xemF = global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CeoHoacCo(HttpContext, "hosoduan_toanquyencontroller") ? (_ => true) : quyen.Contains;
        // 05/12/2026: ToanBo = Hồ sơ chung (có thể kèm DuAnId để lọc 1 dự án) — chỉ «toàn hệ thống» khi không có DuAnId
        var heThong = request.ToanBo && request.CongViecId == null; var tatCa = heThong && request.DuAnId == null;
        // 14/12/2026: Kho hồ sơ dự án «Tất cả dự án» = gộp các dự án (cùng quyền như chọn từng dự án) — không phải Hồ sơ chung riêng tư
        var khoDuAn = request.KhoDuAn && tatCa && !request.DaXoa && !request.Mau; if (khoDuAn) heThong = false;
        var db0 = HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>();
        if (heThong && request.DaXoa)
        {   // thùng rác hồ sơ: chỉ CEO / người được CEO uỷ quyền
            var tr = new MODELS.BaseResponse<MODELS.DUAN.HOSODUAN.Dtos.MODELTepTatCa>();
            try { tr.Data = new MODELS.DUAN.HOSODUAN.Dtos.MODELTepTatCa { DuAnId = request.DuAnId, Ten = "Thùng rác hồ sơ", Tep = db0.ThungRac(xemF, request.DuAnId), CoGan = true, DacQuyen = true }; }
            catch (Exception ex) { tr.Error = true; tr.Message = ex.Message; }
            return tr;
        }
        if (request.Mau)
        {   // 05/12/2026 — hồ sơ mẫu: theo dự án (mẫu riêng + loại dự án + từng bước) hoặc mọi mẫu (Hồ sơ chung); đã đặt làm mẫu = công bố cho người xem được dự án
            var mr = new MODELS.BaseResponse<MODELS.DUAN.HOSODUAN.Dtos.MODELTepTatCa>();
            try { mr.Data = new MODELS.DUAN.HOSODUAN.Dtos.MODELTepTatCa { DuAnId = request.DuAnId, Ten = "Hồ sơ mẫu", Tep = db0.HoSoMau(request.DuAnId, request.CongViecId), CoGan = db0.CoLienKet(), DacQuyen = db0.DacQuyen(), ChoChiaSe = db0.DuocChiaSe() }; }
            catch (Exception ex) { mr.Error = true; mr.Message = ex.Message; }
            if (mr.Data != null && !mr.Data.DacQuyen) mr.Data.Tep?.RemoveAll(LaTepChamCong);   // 07/12: ảnh chấm công chỉ CEO / uỷ quyền
            return mr;
        }
        var kq = HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHOSODUANService>().TepTatCa(request.DuAnId, request.CongViecId, xemF, tatCa);
        // 05/12/2026 — Hồ sơ chung: thêm tệp lưu trong DB / liên kết Drive (Kho tài liệu, đính kèm dùng chung, quyết định nhân sự, chứng từ lương đã chi trả)
        if (!kq.Error && kq.Data != null && request.CongViecId == null && (request.ToanBo || request.DuAnId != null))
        {
            try { kq.Data.Tep.AddRange(HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().DanhSach(xemF, request.DuAnId, tatCa)); kq.Data.Tep = kq.Data.Tep.OrderByDescending(x => x.Ngay ?? DateTime.MinValue).ThenBy(x => x.Ten).ToList(); }
            catch (Exception) { kq.Data.ChuaDoc.Add("Tệp lưu trong cơ sở dữ liệu"); }
        }
        // 05/12/2026 — tệp được gắn thêm (HT_HOSO_LIENKET, phase33): hiện ở dự án / công việc được gắn; toàn hệ thống: ghi «Gắn vào: …» cho tệp gốc
        if (!kq.Error && kq.Data != null)
        {
            var db = HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>();
            try
            {
                if (!tatCa)
                {
                    var co = new HashSet<string>(kq.Data.Tep.Select(x => x.Url), StringComparer.OrdinalIgnoreCase);
                    var lk = db.LienKetCua(xemF, request.CongViecId == null ? request.DuAnId : null, request.CongViecId).Where(x => !co.Contains(x.Url)).ToList();
                    if (lk.Count > 0) { kq.Data.Tep.AddRange(lk); kq.Data.Tep = kq.Data.Tep.OrderByDescending(x => x.Ngay ?? DateTime.MinValue).ThenBy(x => x.Ten).ToList(); }
                }
                if (heThong)
                {   // Hồ sơ chung (toàn hệ thống hoặc lọc 1 dự án): ghi «Gắn vào: …» cho tệp gốc — thấy ngay tệp đã chia sẻ / gắn cho ai
                    var gv = db.GanVaoTheoTep();
                    if (gv.Count > 0) foreach (var x in kq.Data.Tep) if (x.LienKetId == null && gv.TryGetValue(x.Id, out var ten)) x.GanVao = ten;
                }
                kq.Data.CoGan = db.CoLienKet();
                // tệp đã xoá mềm (thùng rác hồ sơ) không hiện ở đâu cả
                var xoa = db.TepDaXoa(); if (xoa.Count > 0) kq.Data.Tep.RemoveAll(x => xoa.Contains(x.Id));
                kq.Data.DacQuyen = db.DacQuyen(); kq.Data.ChoChiaSe = db.DuocChiaSe();   // 05/12: chia sẻ cần CEO cho phép
                if (heThong)
                {   // 05/12: tệp người khác chia sẻ cho tôi / phòng ban tôi → ghi «Chia sẻ bởi …» (cả CEO, nếu được chia sẻ trực tiếp)
                    var toi0 = User?.Identity?.Name ?? ""; var csb = db.NguoiChiaSeChoToi();
                    if (csb.Count > 0) foreach (var x in kq.Data.Tep) if (x.LienKetId == null && csb.TryGetValue(x.Id, out var ai) && !string.Equals(x.ChuSoHuu, toi0, StringComparison.OrdinalIgnoreCase)) { x.ChiaSeBoi = ai; if (db.LucChiaSeChoToi.TryGetValue(x.Id, out var luc)) x.ChiaSeLuc = luc; if (db.LucToiDaXem.TryGetValue(x.Id, out var dx)) x.DaXemLuc = dx; }
                }
                // Hồ sơ chung: CEO / người được CEO uỷ quyền xem toàn bộ; người khác chỉ tệp của mình + tệp được chia sẻ cho mình / phòng ban mình
                if (heThong && !kq.Data.DacQuyen)
                {
                    var toi = User?.Identity?.Name ?? ""; var chia = db.TepDuocChiaSe();
                    kq.Data.Tep = kq.Data.Tep.Where(x => string.Equals(x.ChuSoHuu, toi, StringComparison.OrdinalIgnoreCase) || chia.Contains(x.Id)).ToList();
                    var chiXem = db.TepChiXem();   // 05/12: chia sẻ «không cho sao chép» → chỉ xem (không phải chủ tệp)
                    if (chiXem.Count > 0) foreach (var x in kq.Data.Tep) if (chiXem.Contains(x.Id) && !string.Equals(x.ChuSoHuu, toi, StringComparison.OrdinalIgnoreCase)) x.KhongSaoChep = true;
                }
            }
            catch (Exception) { kq.Data.ChuaDoc.Add("Tệp được gắn từ hồ sơ khác"); if (heThong) kq.Data.Tep = kq.Data.Tep.Where(x => string.Equals(x.ChuSoHuu, User?.Identity?.Name, StringComparison.OrdinalIgnoreCase)).ToList(); }
        }
        // 07/12/2026 — ẢNH CHẤM CÔNG trong hồ sơ dùng chung (Hồ sơ chung, tệp dự án / công việc, tệp được gắn / chia sẻ): chỉ CEO hoặc người được CEO
        // uỷ quyền (HOSO_UYQUYEN.NguoiDung) xem được — kể cả người có quyền màn Chấm công, người tự chụp, tệp được chia sẻ trước đây. Màn Chấm công giữ nguyên.
        if (!kq.Error && kq.Data != null && kq.Data.Tep != null)
        {
            bool dq; try { dq = kq.Data.DacQuyen || db0.DacQuyen(); } catch (Exception) { dq = global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CeoHoacCo(HttpContext, "hosoduan_toanquyencontroller"); }
            if (!dq) kq.Data.Tep.RemoveAll(LaTepChamCong);
        }
        if (khoDuAn && !kq.Error && kq.Data?.Tep != null) kq.Data.Tep.RemoveAll(x => x.DuAnId == null);   // 14/12: chỉ tệp gắn dự án
        return kq;
    });
    private static bool LaTepChamCong(MODELS.DUAN.HOSODUAN.Dtos.MODELTepMuc x) => string.Equals(x?.Nguon, "CHAMCONG", StringComparison.OrdinalIgnoreCase);

    // 05/12/2026 — Gắn một tệp vào nhiều đối tượng (không tải lại): dùng chung quyền THÊM / CẬP NHẬT «Hồ sơ dự án» hoặc «Dự án»; tệp phải xem được theo quyền màn gốc
    private (HashSet<string> Xem, bool Ghi) QuyenHoSo()
    {
        var xem = new HashSet<string>(StringComparer.OrdinalIgnoreCase); var ghi = false;
        if (Guid.TryParse(User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value, out var userId))
        {
            var pq = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>().GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
            if (!pq.Error && pq.Data != null)
            {
                xem.UnionWith(pq.Data.Where(x => x.IsXem && x.ControllerName != null).Select(x => x.ControllerName));
                ghi = pq.Data.Any(x => (x.IsThem || x.IsCapNhat) && x.ControllerName != null && (x.ControllerName.Equals("hosoduancontroller", StringComparison.OrdinalIgnoreCase) || x.ControllerName.Equals("quanlyduancontroller", StringComparison.OrdinalIgnoreCase)));
            }
        }
        if (global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CeoHoacCo(HttpContext, "hosoduan_toanquyencontroller")) ghi = true;   // ceo mặc định toàn quyền hồ sơ
        return (xem, ghi);
    }
    private static MODELS.BaseResponse<object> KetQua(Func<object> f)
    {
        var r = new MODELS.BaseResponse<object>();
        try { r.Data = f(); } catch (Exception ex) { r.Error = true; r.Message = ex.Message; }
        return r;
    }
    [HttpPost, Route("tep-tim-doi-tuong")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepTimDoiTuong(MODELS.DUAN.HOSODUAN.Dtos.TepTimDoiTuongRequest request) => Tra("TepTimDoiTuong", () => KetQua(() =>
    {
        if (!QuyenHoSo().Ghi) throw new Exception("Bạn chưa có quyền gắn hồ sơ (cần quyền thêm / cập nhật Hồ sơ dự án hoặc Dự án).");
        return HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().TimDoiTuong(request.Loai ?? "DUAN", request.TuKhoa);
    }));
    [HttpPost, Route("tep-gan")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepGan(MODELS.DUAN.HOSODUAN.Dtos.TepGanRequest request) => Tra("TepGan", () => KetQua(() =>
    {
        var q = QuyenHoSo(); if (!q.Ghi) throw new Exception("Bạn chưa có quyền gắn hồ sơ (cần quyền thêm / cập nhật Hồ sơ dự án hoặc Dự án).");
        if (request?.Tep == null || request.Tep.Count == 0 || request.DoiTuong == null || request.DoiTuong.Count == 0) throw new Exception("Chưa chọn tệp hoặc đối tượng.");
        if (request.Tep.Count * request.DoiTuong.Count > 500) throw new Exception("Gắn tối đa 500 cặp tệp – đối tượng mỗi lần.");
        return HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().Gan(request, global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CeoHoacCo(HttpContext, "hosoduan_toanquyencontroller") ? (_ => true) : q.Xem.Contains);
    }));
    // 05/12/2026 — Xoá mềm hồ sơ (thùng rác) / phục hồi — chỉ CEO hoặc người được CEO uỷ quyền (kiểm trong service)
    [HttpPost, Route("tep-xoa")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepXoa(MODELS.DUAN.HOSODUAN.Dtos.TepGanRequest request) => Tra("TepXoa", () => KetQua(() =>
    {
        if (request?.Tep == null || request.Tep.Count == 0) throw new Exception("Chưa chọn tệp.");
        if (request.Tep.Count > 500) throw new Exception("Xoá tối đa 500 tệp mỗi lần.");
        return HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().Xoa(request, (global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CeoHoacCo(HttpContext, "hosoduan_toanquyencontroller") ? (_ => true) : QuyenHoSo().Xem.Contains));
    }));
    // 06/12/2026 — HUỶ VĨNH VIỄN một / nhiều tệp, không lưu lịch sử: CHỈ tài khoản «ceo» (kiểm cả ở đây và trong service). Tài khoản khác dùng tep-xoa (thùng rác) như cũ.
    [HttpPost, Route("tep-xoa-vinh-vien")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepXoaVinhVien(MODELS.DUAN.HOSODUAN.Dtos.TepGanRequest request) => Tra("TepXoaVinhVien", () => KetQua(() =>
    {
        if (!string.Equals(User?.Identity?.Name, "ceo", StringComparison.OrdinalIgnoreCase)) throw new UnauthorizedAccessException("Chỉ tài khoản CEO mới được huỷ tài liệu vĩnh viễn.");
        if (request?.Tep == null || request.Tep.Count == 0) throw new Exception("Chưa chọn tệp.");
        if (request.Tep.Count > 500) throw new Exception("Huỷ tối đa 500 tệp mỗi lần.");
        return HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().XoaVinhVien(request);
    }));
    [HttpPost, Route("tep-phuc-hoi")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepPhucHoi(GetByIdRequest request) => Tra("TepPhucHoi", () => KetQua(() =>
        HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().PhucHoi(request.Id ?? Guid.Empty)));
    // 06/12/2026 — phục hồi tệp đã xoá ngay ở MÀN GỐC (khối đính kèm chung): quyền kiểm trong service (CEO / uỷ quyền / chính người xoá)
    [HttpPost, Route("tep-daxoa-theo")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepDaXoaTheo(GetByIdRequest request) => Tra("TepDaXoaTheo", () => KetQua(() =>
        HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().TepDaXoaTheo(request.Id ?? Guid.Empty)));
    [HttpPost, Route("tep-phuc-hoi-goc")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepPhucHoiGoc(GetByIdRequest request) => Tra("TepPhucHoiGoc", () => KetQua(() =>
        HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().PhucHoiTaiManGoc(request.Id ?? Guid.Empty)));
    [HttpPost, Route("tep-bo-gan")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepBoGan(GetByIdRequest request) => Tra("TepBoGan", () => KetQua(() =>
        HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().BoGan(request.Id ?? Guid.Empty)));   // SP: người gắn; service mở thêm cho quản trị / CEO / người được uỷ quyền / chủ tệp
    // 05/12/2026 — phase33e: dự án nhiều loại (hồ sơ mẫu / biểu mẫu theo mọi loại). Xem: ai đọc được dự án; ghi: quyền ghi Hồ sơ dự án / Dự án (dùng chung)
    [HttpPost, Route("duan-loai")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult DuAnLoai(MODELS.DUAN.HOSODUAN.Dtos.DuAnLoaiRequest request) => Tra("DuAnLoai", () => KetQua(() =>
        HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().LoaiDuAn(request.DuAnId)));
    [HttpPost, Route("duan-loai-luu")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult DuAnLoaiLuu(MODELS.DUAN.HOSODUAN.Dtos.DuAnLoaiRequest request) => Tra("DuAnLoaiLuu", () => KetQua(() =>
    {
        if (!QuyenHoSo().Ghi) throw new Exception("Bạn chưa có quyền sửa loại dự án (cần quyền thêm / cập nhật Hồ sơ dự án hoặc Dự án).");
        if (request == null || request.DuAnId == Guid.Empty) throw new Exception("Chưa chọn dự án.");
        return HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().LuuLoaiDuAn(request.DuAnId, request.Loai);
    }));
    [HttpPost, Route("tep-lien-ket")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepLienKet(GetByIdRequest request) => Tra("TepLienKet", () => KetQua(() =>
        HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().LienKetTep(request.Id ?? Guid.Empty)));
    // 06/12/2026 — danh sách mọi lượt chia sẻ còn hiệu lực (Hồ sơ dùng chung › Đang chia sẻ › Xuất danh sách)
    [HttpPost, Route("tep-ds-chia-se")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepDsChiaSe() => Tra("TepDsChiaSe", () => KetQua(() =>
        HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().DsChiaSe()));
    // 06/12/2026 — người được chia sẻ xem / tải tệp → ghi lượt (người chia sẻ thấy «Đã xem» ở khung «Nơi gắn, chia sẻ»)
    [HttpPost, Route("tep-da-xem")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepDaXem(TepDaXemRequest request) => Tra("TepDaXem", () => KetQua(() =>
        new { SoLuot = HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().GhiXem(request.Id ?? Guid.Empty, request.Kieu ?? "XEM") }));
    // 06/12/2026 — nhắc người nhận chưa xem tệp của một lượt chia sẻ (khung «Nơi gắn, chia sẻ»)
    [HttpPost, Route("tep-nhac-xem")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepNhacXem(GetByIdRequest request) => Tra("TepNhacXem", () => KetQua(() =>
        HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().NhacXem(request.Id ?? Guid.Empty)));
    public class TepDaXemRequest { public Guid? Id { get; set; } public string? Kieu { get; set; } }
    // 06/12/2026 — lịch sử chia sẻ đã thu hồi của một tệp (khung «Nơi gắn, chia sẻ»)
    [HttpPost, Route("tep-lich-su-chia-se")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepLichSuChiaSe(GetByIdRequest request) => Tra("TepLichSuChiaSe", () => KetQua(() =>
        HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().LichSuChiaSe(request.Id ?? Guid.Empty)));

    // 05/12/2026 — Tải một tệp lưu trong DB (Hồ sơ chung › Tất cả tệp): kiểm lại quyền xem nguồn như khi liệt kê
    [HttpPost, Route("tep-db")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult TepDb(MODELS.DUAN.HOSODUAN.Dtos.TepDbRequest request) => Tra("TepDb", () =>
    {
        var quyen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        if (Guid.TryParse(User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value, out var userId))
        {
            var pq = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>().GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
            if (!pq.Error && pq.Data != null) quyen.UnionWith(pq.Data.Where(x => x.IsXem && x.ControllerName != null).Select(x => x.ControllerName));
        }
        // 05/12/2026: ceo mặc định xem toàn bộ tệp (không phụ thuộc quyền màn gốc)
        Func<string, bool> xemF = global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CeoHoacCo(HttpContext, "hosoduan_toanquyencontroller") ? (_ => true) : quyen.Contains;
        var r = new MODELS.BaseResponse<object>();
        try
        {
            var dbs = HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>();
            if (request.Tai && dbs.ChiDuocXem(request.Id)) throw new UnauthorizedAccessException("Tệp được chia sẻ ở chế độ chỉ xem — không cho tải về / sao chép.");
            var f = dbs.Tai(request.Nguon ?? "", request.Id, xemF);
            if (f == null) { r.Error = true; r.Message = "Không tìm thấy tệp (hoặc tệp nằm trên Google Drive)."; }
            else r.Data = new { f.Value.TenFile, f.Value.LoaiFile, NoiDungBase64 = Convert.ToBase64String(f.Value.NoiDung) };
        }
        catch (Exception ex) { r.Error = true; r.Message = ex.Message; }
        return r;
    });

    [HttpPost, Route("quy-trinh")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult QuyTrinh(GetByIdRequest request) => Tra("QuyTrinh", () => _service.QuyTrinh(request.Id ?? Guid.Empty));

    [HttpPost, Route("quy-trinh-mau")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult QuyTrinhMau(MODELS.DUAN.QUANLYDUAN.Dtos.LayMauQuyTrinhRequest request) => Tra("QuyTrinhMau", () => _service.QuyTrinhMau(request));

    [HttpPost, Route("quy-trinh-tong-hop")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult QuyTrinhTongHop() => Tra("QuyTrinhTongHop", () => _service.QuyTrinhTongHop());

    [HttpPost, Route("luu-quy-trinh")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult LuuQuyTrinh(MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuyTrinhDuAn request) => Tra("LuuQuyTrinh", () => _service.LuuQuyTrinh(request));

    [HttpPost, Route("luu-mau-quy-trinh")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult LuuMauQuyTrinh(MODELS.DUAN.QUANLYDUAN.Dtos.LuuMauQuyTrinhRequest request) => Tra("LuuMauQuyTrinh", () => _service.LuuMauQuyTrinh(request));

    [HttpPost, Route("ap-dung-quy-trinh")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult ApDungQuyTrinh(MODELS.DUAN.QUANLYDUAN.Dtos.ApDungQuyTrinhRequest request) => Tra("ApDungQuyTrinh", () => _service.ApDungQuyTrinh(request));

    #region Chua phan loai
    [HttpPost, Route("get-list-cong-viec-du-an-from-buoc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListCongViecDuAnFromBuoc(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetListCongViecDuAnFromBuoc(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetListCongViecDuAnFromBuoc công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    [HttpPost, Route("get-list-buoc-by-id")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetAllBuocDuAn(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetAllBuocDuAn(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetListCongViecDuAnFromBuoc công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }


    [HttpPost, Route("get-list")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetList(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            ThuHepPhamViDanhSach();   // 09/12 tối: không phải CEO / toàn quyền / Kế toán → chỉ dự án mình tham gia
            var result = _service.GetList(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                // 09/12/2026 — không có quyền xem hợp đồng → BE NULL các trường hợp đồng/tài chính từng dòng (chống lọt lưới + Excel)
                if (result.Data?.Data is List<MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuanLyDuAn> ds && !XemHopDong(HttpContext))
                    foreach (var m in ds) AnHopDong(m);
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("get-thong-ke-trang-thai-duan")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetThongKeTrangThaiDuAn(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            ThuHepPhamViDanhSach();   // 09/12 tối: số đếm khớp danh sách đã thu hẹp
            var result = _service.GetThongKeTrangThaiDuAn(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("get-by-id")]
    [AttributePermission(Action = ActionType.XEM)]   // 09/12/2026: trước để NONE → ai đăng nhập cũng đọc đầy đủ 1 dự án (IDOR + lộ tài chính). Nay yêu cầu quyền Xem (ngoại lệ chủ trì vẫn qua AttributePermission).
    public IActionResult GetById(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var chanPV = ChanNgoaiPhamVi(request.Id); if (chanPV != null) return chanPV;   // 09/12 tối: IDOR
            var result = _service.GetById(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                // 09/12/2026 — không có quyền xem hợp đồng → NULL trường hợp đồng/tài chính của dự án
                if (result.Data != null && !XemHopDong(HttpContext)) AnHopDong(result.Data);
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetById"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-by-post")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetByPost(GetDuAnSuaRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var chanPV = ChanNgoaiPhamVi(request.Id); if (chanPV != null) return chanPV;   // 09/12 tối: IDOR
            var result = _service.GetByPost(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                // 09/12/2026 — không có quyền xem hợp đồng → ẩn số hợp đồng/tài chính trên form Sửa (giữ LoaiHopDongId để không vỡ [Required]; khi Lưu khôi phục số cũ)
                if (result.Data != null && !XemHopDong(HttpContext)) AnHopDongForm(result.Data);
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetByPost"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    #region add new
    [HttpPost, Route("insert")]
    [AttributePermission(Action = ActionType.THEMMOI)]
    public IActionResult Insert(PostQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            if (!HasFullProjectControl(HttpContext)) return Cam("Chỉ CEO hoặc người toàn quyền Quản lý dự án được thêm dự án.");   // 09/12 tối
            // 09/12/2026 — người không có quyền xem hợp đồng không được đặt số hợp đồng/tài chính khi tạo dự án
            if (!XemHopDong(HttpContext)) AnHopDongForm(request);
            var result = _service.Insert(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / Insert", new Exception(TomTat(result.Data)));
                GhiNhatKyDuAn(result.Data?.Id, "THEM", new { request.MaDuAn, request.TenDuAn, request.TrangThaiDuAnId, HopDong = HopDongTomTat(request) });
                TaoMaChamCong(result.Data?.Id);   // 04/12/2026: tự tạo mã chấm công chung cho dự án mới
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Insert"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("Insert-Add-New-Du-An")]
    [AttributePermission(Action = ActionType.THEMMOI)]
    public IActionResult InsertAddNew(PostQuanLyDuAnRequest request)
    {
        try
        {
            if (request != null && !request.IsEdit) ModelState.Remove(nameof(request.LoaiHopDongId));   // 12/12 hình 21: loại hợp đồng nhập ở bước 2, không bắt buộc khi tạo
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            if (!HasFullProjectControl(HttpContext)) return Cam("Chỉ CEO hoặc người toàn quyền Quản lý dự án được thêm dự án.");   // 09/12 tối
            var result = _service.InsertAddNew(request);

            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / InsertAddNew", new Exception(TomTat(result.Data)));
                GhiNhatKyDuAn(null, "THEM", new { request.MaDuAn, request.TenDuAn, request.TrangThaiDuAnId, HopDong = HopDongTomTat(request) });
                TaoMaChamCong(null);   // 04/12/2026: tự tạo mã chấm công chung (mọi dự án chưa có mã — gồm dự án vừa thêm)
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Insert"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    #region update new
    [HttpPost, Route("update")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult Update(PostQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            // 09/12 tối — ma trận Sửa: Full (CEO / toàn quyền QLDA) mọi dự án; chủ trì / người quản lý chấm công đúng dự án mình;
            // Kế toán chỉ nhóm trường hợp đồng / tài chính; còn lại 403.
            var hienTai = _service.GetByPost(new GetDuAnSuaRequest { Id = request.Id });
            if (hienTai.Error || hienTai.Data == null) throw new Exception(hienTai.Message ?? "Không tìm thấy dự án");
            var suaDuoc = SuaDuocDuAn(HttpContext, request.Id);
            if (!suaDuoc)
            {
                if (!LaKeToanDuAn(HttpContext)) return Cam("Bạn chỉ được sửa dự án mình chủ trì hoặc quản lý.");
                request = ChiGhiHopDong(request, hienTai.Data);   // Kế toán: chỉ số hợp đồng / tài chính
            }
            var chanPC = KiemTraQuyenPhanCongDuAn(request);   // 06/12: kiểm soát quyền phân công (chỉ khi đổi danh sách người)
            if (chanPC != null) throw new Exception(chanPC);
            // 09/12/2026 — người KHÔNG có quyền xem hợp đồng không được SỬA số hợp đồng/tài chính: khôi phục giá trị hiện tại trước khi ghi (chống mất dữ liệu khi form đã bị ẩn + chống sửa lén)
            if (!XemHopDong(HttpContext)) GiuHopDong(request, hienTai.Data);
            // 09/12 tối — ĐÓNG dự án (đổi trạng thái) chỉ CEO / toàn quyền QLDA
            var dongDuAn = LaDong(request) && !LaDong(hienTai.Data);
            if (dongDuAn && !HasFullProjectControl(HttpContext))
                return Cam("Chỉ CEO hoặc người toàn quyền Quản lý dự án được chuyển dự án sang Hoàn thành / Đã huỷ.");
            var result = _service.Update(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / Update", new Exception(TomTat(result.Data)));
                // 16/12 — so với dữ liệu ĐỌC LẠI sau khi lưu (form không gửi mọi trường, service giữ giá trị cũ khi trống)
                // → nhật ký không còn ghi «Sau = null» cho trường thực tế không đổi; đọc lại lỗi thì dùng request như cũ.
                var sauLuu = _service.GetByPost(new GetDuAnSuaRequest { Id = request.Id });
                var sau = (!sauLuu.Error && sauLuu.Data != null) ? sauLuu.Data : request;
                var khacHD = KhacHopDong(hienTai.Data, sau); if (khacHD != null) GhiNhatKyDuAn(request.Id, "SUA_HOPDONG", khacHD);
                if (sau.TrangThaiDuAnId != hienTai.Data.TrangThaiDuAnId) VongDoiGhiNhan(request.Id, hienTai.Data.TrangThaiDuAnId, sau.TrangThaiDuAnId);   // 16/12 lịch sử chuyển trạng thái
                if (sau.TrangThaiDuAnId != hienTai.Data.TrangThaiDuAnId || sau.GiaiDoanId != hienTai.Data.GiaiDoanId)
                    GhiNhatKyDuAn(request.Id, dongDuAn ? "DONG" : "DOI_TRANGTHAI", new { TrangThaiTruoc = hienTai.Data.TrangThaiDuAnId, TrangThaiSau = sau.TrangThaiDuAnId, GiaiDoanTruoc = hienTai.Data.GiaiDoanId, GiaiDoanSau = sau.GiaiDoanId });
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Update"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("update-nhan-su-du-an")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult UpdateNhanSuDuAn(PostQuanLyDuAnRequest request)
    {
        try
        {
            // Chỉ ghi chủ trì và nhân sự: không bắt các ô khác của form sửa dự án
            if (!SuaDuocDuAn(HttpContext, request.Id)) return Cam("Bạn chỉ được phân công nhân sự dự án mình chủ trì hoặc quản lý.");   // 09/12 tối
            var result = _service.UpdateNhanSuDuAn(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / UpdateNhanSuDuAn", new Exception(TomTat(result.Data)));
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi UpdateNhanSuDuAn"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    [HttpPost, Route("delete")]
    [AttributePermission(Action = ActionType.XOA)]
    public IActionResult Delete(DeleteRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            if (!HasFullProjectControl(HttpContext)) return Cam("Chỉ CEO hoặc người toàn quyền Quản lý dự án được xoá dự án.");   // 09/12 tối: chủ trì không còn xoá
            var result = _service.Delete(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / Delete", new Exception(TomTat(result.Data)));
                GhiNhatKyDuAn(request.Id, "XOA", null);
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Delete"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("kiem-tra-xoa")]
    [AttributePermission(Action = ActionType.XOA)]
    public IActionResult KiemTraXoa(DeleteListRequest request) => !HasFullProjectControl(HttpContext) ? Cam("Chỉ CEO hoặc người toàn quyền Quản lý dự án được xoá dự án.") : Tra("KiemTraXoa", () => _service.KiemTraXoa(request));

    [HttpPost, Route("delete-list")]
    [AttributePermission(Action = ActionType.XOA)]
    public IActionResult DeleteList(DeleteListRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            if (!HasFullProjectControl(HttpContext)) return Cam("Chỉ CEO hoặc người toàn quyền Quản lý dự án được xoá dự án.");   // 09/12 tối
            var result = _service.DeleteList(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                //SysLog
                LogInfo(HttpContext.User.Identity.Name + " / DeleteList", new Exception(TomTat(result.Data)));
                foreach (var idXoa in request.Ids ?? new List<Guid>()) GhiNhatKyDuAn(idXoa, "XOA", null);
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    [HttpPost, Route("get-all-combo-box-congviec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllComboBoxNew(GetListQuanLyCongViecRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAllComboBoxNew(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog             
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get-all-combobox-duan"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }


    [HttpPost, Route("get-all-combo-box")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllComboBox(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAllComboBox(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllComboBox"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-all-trang-thai-combobox")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllTrangThaiComboBox(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAllTrangThaiComboBox(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllTrangThaiComboBox"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region get-tong-du-an
    [HttpGet, Route("get-tong-du-an")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTongDuAnTheoTungGiaiDoan()
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetTongDuAnTheoTungGiaiDoan();
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTongDuAnTheoTungGiaiDoan"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region FolderDuan
    [HttpPost, Route("getlistfolderduan")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListFolderDuAn(GetListQuanLyDuAnRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListFolderDuAn(param);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    [HttpPost, Route("get-list-folder-group")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListFolderGroup(GetListQuanLyDuAnRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListFolderGroup(param);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    [HttpPost, Route("get-list-folder-cong-viec")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListFolderCongViec(GetListQuanLyDuAnRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListFolderCongViec(param);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    [HttpPost, Route("get-list-folder-file")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListFolderFile(GetListQuanLyDuAnRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListFolderFile(param);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region getlistduan
    [HttpPost, Route("get-list-du-an")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListDuAn(GetListQuanLyDuAnRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListDuAn(param);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region get-trang thai du an

    [HttpPost, Route("get-chu-dau-tu")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetChuDauTu(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetChuDauTu(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi chu dau tu"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    [HttpPost, Route("get-nguoi-chu-tri")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetNguoiChuTri(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetNguoiChuTri(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi nguoi chu tri"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }

    [HttpPost, Route("get-list-buoc-du-an")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetBuoc(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetBuoc(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetTrangThai du an"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    [HttpPost, Route("get-list-du-an-trang-thai")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListDuAnTheoBuoc(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListDuAnTheoBuoc(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-all-combo-box-by-current-user")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllComboBoxByCurrentUser(GetByIdRequest param)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAllComboBoxByCurrentUser(param);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllComboBoxByUserId"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion


    #region thong ke gio cong theo vi tri viec lam
    /// <summary>
    /// thống kê giờ công theo phân loại vị trí việc làm --hieuhh
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    [HttpPost, Route("get-gio-cong-theo-vi-tri-viec-lam")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetListGioCongTheoViTriViecLam(PostGioCongDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetListGioCongTheoViTriViecLam(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetListGioCongTheoViTriViecLam công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    #endregion


    #region GetTimelineGiaiDoan
    /// <summary>
    /// GetTimelineGiaiDoan
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    [HttpPost, Route("get-time-line-giai-doan")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetTimelineGiaiDoan(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetTimelineGiaiDoan(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetTimelineGiaiDoan công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    #endregion


    #region GetProjectCardDto
    /// <summary>
    /// GetProjectCardDto
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    [HttpPost, Route("get-all-project-card-dto")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetProjectCardDto(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetProjectCardDto(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                if (result.Data != null && !XemToanBoDuAn(HttpContext)) { var pv = PhamViCuaToiIds(); result.Data = result.Data.Where(x => pv.Contains(x.Id)).ToList(); }   // 10/12: thẻ dự án theo phạm vi
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetProjectCardDto công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }

    [HttpPost, Route("get-all-project-card-counts")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetProjectCardCounts(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetProjectCardCounts(request, XemToanBoDuAn(HttpContext) ? null : PhamViCuaToiIds());   // 10/12: số đếm tab theo phạm vi (khớp get-all-project-card-dto)
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetProjectCardDto công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }



    [HttpPost, Route("get-board-time-line")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetBoardTimeline(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var chanPV = ChanNgoaiPhamVi(request.Id); if (chanPV != null) return chanPV;   // 10/12: IDOR timeline dự án
            var result = _service.GetBoardTimeline(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetBoardTimeline công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    #endregion


    #region GetTimelineGroupNgay
    [HttpPost, Route("get-time-line-group-ngay")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTimelineGroupNgay(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var chanPV = ChanNgoaiPhamVi(request.DuAnId); if (chanPV != null) return chanPV;   // 10/12: IDOR timeline nhóm ngày (SP lọc đúng một dự án)
            var result = _service.GetTimelineGroupNgay(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetTimelineGroupNgay công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    #endregion


    #region GetTimelineGroupNgayDetail
    [HttpPost, Route("get-time-line-group-ngay-detail")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTimelineGroupNgayDetail(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var chanPV = ChanNgoaiPhamVi(request.DuAnId); if (chanPV != null) return chanPV;   // 10/12: IDOR chi tiết timeline nhóm ngày
            var result = _service.GetTimelineGroupNgayDetail(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetTimelineGroupNgay công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    #endregion
    #region GetTimelineGroupNgayAllDetail
    [HttpPost, Route("get-time-line-group-ngay-all-detail")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTimelineGroupNgayAllDetail(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetTimelineGroupNgayAllDetail(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetTimelineGroupNgayAllDetail công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    #endregion


    #region GetCongViecStatusOptionsDuAn



    [HttpPost, Route("get-cong-viec-status-options-du-an")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetCongViecStatusOptionsDuAn(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetCongViecStatusOptionsDuAn(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetCongViecStatusOptionsDuAn công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }


    [HttpPost, Route("get-cong-viec-status-options-du-an-list-cong-viec")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetCongViecStatusOptionsDuAnListCongViec(PostTrangThaiCongViecGetListPagingRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }

            var result = _service.GetCongViecStatusOptionsDuAnListCongViec(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception e)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get GetCongViecStatusOptionsDuAnListCongViec công việc"), e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
    #endregion


    #region GetListLapKeHoach
    [HttpPost, Route("get-list-lap-ke-hoach")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetListLapKeHoach(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetListLapKeHoach(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-all-nam-du-an")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllNamDuAn(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAllNamDuAn();
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllNamDuAn"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-all-nguoi-chu-tri")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAllNguoiChuTri(GetAllRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetAllNguoiChuTri();
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllNamDuAn"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion
    #region GetLisUserThamGiaDuAn

    [HttpPost, Route("get-list-user-tham-gia-du-an")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetLisUserThamGiaDuAn(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetLisUserThamGiaDuAn(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllNamDuAn"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion



    #region DuAnTrackingPage
    /// <summary>
    /// GetProjectInfoAsync
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    [HttpPost, Route("get-project-info-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetProjectInfoAsync(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var chanPV = ChanNgoaiPhamVi(request.Id); if (chanPV != null) return chanPV;   // 09/12 tối: IDOR (trước NONE, ai đăng nhập cũng đọc)
            var result = _service.GetProjectInfoAsync(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                if (!CanViewProjectContract(HttpContext)) AnHopDongInfo(result.Data);   // 09/12 tối
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetProjectInfoAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    /// <summary>
    /// GetSummaryAsync
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    [HttpPost, Route("get-summary-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetSummaryAsync(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var chanPV = ChanNgoaiPhamVi(request.Id); if (chanPV != null) return chanPV;   // 09/12 tối: IDOR (trước NONE, ai đăng nhập cũng đọc)
            var result = _service.GetSummaryAsync(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetSummaryAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    /// <summary>
    /// GetStageKpisAsync
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    [HttpPost, Route("get-stage-Kpis-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetStageKpisAsync(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var chanPV = ChanNgoaiPhamVi(request.Id); if (chanPV != null) return chanPV;   // 09/12 tối: IDOR (trước NONE, ai đăng nhập cũng đọc)
            var result = _service.GetStageKpisAsync(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetSummaryAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    /// <summary>
    /// GetTaskListAsync
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    [HttpPost, Route("get-task-list-async")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult GetTaskListAsync(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetTaskListAsync(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTaskListAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    /// <summary>
    /// GetTaskDetailsAsync
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    [HttpPost, Route("get-task-details-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTaskDetailsAsync(GetListQuanLyDuAnRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetTaskDetailsAsync(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetTaskDetailsAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    /// <summary>
    /// GetDashboardAsync
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    [HttpPost, Route("get-dashboard-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetDashboardAsync(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var chanPV = ChanNgoaiPhamVi(request.Id); if (chanPV != null) return chanPV;   // 09/12 tối: IDOR (trước NONE, ai đăng nhập cũng đọc)
            var result = _service.GetDashboardAsync(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                if (!CanViewProjectContract(HttpContext)) AnHopDongInfo(result.Data?.Project);   // 09/12 tối
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDashboardAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }



    [HttpPost, Route("get-analytics-dashboard-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetAnalyticsDashboardAsync(GetByIdRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var chanPV = ChanNgoaiPhamVi(request.Id); if (chanPV != null) return chanPV;   // 09/12 tối: IDOR (trước NONE, ai đăng nhập cũng đọc)
            var result = _service.GetAnalyticsDashboardAsync(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAnalyticsDashboardAsync"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion



    #region  Dashboard du an
    // Tổng quan điều hành: xem được Dashboard dự án hoặc dự án; tiền cần thêm quyền tài chính
    // Số liệu chung toàn công ty: nhớ 90 giây theo tham số, nhiều người mở cùng lúc chờ chung một lần tính; moi=true thì tính lại
    private MODELS.BaseResponse<T> DieuHanh<T>(string ten, Func<MODELS.BaseResponse<T>> goi, Action<T>? giauTien = null)
    {
        var (quyen, _) = QuyenCuaToi();
        if (!quyen.Contains("dashboardduancontroller") && !quyen.Contains("thongkeduancontroller") && !quyen.Contains("quanlyduancontroller") && !quyen.Contains("theodoiduancontroller")) return new MODELS.BaseResponse<T> { Error = true, Message = "Bạn chưa được cấp quyền xem tổng quan dự án." };
        var nho = System.Runtime.Caching.MemoryCache.Default; var khoa = "dieuhanh:" + ten; if (Request.Query["moi"] == "1") nho.Remove(khoa);
        var moi = new Lazy<MODELS.BaseResponse<T>>(goi); var lay = nho.AddOrGetExisting(khoa, moi, DateTimeOffset.Now.AddSeconds(90)) as Lazy<MODELS.BaseResponse<T>> ?? moi;
        MODELS.BaseResponse<T> kq; try { kq = lay.Value; } catch { nho.Remove(khoa); throw; }
        if (kq.Error) { nho.Remove(khoa); return kq; }
        if (kq.Data == null || giauTien == null || CanViewProjectContract(HttpContext) || quyen.Contains("dashboardtaichinhcontroller") || (quyen.Contains("quanlythucontroller") && quyen.Contains("quanlychicontroller"))) return kq;
        // Bản đang nhớ dùng chung nên chỉ bỏ tiền ở bản sao
        var rieng = Newtonsoft.Json.JsonConvert.DeserializeObject<T>(Newtonsoft.Json.JsonConvert.SerializeObject(kq.Data))!; giauTien(rieng);
        return new MODELS.BaseResponse<T> { Data = rieng };
    }
    private static string KhoaKy(DateTime? a, DateTime? b, int top = 0) => a?.ToString("yyyyMMdd") + "-" + b?.ToString("yyyyMMdd") + "-" + top;

    [HttpPost, Route("get-overview-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetOverviewAsync(DateTime? tuNgay, DateTime? denNgay) => Tra("GetOverviewAsync", () => DieuHanh("GetOverviewAsync" + KhoaKy(tuNgay, denNgay), () => _service.GetOverviewAsync(tuNgay, denNgay), x => x.TongThu = x.TongChi = x.LoiNhuanTamTinh = 0));

    [HttpPost, Route("get-projects-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetProjectsAsync(DateTime? tuNgay, DateTime? denNgay, int top = 20) => Tra("GetProjectsAsync", () => DieuHanh("GetProjectsAsync" + KhoaKy(tuNgay, denNgay, top), () => _service.GetProjectsAsync(tuNgay, denNgay, top), ds => ds.ForEach(x => x.TongThu = x.TongChi = x.LoiNhuanTamTinh = 0)));

    [HttpPost, Route("get-stages-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetStagesAsync(DateTime? tuNgay, DateTime? denNgay) => Tra("GetStagesAsync", () => DieuHanh("GetStagesAsync" + KhoaKy(tuNgay, denNgay), () => _service.GetStagesAsync(tuNgay, denNgay)));

    [HttpPost, Route("get-members-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetMembersAsync(DateTime? tuNgay, DateTime? denNgay, int top = 50) => Tra("GetMembersAsync", () => DieuHanh("GetMembersAsync" + KhoaKy(tuNgay, denNgay, top), () => _service.GetMembersAsync(tuNgay, denNgay, top)));

    [HttpPost, Route("get-risks-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetRisksAsync(int top = 20) => Tra("GetRisksAsync", () => DieuHanh("GetRisksAsync" + KhoaKy(null, null, top), () => _service.GetRisksAsync(top)));

    [HttpPost, Route("get-trends-async")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetTrendsAsync(DateTime? tuNgay, DateTime? denNgay) => Tra("GetTrendsAsync", () => DieuHanh("GetTrendsAsync" + KhoaKy(tuNgay, denNgay), () => _service.GetTrendsAsync(tuNgay, denNgay)));
    #endregion

    #region ext
    [HttpPost, Route("get-getext")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetExt(ProjectExtraOpenRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetExt(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetExt"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-saveext")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult SaveExt(ProjectExtraSaveRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.SaveExt(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveExt"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-deleteext")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult DeleteExt(ProjectExtraOpenRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.DeleteExt(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteExt"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("get-verext")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult VerifyProjectExtraKey(ProjectExtraVerifyRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.VerifyProjectExtraKey(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi VerifyProjectExtraKey"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion

    #region dashboard
    [HttpPost, Route("get-dashboard-nhansu")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult GetDashboardNhanSu(GetProjectWorkforceDashboardRequest request)
    {
        try
        {
            if (!ModelState.IsValid)
            {
                throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
            }
            var result = _service.GetDashboardNhanSu(request);
            if (result.Error)
            {
                throw new Exception(result.Message);
            }
            else
            {
                return Ok(new ApiOkResponse(result.Data));
            }
        }
        catch (Exception ex)
        {
            //SysLog
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDashboardNhanSu"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
    #endregion
}
