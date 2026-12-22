using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.QUANLYNHANSU.THUETNCN;
using System.Text.Json;

namespace BE.Controllers.QUANLYNHANSU
{
    // api/thuetncn/{thaoTac} — Thuế TNCN đầy đủ (người phụ thuộc, tính/chốt theo kỳ, tờ khai 05/KK, quyết toán năm). 30/11/2026.
    // Thao tác hợp lệ: du-lieu, tinh, sua-dong, chot, mo-chot, npt-danh-sach, npt-luu, npt-xoa, doi-tuong-luu, to-khai, quyet-toan;
    // chuyển khoản lương theo mẫu ngân hàng: ck-danh-sach, ck-luu, ck-lo, ck-xoa (01/12/2026).
    // Quyền đọc/ghi kiểm ở FE (PayrollController.TncnApi theo quyền màn Lương / phân hệ Kế toán), giống các API ADO khác (thutruoc, doisoat).
    [Route("api/thuetncn")]
    [ApiController]
    public class ThueTncnController : BaseController<ThueTncnController>
    {
        private readonly IThueTncnService _svc;
        public ThueTncnController(IThueTncnService svc) { _svc = svc; }

        // 10/12/2026: trước chỉ FE (PayrollController.TncnApi) kiểm quyền, BE để NONE → ai đăng nhập cũng gọi thẳng api/thuetncn/* đọc / sửa
        // Sổ lương, phiếu lương, chuyển khoản lương… Nay BE kiểm Y HỆT bảng phân loại của FE, quyền = màn lương sẵn có hoặc màn Kế toán
        // (FE trong phân hệ Kế toán xét quyền Kế toán). «pl-toi» (Lương của tôi) chỉ cần đăng nhập — SP tự lọc theo chính tài khoản.
        // Thao tác mới chưa phân loại → từ chối (thêm vào đúng nhóm ở đây VÀ ở FE).
        private static readonly HashSet<string> TNCN_DOC = new(StringComparer.OrdinalIgnoreCase) { "th-ds", "pl-ds", "tep-ds", "tv-ds", "tu-md", "ld-ds", "ld", "tbl-gd", "sl-chitra-ds", "ns-taikhoan-ds", "qt-them-goiy", "qt-ns", "tbl-dn-goiy", "sl-ghilk-ds", "nk-luong", "ns-luong-ds", "tlbh-ds", "tbl-ls", "du-lieu", "npt-danh-sach", "to-khai", "quyet-toan", "ck-danh-sach", "ck-lo", "bl-tonghop", "bt-ds", "bl-chiphi", "tong-thu-nhap", "sl-dc-ds", "sl-chedo", "ns-vet", "gc-dc-ds", "gc-dc-ls", "gc-dc-ct", "xl-thangbac", "ns-donvi", "tbl-pb", "qt-thamnien", "tbl-cv", "gc-tk", "ns-dot", "sl-dc-ls", "lk-ds", "ns-chitra", "bd-thang", "ns-taingay", "cpda-ds", "cs-ds", "tt-ds", "ot-ds", "tncn-donvi", "ns-dem-donvi" };
        private static readonly HashSet<string> TNCN_SUA = new(StringComparer.OrdinalIgnoreCase) { "th", "pl", "tep", "tv", "tinh", "sua-dong", "npt-luu", "doi-tuong-luu", "ck-luu", "sl-dc-luu", "sl-dc-phuchoi", "sl-chedo-luu", "gc-dc-luu", "mlcs-luu", "tbl-luu", "tbl-ad", "tbl-ph", "sl-ghibl", "qt-luongcb", "sl-chitra", "bt", "qt-dongbo", "ns-taikhoan", "qt-them", "tbl-dn", "sl-ghilk", "ns-luong", "tlbh", "tbl-gd-luu", "qt-nhap", "qt-chucvu", "tbl-cv-luu", "ns-dot-luu", "ns-chitra-luu", "cpda", "cs", "tt" };
        private static readonly HashSet<string> TNCN_CHOT = new(StringComparer.OrdinalIgnoreCase) { "chot", "mo-chot" };
        private static readonly HashSet<string> TNCN_XOA = new(StringComparer.OrdinalIgnoreCase) { "npt-xoa", "ck-xoa" };
        private static readonly HashSet<string> MAN_QUYEN = new(StringComparer.OrdinalIgnoreCase) { "payrollcontroller", "hesoluongcontroller", "luong_tongthunhapcontroller",
            "payrollconfigcontroller", "payrollallowancecontroller", "pccomtruacontroller", "pckhaccontroller", "pcxangxecontroller", "nguoiduyetluongcontroller", "ketoancontroller" };

        private void KiemTraQuyen(string thaoTac, JsonElement thamSo = default)
        {
            if (CoQuyenLuong(thaoTac)) return;
            // 11/12/2026 3.3.2 Thu nhập: Trưởng phòng (phòng ban mình quản lý) / Ban Giám đốc (toàn công ty) đọc tổng hợp thu nhập không cần quyền màn lương
            if (ThuNhapPhamVi.DuocDoc(HttpContext, thaoTac, thamSo, out var lyDo)) return;
            throw new System.Exception(ThuNhapPhamVi.LENH.Contains(thaoTac ?? "") ? lyDo : "Bạn không có quyền với dữ liệu lương / thuế TNCN này.");
        }

        private bool CoQuyenLuong(string thaoTac)
        {
            if (string.IsNullOrEmpty(User?.Identity?.Name)) throw new System.Exception("Chưa đăng nhập.");
            if (string.Equals(thaoTac, "pl-toi", System.StringComparison.OrdinalIgnoreCase)) return true;
            if (string.Equals(thaoTac, "pl-donvi", System.StringComparison.OrdinalIgnoreCase)) return true;   // 12/12 B4: lương của tôi theo đơn vị — SP tự lấy chính tài khoản
            System.Func<MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen, bool> dk;
            if (TNCN_DOC.Contains(thaoTac)) dk = x => x.IsXem;
            else if (TNCN_SUA.Contains(thaoTac)) dk = x => x.IsThem || x.IsCapNhat;
            else if (TNCN_CHOT.Contains(thaoTac)) dk = x => x.IsCapNhat || x.IsDuyet;
            else if (TNCN_XOA.Contains(thaoTac)) dk = x => x.IsXoa;
            else throw new System.Exception("Thao tác chưa được phân quyền.");
            var claim = User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
            if (System.Guid.TryParse(claim, out var userId))
            {
                var tk = HttpContext.RequestServices.GetService(typeof(REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService)) as REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService;
                var quyen = tk?.GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
                if (quyen != null && !quyen.Error && quyen.Data != null && quyen.Data.Any(x => MAN_QUYEN.Contains(x.ControllerName ?? "") && dk(x))) return true;
            }
            return false;
        }

        /// <summary>13/12/2026: giữ «Dong» của nhân sự thuộc phòng (theo NhanSuId); dòng không có NhanSuId bị bỏ. Các trường khác (Nam, Thang) giữ nguyên.</summary>
        private static object LocBangLuongTheoPhong(object data, System.Collections.Generic.HashSet<System.Guid> nhanSu)
        {
            var goc = data is JsonElement je ? je : System.Text.Json.JsonSerializer.SerializeToElement(data);
            if (goc.ValueKind != JsonValueKind.Object) return new { Dong = System.Array.Empty<object>() };
            var ra = new System.Collections.Generic.Dictionary<string, object>();
            foreach (var pr in goc.EnumerateObject())
            {
                if (pr.NameEquals("Dong") && pr.Value.ValueKind == JsonValueKind.Array)
                    ra["Dong"] = pr.Value.EnumerateArray().Where(d => d.ValueKind == JsonValueKind.Object && d.TryGetProperty("NhanSuId", out var n)
                        && n.ValueKind == JsonValueKind.String && System.Guid.TryParse(n.GetString(), out var g) && nhanSu.Contains(g)).ToList();
                else ra[pr.Name] = pr.Value;
            }
            if (!ra.ContainsKey("Dong")) ra["Dong"] = System.Array.Empty<object>();
            return System.Text.Json.JsonSerializer.SerializeToElement(ra);
        }

        [HttpPost, Route("{thaoTac}")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult Goi(string thaoTac, [FromBody] JsonElement thamSo)
        {
            try
            {
                if (string.Equals(thaoTac, "tn-phamvi", System.StringComparison.OrdinalIgnoreCase))
                {   // 11/12/2026 3.3.2: các cách xem màn «Chấm công – Thu nhập» của người gọi (mọi tài khoản đăng nhập; chỉ trả thẩm quyền của chính mình)
                    if (string.IsNullOrEmpty(User?.Identity?.Name)) throw new System.Exception("Chưa đăng nhập.");
                    var pv = ThuNhapPhamVi.Doc(HttpContext);
                    return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.SerializeToElement(new
                    {
                        TaiChinh = CoQuyenLuong("tong-thu-nhap"), BanGiamDoc = pv.BanGiamDoc, TruongPhong = pv.TruongPhong,
                        PhongBan = pv.PhongBan.Select(x => new { Id = x.Id, Ten = x.Ten })
                    })));
                }
                if (!ThueTncnService.HopLe(thaoTac)) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Thao tác không hợp lệ."));
                // 13/12/2026 Tiền lương cho Trưởng phòng (chỉ đọc, phòng mình): không có quyền màn lương → đọc qua ThuNhapPhamVi.PhongTienLuong, lọc dòng theo phòng
                System.Guid? phongTl = null;
                if (!CoQuyenLuong(thaoTac) && ThuNhapPhamVi.LENH_TIENLUONG.Contains(thaoTac))
                {
                    phongTl = ThuNhapPhamVi.PhongTienLuong(HttpContext, thaoTac, thamSo, out var lyDoTl);
                    if (phongTl == null && !ThuNhapPhamVi.DuocDoc(HttpContext, thaoTac, thamSo, out _)) throw new System.Exception(lyDoTl);
                }
                else KiemTraQuyen(thaoTac, thamSo);
                var kq = _svc.Goi(thaoTac, thamSo);
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                if (phongTl.HasValue && phongTl.Value != System.Guid.Empty) return Ok(new ApiOkResponse(LocBangLuongTheoPhong(kq.Data, ThuNhapPhamVi.NhanSuCuaPhong(HttpContext, phongTl.Value))));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("thuetncn/" + thaoTac, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
    }
}
