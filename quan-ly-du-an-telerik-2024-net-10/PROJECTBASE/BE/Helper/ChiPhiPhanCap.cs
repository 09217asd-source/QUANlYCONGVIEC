using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using Newtonsoft.Json.Linq;
using System.Data;

namespace BE.Helper
{
    /// <summary>
    /// 12/12/2026 — PHÂN CẤP QUYỀN THEO DỰ ÁN cho 3 màn chi phí: Kế hoạch chi phí · Chi phí dự án · Ghi nhận chi phí thực tế
    /// (DOCUMENTS/TaiChinh/DeXuat_PhanCap_ChiPhiDuAn_12-12.md, SQL chiphi_phancap_duan_12-12.sql). Không quyền mới ngoài chức năng
    /// «Chi phí dự án · Xem mọi dự án» (SYS_MENU 'chiphiduan_moiduancontroller') — admin bật / tắt ở Phân quyền như mọi chức năng.
    ///  · Có chức năng đó (hoặc ceo / admin, hoặc chức năng đã tắt): xét quyền màn như cũ, mọi dự án.
    ///  · Không có: thao tác vẫn đúng quyền màn admin cấp, nhưng chỉ trên dự án mình CHỦ TRÌ / QUẢN LÝ CHẤM CÔNG đúng dự án
    ///    (dbo.fn_DUAN_CHIPHI_DsCuaToi); không báo cáo toàn công ty. Danh sách tự thu hẹp (SQL lọc theo SESSION_CONTEXT, Chi phí dự án qua QuyenLaiLo).
    ///  NGUYÊN TẮC 12/12: mọi quyền do admin phân công — lớp này không tự cấp / cấm thao tác nào.
    /// Trả true = cho qua, false = chặn, null = không áp dụng (xét tiếp như cũ). SQL chưa chạy → null (giữ hành vi cũ).
    /// </summary>
    public static class ChiPhiPhanCap
    {
        private static readonly HashSet<string> _man = new(StringComparer.OrdinalIgnoreCase) { "kehoachchiphi", "chiphiduan", "ghinhanchiphithucteduan" };

        // lệnh không mang dự án nhưng tự thu hẹp theo phạm vi (SQL lọc / controller lọc) hoặc chỉ trả khung trống (lập mới)
        private static readonly HashSet<string> _tuLoc = new(StringComparer.OrdinalIgnoreCase)
        {
            "kehoachchiphi/getlist", "kehoachchiphi/getbypost", "kehoachchiphi/getcomboboxduanchuacokehoach", "kehoachchiphi/phancap",
            "ghinhanchiphithucteduan/getlist", "ghinhanchiphithucteduan/getbypost",
        };

        // Chi phí dự án: lệnh toàn công ty (không theo một dự án) — chỉ người xem mọi dự án
        private static readonly string[] _congTy = { "dieuhanh", "tctongquan", "tckehoach", "phanbocp", "lailophanbo", "lailohopdong", "lailochiphidinhky",
            "lailotygia", "lailonhachoadon", "lailohoadon", "khcpkhoancauhinh", "chithuongcongkhai" };

        private const string KHOA_MOI = "sb_cppc_moi";
        /// <summary>12/12/2026 — lệnh mang «DuAnId» đã được xác minh thuộc phạm vi (chủ trì / quản lý chấm công) → Chi phí dự án không lọc lại
        /// «chỉ dự án được phân công» ở SQL (cờ đó chỉ hiểu chủ trì + phân công nhân sự, thiếu người quản lý chấm công).</summary>
        public const string KHOA_DA_KIEM = "sb_cppc_duan_dakiem";

        public static bool LaMan(string controller) => _man.Contains((controller ?? "").Replace("controller", "", StringComparison.OrdinalIgnoreCase));

        public static bool? Xet(ActionExecutingContext context, ActionType act, string controller, string action, bool roleDuoc)
        {
            // NGUYÊN TẮC 12/12 (chủ dự án): mọi quyền do admin phân công. THAO TÁC = quyền màn admin cấp (Xem/Thêm/Sửa/Xoá/Duyệt) — ở đây không cấp thêm,
            // không cấm bớt; chỉ thu hẹp PHẠM VI khi người có quyền màn KHÔNG được cấp «Chi phí dự án · Xem mọi dự án».
            // Không có quyền màn → null: xét tiếp như cũ (ngoại lệ sẵn có chủ trì / «Dự án của tôi» giữ nguyên).
            try
            {
                if (!roleDuoc || !_man.Contains(controller) || act == ActionType.NONE) return null;
                var http = context.HttpContext;
                if (string.IsNullOrWhiteSpace(http.User.Identity?.Name)) return null;
                bool moi;
                try { moi = MoiDuAn(http); } catch { return null; }   // SQL chưa chạy → như cũ
                if (moi) return null;

                // 13/12/2026 — «Tổng quan phân bổ – phòng mình»: lọc Dự án chỉ trong dự án PHÒNG người xem tham gia, CORE tự giới hạn (LaiLoDuAnService.TongQuanPhong.cs)
                // và chỉ trả % + tiền phòng mình → không đòi chủ trì / quản lý chấm công dự án đó; quyền màn = chiphiduan_tongquanphong xét tiếp như thường
                if (controller.Equals("chiphiduan", StringComparison.OrdinalIgnoreCase) && action.Equals("TongQuanPhanBoPhong", StringComparison.OrdinalIgnoreCase)) return null;
                var key = controller + "/" + action;
                if (controller.Equals("chiphiduan", StringComparison.OrdinalIgnoreCase)
                    && _congTy.Any(p => action.StartsWith(p, StringComparison.OrdinalIgnoreCase))) return false;   // báo cáo toàn công ty
                var ids = LayId(context);
                if (ids.Count == 0)
                {
                    // lệnh không mang dự án: chỉ lệnh tự lọc theo phạm vi (danh sách / ô chọn; Chi phí dự án lọc qua QuyenLaiLo —
                    // trừ nhóm «khoản» khcp-khoan-* không dùng cờ chỉ dự án được phân công)
                    if (controller.Equals("chiphiduan", StringComparison.OrdinalIgnoreCase)) return !action.StartsWith("khcpkhoan", StringComparison.OrdinalIgnoreCase);
                    return _tuLoc.Contains(key);
                }
                var (muc, _) = KiemTra(http, ids);
                if (muc >= 1 && CoDuAnId(context)) http.Items[KHOA_DA_KIEM] = true;
                return muc >= 1;   // mọi Id phải thuộc dự án mình chủ trì / quản lý chấm công
            }
            catch { return null; }
        }

        // tham số có khoá «DuAnId» (cấp đầu) là Guid khác rỗng — lệnh khoá đúng một dự án
        private static bool CoDuAnId(ActionExecutingContext context)
        {
            foreach (var v in context.ActionArguments.Values)
            {
                if (v == null || v is string || v.GetType().IsPrimitive) continue;
                JObject? o = v is System.Text.Json.JsonElement e
                    ? (e.ValueKind == System.Text.Json.JsonValueKind.Object ? JObject.Parse(e.GetRawText()) : null)
                    : JToken.FromObject(v) as JObject;
                var t = o?.Properties().FirstOrDefault(x => x.Name.Equals("DuAnId", StringComparison.OrdinalIgnoreCase))?.Value;
                if (t != null && Guid.TryParse(t.ToString(), out var g) && g != Guid.Empty) return true;
            }
            return false;
        }

        /// <summary>Người đang gọi xem được mọi dự án ở 3 màn chi phí (nhớ trong lệnh). Lỗi SQL → ném ra.</summary>
        public static bool MoiDuAn(Microsoft.AspNetCore.Http.HttpContext http)
        {
            if (http.Items[KHOA_MOI] is bool b) return b;
            using var cn = MoKetNoi(http);
            using var cmd = new SqlCommand("SELECT CAST(dbo.fn_DUAN_CHIPHI_MoiDuAn(@u) AS INT)", cn) { CommandTimeout = 30 };
            cmd.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = http.User.Identity?.Name ?? "";
            var kq = Convert.ToInt32(cmd.ExecuteScalar() ?? 1) == 1;
            http.Items[KHOA_MOI] = kq;
            return kq;
        }

        /// <summary>Không ném lỗi: SQL chưa có → true (không thu hẹp).</summary>
        public static bool MoiDuAnAnToan(Microsoft.AspNetCore.Http.HttpContext http) { try { return MoiDuAn(http); } catch { return true; } }

        /// <summary>Dự án «của tôi» (chủ trì / quản lý chấm công) → mức 1 xem, 2 lập / sửa.</summary>
        public static Dictionary<Guid, int> DsCuaToi(Microsoft.AspNetCore.Http.HttpContext http)
        {
            var kq = new Dictionary<Guid, int>();
            using var cn = MoKetNoi(http);
            using var cmd = new SqlCommand("SELECT DuAnId, MAX(Muc) FROM dbo.fn_DUAN_CHIPHI_DsCuaToi(@u) GROUP BY DuAnId", cn) { CommandTimeout = 30 };
            cmd.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = http.User.Identity?.Name ?? "";
            using var rd = cmd.ExecuteReader();
            while (rd.Read()) if (!rd.IsDBNull(0)) kq[rd.GetGuid(0)] = Convert.ToInt32(rd.GetValue(1));
            return kq;
        }

        private static bool CoDuAn(Microsoft.AspNetCore.Http.HttpContext http) => DsCuaToi(http).Count > 0;

        private static (int Muc, Guid? DuAn) KiemTra(Microsoft.AspNetCore.Http.HttpContext http, List<Guid> ids)
        {
            using var cn = MoKetNoi(http);
            using var cmd = new SqlCommand("dbo.sp_DUAN_CHIPHI_PhanCap", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 30 };
            cmd.Parameters.AddWithValue("@iLenh", "kiemtra");
            cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = http.User.Identity?.Name ?? "";
            cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = Newtonsoft.Json.JsonConvert.SerializeObject(ids);
            var s = cmd.ExecuteScalar() as string;
            if (string.IsNullOrWhiteSpace(s)) return (0, null);
            var j = JObject.Parse(s);
            var muc = j.Value<int?>("Muc") ?? 0;
            Guid? da = Guid.TryParse(j.Value<string>("DuAnId"), out var g) ? g : null;
            return (muc, da);
        }

        // Id dự án / bản ghi trong tham số: mọi khoá kết thúc «DuAnId», Id, Ids, KeHoachId (bỏ Guid rỗng)
        internal static List<Guid> LayId(ActionExecutingContext context)
        {
            var j = new JObject();
            foreach (var kv in context.ActionArguments)
            {
                var v = kv.Value;
                if (v is Guid g0) { j[kv.Key] = g0.ToString(); continue; }
                JObject? o = v switch
                {
                    null or string => null,
                    System.Text.Json.JsonElement e => e.ValueKind == System.Text.Json.JsonValueKind.Object ? JObject.Parse(e.GetRawText()) : null,
                    _ when v.GetType().IsPrimitive || v is DateTime => null,
                    _ => JToken.FromObject(v) as JObject
                };
                if (o != null) j.Merge(o);
            }
            var kq = new List<Guid>();
            void Them(JToken? t) { if (Guid.TryParse(t?.ToString(), out var g) && g != Guid.Empty && !kq.Contains(g)) kq.Add(g); }
            foreach (var p in j.Properties())
            {
                var n = p.Name;
                if (n.EndsWith("DuAnId", StringComparison.OrdinalIgnoreCase) || n.Equals("Id", StringComparison.OrdinalIgnoreCase) || n.Equals("KeHoachId", StringComparison.OrdinalIgnoreCase)) Them(p.Value);
                else if (n.Equals("Ids", StringComparison.OrdinalIgnoreCase) && p.Value is JArray arr) foreach (var x in arr) Them(x);
                // 12/12: dòng con gửi kèm (khoản chi / dòng kế hoạch) — Id của dòng đã có phải cùng dự án, không cho chèn Id dự án khác
                else if ((n.Equals("ChiTiets", StringComparison.OrdinalIgnoreCase) || n.Equals("ChiTiet", StringComparison.OrdinalIgnoreCase)) && p.Value is JArray ds)
                    foreach (var o in ds.OfType<JObject>())
                        foreach (var k in new[] { "Id", "KeHoachId", "DongKeHoachId" }) Them(o.GetValue(k, StringComparison.OrdinalIgnoreCase));
            }
            return kq;
        }

        internal static SqlConnection MoKetNoi(Microsoft.AspNetCore.Http.HttpContext http)
        {
            var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
            var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            return cn;
        }
    }
}
