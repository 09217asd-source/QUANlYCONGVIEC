using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.DANHMUC.DANHMUCCHUNG;
using System.Linq;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace BE.Controllers.DANHMUC
{
    // 12/12/2026 — api/danhmucchung/{dm|ds|chon|luu|xoa|phuchoi|ngung|ls|nhap}: bộ máy danh mục chung trong «Danh mục dùng chung».
    // Thân JSON { Ma: 'loaiphep', ... } → dbo.sp_DM_Chung. Ma = tên controller của danh mục (không quyền mới):
    // ds/ls = Xem; lưu = Thêm (mới) / Cập nhật (sửa); xoá = Xoá; phục hồi = Xoá hoặc Cập nhật; ngừng/dùng lại = Cập nhật;
    // chon (ô chọn danh mục khác trong form) = Xem danh mục đó hoặc Xem danh mục đang mở (Nguon).
    [Route("api/[controller]")]
    [ApiController]
    public class DanhMucChungController : BaseController<DanhMucChungController>
    {
        private readonly IDanhMucChungService _service;
        public DanhMucChungController(IDanhMucChungService service) { _service = service; }

        // đợt 6: danh mục hệ thống không có controller riêng → xét quyền theo màn nghiệp vụ dùng nó (phải khớp FE DanhMucDungChungController.QUYEN_THEO)
        public static readonly System.Collections.Generic.Dictionary<string, string> QUYEN_THEO = new(System.StringComparer.OrdinalIgnoreCase)
        {
            ["trinhdochuyenmon"] = "thongtinnhansu", ["tinhtranghonnhan"] = "thongtinnhansu", ["quanlynhanuoc"] = "thongtinnhansu",
            // đợt 7
            ["kynang"] = "thongtinnhansu", ["loaivanban"] = "quanlyvanban", ["loaixuly"] = "taisancanxuly",
            ["giaidoancohoi"] = "quanlyduan_cohoi", ["tygia"] = "quanlychi", ["nguonchi"] = "quanlychi",
            // đợt 8: ngạch lương + ngày nghỉ lễ theo Cấu hình lương; trạng thái hệ thống (chỉ sửa) theo Danh mục dùng chung (mặc định chỉ admin)
            ["ngachluong"] = "payrollconfig", ["ngaynghile"] = "payrollconfig",
            ["douutienyeucau"] = "danhmucdungchung", ["tinhtrangyeucau"] = "danhmucdungchung", ["loailuanchuyen"] = "danhmucdungchung",
            // đợt 9: vai trò dự án theo Quản lý dự án; chính sách ngày công theo Cấu hình lương; trạng thái hệ thống (chỉ sửa tên) theo Danh mục dùng chung
            ["duanvaitro"] = "quanlyduan", ["chinhsachngaycong"] = "payrollconfig",
            ["trangthaiduan"] = "danhmucdungchung", ["trangthaicongviec"] = "danhmucdungchung", ["loaiphieutaichinh"] = "danhmucdungchung",
            ["vaitroduyetphieu"] = "danhmucdungchung", ["loaichungtu"] = "danhmucdungchung",
            // đợt 10: mức lương cơ sở theo Cấu hình lương (màn riêng /MucLuongCoSo giữ nguyên)
            ["mucluongcoso"] = "payrollconfig",
            // 13/12 quản trị chi phí Đợt 3: lý do vượt giờ dự án theo «Kế toán · Định mức chi phí dự án»
            ["lydovuotgio"] = "ketoan_dinhmucchiphi"
        };
        private static string Quyen(string ma) => QUYEN_THEO.TryGetValue(ma, out var q) ? q : ma;

        private static string Doc(JsonElement j, string ten) =>
            j.ValueKind == JsonValueKind.Object && j.TryGetProperty(ten, out var v) && v.ValueKind == JsonValueKind.String ? (v.GetString() ?? "").Trim().ToLowerInvariant() : "";

        [HttpPost, Route("{lenh}")]
        [AttributePermission(Action = ActionType.NONE)]   // quyền kiểm bên trong theo danh mục
        public IActionResult Chay(string lenh, [FromBody] JsonElement thamSo)
        {
            try
            {
                lenh = (lenh ?? "").Trim().ToLowerInvariant();
                if (lenh != "dm")
                {
                    var ma = Doc(thamSo, "Ma");
                    if (!Regex.IsMatch(ma, "^[a-z0-9]{2,50}$")) return Ok(new ApiResponse(false, 400, "Danh mục không hợp lệ."));
                    var moi = lenh == "luu" && !(thamSo.TryGetProperty("Id", out var id) && id.ValueKind == JsonValueKind.String && !string.IsNullOrWhiteSpace(id.GetString()));
                    var can = lenh switch
                    {
                        "ds" or "ls" or "chon" => new[] { ActionType.XEM },
                        "luu" => new[] { moi ? ActionType.THEMMOI : ActionType.CAPNHAT },
                        "xoa" => new[] { ActionType.XOA },
                        "phuchoi" => new[] { ActionType.XOA, ActionType.CAPNHAT },
                        "ngung" => new[] { ActionType.CAPNHAT },
                        "nhap" => new[] { ActionType.XEM },   // đợt 10: kiểm Thêm / Sửa theo từng dòng bên dưới
                        _ => null
                    };
                    if (can == null) return Ok(new ApiResponse(false, 400, "Chức năng không hợp lệ."));
                    var duoc = AttributePermission.CoQuyen(HttpContext, Quyen(ma), can);
                    if (duoc && lenh == "nhap")   // đợt 10: Nhập Excel / Sửa hàng loạt — dòng mới cần quyền Thêm, dòng có Id cần quyền Sửa
                    {
                        bool coMoi = false, coSua = false;
                        if (thamSo.TryGetProperty("Dong", out var ds) && ds.ValueKind == JsonValueKind.Array)
                            foreach (var d in ds.EnumerateArray())
                            {
                                var laSua = d.ValueKind == JsonValueKind.Object && d.TryGetProperty("Id", out var did)
                                            && ((did.ValueKind == JsonValueKind.String && !string.IsNullOrWhiteSpace(did.GetString())) || did.ValueKind == JsonValueKind.Number);
                                if (laSua) coSua = true; else coMoi = true;
                            }
                        duoc = (!coMoi || AttributePermission.CoQuyen(HttpContext, Quyen(ma), new[] { ActionType.THEMMOI }))
                            && (!coSua || AttributePermission.CoQuyen(HttpContext, Quyen(ma), new[] { ActionType.CAPNHAT }));
                    }
                    if (!duoc && lenh == "chon")
                    {
                        var nguon = Doc(thamSo, "Nguon");
                        duoc = Regex.IsMatch(nguon, "^[a-z0-9]{2,50}$") && AttributePermission.CoQuyen(HttpContext, Quyen(nguon), ActionType.XEM);
                    }
                    if (!duoc) return Ok(new ApiResponse(false, 403, "Bạn chưa có quyền thực hiện chức năng này."));
                }
                var kq = _service.Chay(lenh, thamSo.ValueKind == JsonValueKind.Object ? thamSo.GetRawText() : "{}");
                if (kq.Error) return Ok(new ApiResponse(false, 400, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
    }
}
