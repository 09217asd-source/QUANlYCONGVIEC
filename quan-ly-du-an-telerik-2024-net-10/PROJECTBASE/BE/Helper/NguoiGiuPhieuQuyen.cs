using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using Newtonsoft.Json.Linq;
using System.Data;

namespace BE.Helper
{
    /// <summary>
    /// 14/12/2026 — chủ dự án «Làm B»: luồng duyệt 4 bước Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán — người ĐANG GIỮ phiếu
    /// (được quy trình giao: NguoiXacNhanId) hoặc người được người đó uỷ quyền duyệt (dbo.fn_TC_UyQuyenDuyet) duyệt / trả lại được
    /// mà không cần quyền Duyệt màn. Ai được duyệt do «Quy trình xử lý phiếu tài chính» (admin cấu hình) quyết định.
    /// Ngoại lệ hẹp: chỉ 2 lệnh duyệt (xet-duyet, tc-duyet-nhanh) của 3 màn, mọi Id phải là phiếu chưa duyệt người gọi đang giữ;
    /// hạn chế riêng («qr:») vẫn thắng vì AttributePermission đã chặn trước. Service vẫn kiểm lại người giữ phiếu.
    /// </summary>
    public static class NguoiGiuPhieuQuyen
    {
        private static readonly Dictionary<string, string> _man = new(StringComparer.OrdinalIgnoreCase)
        {
            ["quanlytamung"] = "TU", ["quanlythanhtoantamung"] = "TT", ["quanlydenghithanhtoan"] = "DN",
        };
        private static readonly HashSet<string> _lenh = new(StringComparer.OrdinalIgnoreCase) { "xetduyet", "duyet", "tcduyetnhanh" };

        public static bool ChoPhep(ActionExecutingContext context, ActionType action, string controllerName, string actionName)
        {
            try
            {
                if (action != ActionType.DUYET || !_man.TryGetValue(controllerName, out var loai) || !_lenh.Contains(actionName)) return false;
                var nguoi = context.HttpContext.User.Identity?.Name;
                if (string.IsNullOrWhiteSpace(nguoi)) return false;
                var ids = new HashSet<Guid>();
                foreach (var kv in context.ActionArguments)
                {
                    var v = kv.Value;
                    JObject? o = v switch
                    {
                        null or string => null,
                        System.Text.Json.JsonElement e => e.ValueKind == System.Text.Json.JsonValueKind.Object ? JObject.Parse(e.GetRawText()) : null,
                        _ when v.GetType().IsPrimitive || v is DateTime || v is Guid => null,
                        _ => JToken.FromObject(v) as JObject
                    };
                    if (o == null) continue;
                    if (Guid.TryParse(o.GetValue("Id", StringComparison.OrdinalIgnoreCase)?.ToString(), out var g) && g != Guid.Empty) ids.Add(g);
                    if (o.GetValue("Ids", StringComparison.OrdinalIgnoreCase) is JArray arr)
                        foreach (var x in arr) { if (!Guid.TryParse(x?.ToString(), out var gx) || gx == Guid.Empty) return false; ids.Add(gx); }
                }
                if (ids.Count == 0 || ids.Count > 500) return false;

                var http = context.HttpContext;
                var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
                var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                // đếm phiếu KHÔNG đạt (không có / đã duyệt / không phải người giữ và không được uỷ quyền) — phải bằng 0
                using var cmd = new SqlCommand(@"
DECLARE @toi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
SELECT COUNT(*) FROM OPENJSON(@ids) j
LEFT JOIN dbo.vw_TC_PhieuDuyet v ON v.Loai = @l AND v.Id = TRY_CAST(j.value AS UNIQUEIDENTIFIER) AND v.isDeleted = 0 AND v.IsDuyet = 0 AND v.Level > 0
WHERE @toi IS NULL OR v.Id IS NULL
   OR NOT (v.NguoiXacNhanId = @toi OR EXISTS (SELECT 1 FROM dbo.fn_TC_UyQuyenDuyet(v.NguoiXacNhanId, v.Loai) uq WHERE uq.UserId = @toi));", cn) { CommandTimeout = 30 };
                cmd.Parameters.Add("@u", SqlDbType.NVarChar, 256).Value = nguoi;
                cmd.Parameters.Add("@l", SqlDbType.Char, 2).Value = loai;
                cmd.Parameters.Add("@ids", SqlDbType.NVarChar, -1).Value = Newtonsoft.Json.JsonConvert.SerializeObject(ids.Select(x => x.ToString()));
                return Convert.ToInt32(cmd.ExecuteScalar() ?? 1) == 0;
            }
            catch { return false; }
        }
    }
}
