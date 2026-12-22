using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using Newtonsoft.Json.Linq;
using System.Data;

namespace BE.Helper
{
    /// <summary>
    /// 07/12/2026 — «DỰ ÁN CỦA TÔI»: người được phân công quản lý chấm công dự án (dbo.fn_CL_CHAMNHANH_Quyen, bit 1 xem / bit 2 cập nhật)
    /// mở được popup KẾ HOẠCH CHI PHÍ (dự trù) của CHÍNH dự án đó dù vai trò không có quyền màn Kế hoạch chi phí / Chi phí dự án.
    /// Không quyền mới: chỉ là NGOẠI LỆ HẸP sau khi xét quyền thường thất bại (AttributePermission), áp khi lệnh mang header X-SB-DACT = DuAnId
    /// (FE gắn khi mở popup từ sb-duan-cuatoi.js) và CHỈ cho danh sách thao tác dưới đây. Mọi lệnh phải trỏ đúng dự án trong header:
    /// DuAnId trong thân lệnh = header, Id kế hoạch thuộc dự án đó. Không bao giờ mở XOÁ / DUYỆT; không mở số liệu lương, kế hoạch thu, chép dự án khác.
    /// </summary>
    public static class DaCuaToiQuyen
    {
        public const string HEADER = "X-SB-DACT";
        /// <summary>HttpContext.Items[KHOA] = DuAnId khi lệnh đã được cho qua bằng ngoại lệ này — controller tự kiểm quyền thêm (vd ChiPhiDuAn.QuyenLaiLo) đọc để biết mức «xem chi phí, không lương» của đúng dự án đó.</summary>
        public const string KHOA = "sb_dact_duocqua";

        // cách kiểm phạm vi: DA = DuAnId == header; DAID = Id == header; KH = Id rỗng (lập mới) hoặc kế hoạch của dự án;
        // KHC = Id là kế hoạch của dự án (bắt buộc); KHU = KHC + DuAnId == header; KHS = mọi Ids là kế hoạch của dự án; TU = không cần
        private static readonly Dictionary<string, string> _ds = new(StringComparer.OrdinalIgnoreCase)
        {
            ["kehoachchiphi/getbypost"] = "KH",
            ["kehoachchiphi/getbyid"] = "KHC",
            ["kehoachchiphi/insert"] = "DA",
            ["kehoachchiphi/update"] = "KHU",
            ["kehoachchiphi/guiduyet"] = "KHS",
            ["kehoachchiphi/getcomboboxduanchuacokehoach"] = "TU",
            ["quanlyduan/phuongan"] = "DAID",
            ["chiphiduan/khcpdanhsach"] = "DA",
            ["chiphiduan/khcpnguon"] = "DA",
            // 07/12 (thử BE thật): KHÔNG mở «khcp-nhom-chi-ds» — lệnh lọc theo DanhSach (nhiều dự án, trống = mọi dự án), không theo DuAnId → lộ chi phí dự án khác; «Dự án của tôi» chỉ dùng «ct»
            ["chiphiduan/khcpnhomchict"] = "DA",
            ["chiphiduan/khcpcongviec"] = "DA",
            ["chiphiduan/khcpgoiy"] = "DA",
            ["chiphiduan/khcplienket"] = "DA",
            ["chiphiduan/khcpcanhbao"] = "DA",
            ["chiphiduan/khcpdutruds"] = "DA",
            ["chiphiduan/khcpdutrutinh"] = "DA",
            ["chiphiduan/khcpdutrutim"] = "DA",
            ["chiphiduan/khcpdutrulichsu"] = "DA",
            ["chiphiduan/khcpdutrusosanh"] = "DA",
            ["chiphiduan/khcpdutrutiendo"] = "DA",
            ["chiphiduan/khcpdutruluu"] = "DA",
            ["chiphiduan/khcpdutruphuchoi"] = "DA",
            ["chiphiduan/khcplapnhanhdong"] = "DA",
            ["chiphiduan/khcplapnhanhchamcong"] = "DA",
            ["chiphiduan/khcptamung"] = "DA",
            ["chiphiduan/doichieuchiphi"] = "DA",
            // 07/12: BỐ TRÍ CÔNG VIỆC cho người lao động như «Cấu hình nhân sự dự án» (Phân bổ nhanh sb-phanbo.js → sp_DUAN_PHANBO_CONGVIEC;
            // phục hồi SP tự kiểm LanId thuộc DuAnId). «duan» chỉ là danh sách chọn dự án (tên + số người) — FE lọc về đúng dự án đang mở.
            ["nhansuchinhly/phanboxem/duan"] = "TU",
            ["nhansuchinhly/phanboxem/ds"] = "DA",
            ["nhansuchinhly/phanboxem/ls"] = "DA",
            ["nhansuchinhly/phanboghi/luu"] = "DA",
            ["nhansuchinhly/phanboghi/phuchoi"] = "DA",
            // 07/12 (bịt lỗ hổng api/dexuat-muahang — trước để Action NONE): MUA SẮM của «Dự án của tôi» (/ChamCongNhanVien/DaCuaToiMuaSam, chức năng «ms»).
            // DXC = Id là phiếu của dự án · DXL = DuAnId == header + Id (nếu có) là phiếu của dự án · DXG = DXC + Hanh = «gui». Không mở danh-sach / duyệt / xoá.
            ["dexuatmuahang/danhmuc"] = "TU",
            ["dexuatmuahang/chitiet"] = "DXC",
            ["dexuatmuahang/luu"] = "DXL",
            ["dexuatmuahang/trangthai"] = "DXG",
        };

        // 07/12 (bản 5): CHỨC NĂNG MỞ THÊM theo từng người quản lý (dbo.fn_CL_DACT_ChucNang, '*' = mọi chức năng) — mặc định chỉ việc chính,
        // kế hoạch dự trù cần «kh», bố trí công việc cần «bt», số liệu chi phí cần «kh» hoặc «cp».
        private static string[] CanChucNang(string khoa) =>
            khoa.StartsWith("nhansuchinhly/", StringComparison.OrdinalIgnoreCase) ? new[] { "bt" }
            : khoa.StartsWith("dexuatmuahang/", StringComparison.OrdinalIgnoreCase) ? new[] { "ms" }
            : khoa is "chiphiduan/khcpnhomchids" or "chiphiduan/khcpnhomchict" or "chiphiduan/doichieuchiphi" ? new[] { "kh", "cp" }
            : new[] { "kh" };

        public static bool ChoPhep(ActionExecutingContext context, ActionType action, string controllerName, string actionName)
        {
            try
            {
                if (action is not (ActionType.XEM or ActionType.THEMMOI or ActionType.CAPNHAT)) return false;
                // lệnh cổng (route {lenh}) xét theo từng lệnh: khoá «controller/action/lenh»
                var khoa = controllerName + "/" + actionName;
                if (context.ActionArguments.TryGetValue("lenh", out var lenh) && lenh is string ls && !string.IsNullOrWhiteSpace(ls)) khoa += "/" + ls.Trim().ToLowerInvariant();
                if (!_ds.TryGetValue(khoa, out var cach)) return false;
                if (!Guid.TryParse(context.HttpContext.Request.Headers[HEADER].FirstOrDefault(), out var da) || da == Guid.Empty) return false;
                var nguoi = context.HttpContext.User.Identity?.Name;
                if (string.IsNullOrWhiteSpace(nguoi)) return false;

                // thân lệnh: DTO thường hoặc JsonElement (cổng JSON) — gộp mọi tham số dạng đối tượng
                var j = new JObject();
                foreach (var v in context.ActionArguments.Values)
                {
                    JObject? o = v switch
                    {
                        null or string => null,
                        System.Text.Json.JsonElement e => e.ValueKind == System.Text.Json.JsonValueKind.Object ? JObject.Parse(e.GetRawText()) : null,
                        _ when v.GetType().IsPrimitive || v is Guid || v is DateTime => null,
                        _ => JToken.FromObject(v) as JObject
                    };
                    if (o != null) j.Merge(o);
                }
                Guid? G(string k) => Guid.TryParse(j.GetValue(k, StringComparison.OrdinalIgnoreCase)?.ToString(), out var g) ? g : null;

                var keHoach = new List<Guid>();
                var phieu = new List<Guid>();   // phiếu đề xuất mua hàng phải thuộc dự án (DM_DEXUATMUAHANG.DuAnId)
                switch (cach)
                {
                    case "DA": if (G("DuAnId") != da) return false; break;
                    case "DAID": if (G("Id") != da) return false; break;
                    case "KH": { var id = G("Id"); if (id != null && id != Guid.Empty) keHoach.Add(id.Value); break; }
                    case "KHC": { var id = G("Id"); if (id == null || id == Guid.Empty) return false; keHoach.Add(id.Value); break; }
                    case "KHU": { if (G("DuAnId") != da) return false; var id = G("Id"); if (id != null && id != Guid.Empty) keHoach.Add(id.Value); break; }
                    case "KHS":
                        {
                            var ids = j.GetValue("Ids", StringComparison.OrdinalIgnoreCase) as JArray;
                            if (ids == null || ids.Count == 0) return false;
                            foreach (var x in ids) { if (!Guid.TryParse(x?.ToString(), out var g)) return false; keHoach.Add(g); }
                            break;
                        }
                    case "TU": break;
                    case "DXC": { var id = G("Id"); if (id == null || id == Guid.Empty) return false; phieu.Add(id.Value); break; }
                    case "DXL": { if (G("DuAnId") != da) return false; var id = G("Id"); if (id != null && id != Guid.Empty) phieu.Add(id.Value); break; }
                    case "DXG":
                        {
                            if (!string.Equals(j.GetValue("Hanh", StringComparison.OrdinalIgnoreCase)?.ToString()?.Trim(), "gui", StringComparison.OrdinalIgnoreCase)) return false;
                            var id = G("Id"); if (id == null || id == Guid.Empty) return false; phieu.Add(id.Value); break;
                        }
                    default: return false;
                }

                var enc = context.HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
                var cfg = context.HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("SELECT CAST(ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, @da), 0) AS INT), ISNULL(dbo.fn_CL_DACT_ChucNang(@u, @da), N'')", cn) { CommandTimeout = 30 };
                cmd.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
                cmd.Parameters.Add("@da", SqlDbType.UniqueIdentifier).Value = da;
                int quyen; string cnMo;
                using (var rd = cmd.ExecuteReader())
                {
                    if (!rd.Read()) return false;
                    quyen = rd.IsDBNull(0) ? 0 : rd.GetInt32(0);
                    cnMo = rd.IsDBNull(1) ? "" : rd.GetString(1);
                }
                var canBit = action == ActionType.XEM ? 1 : 2;
                if ((quyen & canBit) == 0) return false;
                if (cnMo != "*" && !CanChucNang(khoa).Any(m => cnMo.Contains("," + m + ",", StringComparison.OrdinalIgnoreCase))) return false;

                foreach (var kh in keHoach.Distinct())
                {
                    using var k = new SqlCommand("SELECT COUNT(*) FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @id AND DuAnId = @da", cn) { CommandTimeout = 30 };
                    k.Parameters.Add("@id", SqlDbType.UniqueIdentifier).Value = kh;
                    k.Parameters.Add("@da", SqlDbType.UniqueIdentifier).Value = da;
                    if (Convert.ToInt32(k.ExecuteScalar() ?? 0) == 0) return false;
                }
                foreach (var p in phieu.Distinct())
                {
                    using var k = new SqlCommand("SELECT COUNT(*) FROM dbo.DM_DEXUATMUAHANG WHERE Id = @id AND DuAnId = @da AND ISNULL(IsDeleted, 0) = 0", cn) { CommandTimeout = 30 };
                    k.Parameters.Add("@id", SqlDbType.UniqueIdentifier).Value = p;
                    k.Parameters.Add("@da", SqlDbType.UniqueIdentifier).Value = da;
                    if (Convert.ToInt32(k.ExecuteScalar() ?? 0) == 0) return false;
                }
                context.HttpContext.Items[KHOA] = da;
                return true;
            }
            catch { return false; }
        }
    }
}
