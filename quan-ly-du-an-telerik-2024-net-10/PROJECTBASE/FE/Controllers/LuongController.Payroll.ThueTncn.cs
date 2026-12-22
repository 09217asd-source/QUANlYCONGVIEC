using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace FE.Controllers
{
    // ===== CỔNG JSON CỦA LƯƠNG — proxy tới BE api/thuetncn/{thao-tác}: Thuế TNCN (30/11/2026) + chuyển khoản ck-* (01/12/2026, màn Chi lương) =====
    // Màn: ~/Views/QuanLyNhanSu/Payroll/ThueTNCN.cshtml (cũng nhúng trong phân hệ Kế toán: /KeToan/ThueTNCN, sbph=ketoan → quyền phân hệ).
    // Quyền: đọc cần Xem; tính / sửa dòng / người phụ thuộc / cách tính cần Thêm hoặc Cập nhật; chốt, mở chốt cần Cập nhật hoặc Duyệt; xóa cần Xóa.
    public partial class LuongController
    {
        private static readonly HashSet<string> TNCN_DOC = new(StringComparer.OrdinalIgnoreCase) { "th-ds", "pl-ds", "tep-ds", "tv-ds", "tu-md", "ld-ds", "ld", "tbl-gd", "sl-chitra-ds", "ns-taikhoan-ds", "qt-them-goiy", "qt-ns", "tbl-dn-goiy", "sl-ghilk-ds", "nk-luong", "ns-luong-ds", "tlbh-ds", "tbl-ls", "du-lieu", "npt-danh-sach", "to-khai", "quyet-toan", "ck-danh-sach", "ck-lo", "bl-tonghop", "bt-ds", "bl-chiphi", "tong-thu-nhap", "sl-dc-ds", "sl-chedo", "ns-vet", "gc-dc-ds", "gc-dc-ls", "gc-dc-ct", "xl-thangbac", "ns-donvi", "tbl-pb", "qt-thamnien", "tbl-cv", "gc-tk", "ns-dot", "sl-dc-ls", "lk-ds", "ns-chitra", "bd-thang", "ns-taingay", "cpda-ds", "cs-ds", "tt-ds", "ot-ds", "tncn-donvi", "ns-dem-donvi" };
        private static readonly HashSet<string> TNCN_SUA = new(StringComparer.OrdinalIgnoreCase) { "th", "pl", "tep", "tv", "tinh", "sua-dong", "npt-luu", "doi-tuong-luu", "ck-luu", "sl-dc-luu", "sl-dc-phuchoi", "sl-chedo-luu", "gc-dc-luu", "mlcs-luu", "tbl-luu", "tbl-ad", "tbl-ph", "sl-ghibl", "qt-luongcb", "sl-chitra", "bt", "qt-dongbo", "ns-taikhoan", "qt-them", "tbl-dn", "sl-ghilk", "ns-luong", "tlbh", "tbl-gd-luu", "qt-nhap", "qt-chucvu", "tbl-cv-luu", "ns-dot-luu", "ns-chitra-luu", "cpda", "cs", "tt" };
        private static readonly HashSet<string> TNCN_CHOT = new(StringComparer.OrdinalIgnoreCase) { "chot", "mo-chot" };
        private static readonly HashSet<string> TNCN_XOA = new(StringComparer.OrdinalIgnoreCase) { "npt-xoa", "ck-xoa" };

        private static readonly HashSet<string> TL_TRUONGPHONG = new(StringComparer.OrdinalIgnoreCase) { "bl-tonghop", "ld-ds", "sl-chitra-ds", "tlbh-ds", "ns-donvi" };
        [HttpPost]
        public async Task<IActionResult> TncnApi(string id)
        {
            try
            {
                var q = QuyenDuLieuLuong() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
                // [02/12] «Lương của tôi»: mọi tài khoản đăng nhập; SP chỉ trả dữ liệu của chính tài khoản (lấy từ phiên phía máy chủ)
                if (string.Equals(id, "pl-toi", StringComparison.OrdinalIgnoreCase) || string.Equals(id, "pl-donvi", StringComparison.OrdinalIgnoreCase)) { if (string.IsNullOrEmpty(GetUserName())) throw new Exception("Chưa đăng nhập."); }
                // 11/12/2026 «Mô tả smartbee» 3.3.2: «tn-phamvi» (thẩm quyền xem của chính mình) mọi tài khoản; «tong-thu-nhap», «ot-ds» không có quyền màn lương
                // → để BE xét Trưởng phòng (phòng ban mình quản lý) / Ban Giám đốc (toàn công ty) — BE/Helper/ThuNhapPhamVi.cs
                else if (string.Equals(id, "tn-phamvi", StringComparison.OrdinalIgnoreCase) || (!q.IsXem && (string.Equals(id, "tong-thu-nhap", StringComparison.OrdinalIgnoreCase) || string.Equals(id, "ot-ds", StringComparison.OrdinalIgnoreCase)
                    // 13/12/2026 Tiền lương cho Trưởng phòng (chỉ đọc, phòng mình) — BE ThuNhapPhamVi.PhongTienLuong lọc theo phòng / từ chối
                    || TL_TRUONGPHONG.Contains(id ?? ""))))
                { if (string.IsNullOrEmpty(GetUserName())) throw new Exception("Chưa đăng nhập."); }
                else if (TNCN_DOC.Contains(id ?? "")) { if (!q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem thuế TNCN."); }
                else if (TNCN_SUA.Contains(id ?? "")) { if (!(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn chưa được cấp quyền cập nhật thuế TNCN."); }
                else if (TNCN_CHOT.Contains(id ?? "")) { if (!(q.IsCapNhat || q.IsDuyet)) throw new Exception("Bạn chưa được cấp quyền chốt thuế TNCN."); }
                else if (TNCN_XOA.Contains(id ?? "")) { if (!q.IsXoa) throw new Exception("Bạn chưa được cấp quyền xóa."); }
                else throw new Exception("Chức năng không hợp lệ.");

                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                // PostAPI gửi bằng System.Text.Json → chuyển nguyên JsonElement (JObject của Newtonsoft sẽ bị tuần tự hóa sai)
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                ResponseData r = this.PostAPI(URL_API.THUETNCN + id!.ToLowerInvariant(), thamSo);
                if (!r.Status) return Json(new { IsSuccess = false, Message = r.Message });
                return Content(JsonConvert.SerializeObject(new
                {
                    IsSuccess = true,
                    Quyen = new { q.IsThem, q.IsCapNhat, q.IsXoa, q.IsDuyet },
                    Data = r.Data == null ? null : Newtonsoft.Json.Linq.JToken.Parse(r.Data.ToString()!)
                }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
