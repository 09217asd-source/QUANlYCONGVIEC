using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using Newtonsoft.Json.Linq;
using System.Data;

namespace BE.Helper
{
    /// <summary>
    /// 07/12/2026 — chủ dự án: «tài khoản nào đang được phân công CHỦ TRÌ thực hiện dự án nào thì được phép TOÀN QUYỀN dự án đó» (ceo cũng áp dụng).
    /// Không quyền mới, không nhóm quyền: NGOẠI LỆ theo từng dự án, xét SAU khi quyền thường thất bại (AttributePermission, cạnh DaCuaToiQuyen);
    /// hạn chế riêng từng người («qr:») vẫn thắng vì đã chặn trước đó. Người chủ trì = DUAN_QUANLYDUAN.NguoiChuTriId (dbo.fn_DUAN_LaChuTri).
    /// Lệnh phải trỏ đúng MỘT dự án mà người gọi chủ trì:
    ///   · DuAnId trong tham số; hoặc Id / Ids với controller mà Id chính là dự án (quanlyduan, theodoiduan, phancongduan);
    ///   · hoặc Id / Ids bản ghi con, tra bảng có cột DuAnId (_bang). Không xác định được, trỏ nhiều dự án hoặc dự án khác → từ chối.
    /// Mở MỌI thao tác (xem / thêm / sửa / xoá / duyệt / thống kê) trong phạm vi đó; thêm DỰ ÁN MỚI không có Id dự án nên không bao giờ qua đây.
    /// </summary>
    public static class ChuTriQuyen
    {
        public const string KHOA = "sb_chutri_duocqua";

        // 08/12/2026 (A2) — cờ «người gọi vào DANH SÁCH bằng ngoại lệ chủ trì» (không có XEM hệ thống): service đọc để THU HẸP về dự án mình chủ trì.
        // PHẢI TRÙNG literal "sb_chutri_ds_cuatoi" ở CORE/REPONSITORY/.../QUANLYDUANService.cs (CORE không tham chiếu được BE.Helper).
        public const string KHOA_DS = "sb_chutri_ds_cuatoi";

        // 08/12/2026 (A2) — lệnh DANH SÁCH / ĐẾM TRẠNG THÁI mở cho người chủ trì (controller/action, không hậu tố «controller»). CHỈ 2 màn này.
        private static readonly HashSet<string> _dsCuaToi = new(StringComparer.OrdinalIgnoreCase)
        {
            "quanlyduan/getlist",
            "quanlyduan/getthongketrangthaiduan",
            "theodoiduan/getlist",
            "theodoiduan/getthongketrangthaiduan",
        };

        // 12/12 «Sửa cả 3»: người chủ trì (không quyền màn) mở danh sách 2 màn chi phí — SP danh sách tự lọc theo dự án mình (fn_DUAN_CHIPHI_DsCuaToi)
        private static readonly HashSet<string> _dsChiPhi = new(StringComparer.OrdinalIgnoreCase)
        {
            "kehoachchiphi/getlist", "kehoachchiphi/getcomboboxduanchuacokehoach", "ghinhanchiphithucteduan/getlist",
        };

        // controller mà Id / Ids trong tham số là Id dự án
        private static readonly HashSet<string> _idLaDuAn = new(StringComparer.OrdinalIgnoreCase) { "quanlyduan", "theodoiduan", "phancongduan" };

        // controller có bản ghi con: Id / Ids tra bảng này (phải có cột DuAnId); controller không có ở đây và không ở _idLaDuAn → chỉ xét DuAnId
        private static readonly Dictionary<string, string> _bang = new(StringComparer.OrdinalIgnoreCase)
        {
            ["hosoduan"] = "DUAN_HOSODUAN",
            ["kehoachchiphi"] = "DUAN_KEHOACH_CHIPHI",
            ["quanlyduan_dieukientrienkhai"] = "DUAN_QUANLYDUAN_DIEUKIENTRIENKHAI",
            ["tiendoduan"] = "DUAN_QUANLYDUAN_TIENDO",
        };

        // màn thuộc dự án được mở cho người chủ trì (tên không hậu tố «controller»)
        private static readonly HashSet<string> _man = new(StringComparer.OrdinalIgnoreCase)
        {
            "quanlyduan", "theodoiduan", "phancongduan", "hosoduan", "tiendoduan", "cayduan", "kehoachchiphi", "chiphiduan",
            "quanlyduan_dieukientrienkhai", "quanlyduan_cohoi",
            "ghinhanchiphithucteduan",   // 12/12 chủ dự án «Sửa cả 3»: người chủ trì ghi nhận chi phí dự án mình (admin chỉnh ở «Quyền người chủ trì»)
        };

        // 12/12 — màn chi phí: mọi Id (kể cả dòng con ChiTiet / ChiTiets) quy về dự án qua dbo.fn_DUAN_CHIPHI_DuAnCua
        private static readonly HashSet<string> _chiPhi = new(StringComparer.OrdinalIgnoreCase) { "kehoachchiphi", "ghinhanchiphithucteduan" };

        public static bool LaManDuAn(string controller) => _man.Contains((controller ?? "").Replace("controller", "", StringComparison.OrdinalIgnoreCase));

        /// <summary>Người đang gọi có phải chủ trì dự án này (dùng cho chỗ tự kiểm quyền trong controller, vd QuanLyDuAn.QuyenKeHoach).</summary>
        public static bool LaChuTri(Microsoft.AspNetCore.Http.HttpContext http, Guid? duAnId, ActionType act = ActionType.CAPNHAT)
        {
            try
            {
                if (duAnId == null || duAnId == Guid.Empty) return false;
                var nguoi = http.User.Identity?.Name;
                if (string.IsNullOrWhiteSpace(nguoi)) return false;
                using var cn = MoKetNoi(http);
                using var cmd = new SqlCommand("SELECT CAST(dbo.fn_DUAN_LaChuTri(@u, @da) AS INT)", cn) { CommandTimeout = 30 };
                cmd.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
                cmd.Parameters.Add("@da", SqlDbType.UniqueIdentifier).Value = duAnId.Value;
                return Convert.ToInt32(cmd.ExecuteScalar() ?? 0) == 1 && CoQuyenChuTri(cn, nguoi, act);   // 12/12: thao tác admin cấp cho người chủ trì
            }
            catch { return false; }
        }

        /// <summary>12/12/2026 — «Quyền người chủ trì» do admin phân công (SYS_MENU 'duan_chutricontroller', DOCUMENTS/DuAn/quyen_chutri_admin_12-12.sql).
        /// Nguyên tắc cũ giữ nguyên (mặc định mọi vai trò đủ 6 cột = toàn quyền), admin bỏ bớt cột nào thì người chủ trì mất thao tác đó.
        /// Hàm SQL chưa có (chưa chạy SQL) → coi như đủ quyền (như trước).</summary>
        public static bool CoQuyenChuTri(SqlConnection cn, string nguoi, ActionType act)
        {
            int bit = act switch { ActionType.XEM => 1, ActionType.THEMMOI => 2, ActionType.CAPNHAT => 4, ActionType.XOA => 8, ActionType.DUYET => 16, ActionType.THONGKE => 32, _ => 0 };
            if (bit == 0) return false;
            try
            {
                using var k = new SqlCommand("SELECT dbo.fn_DUAN_ChuTri_Ma(@u)", cn) { CommandTimeout = 30 };
                k.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
                return (Convert.ToInt32(k.ExecuteScalar() ?? 63) & bit) == bit;
            }
            catch { return true; }
        }

        /// <summary>Mã quyền người chủ trì của người đang gọi (63 khi chưa có SQL / lỗi).</summary>
        public static int MaQuyenChuTri(Microsoft.AspNetCore.Http.HttpContext http)
        {
            try
            {
                var nguoi = http.User.Identity?.Name; if (string.IsNullOrWhiteSpace(nguoi)) return 0;
                using var cn = MoKetNoi(http);
                using var k = new SqlCommand("SELECT dbo.fn_DUAN_ChuTri_Ma(@u)", cn) { CommandTimeout = 30 };
                k.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
                return Convert.ToInt32(k.ExecuteScalar() ?? 63);
            }
            catch { return 63; }
        }

        private static SqlConnection MoKetNoi(Microsoft.AspNetCore.Http.HttpContext http)
        {
            var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
            var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            return cn;
        }

        public static bool ChoPhep(ActionExecutingContext context, ActionType action, string controllerName)
        {
            try
            {
                if (action == ActionType.NONE || !_man.Contains(controllerName)) return false;
                // 16/12/2026 (chủ dự án «Không cho xoá»): xoá kế hoạch chi phí là mất mọi phiên bản → không mở cho người chủ trì, phải có quyền Xoá của màn; các thao tác khác giữ nguyên
                if (action == ActionType.XOA && controllerName.Equals("kehoachchiphi", StringComparison.OrdinalIgnoreCase)) return false;
                var nguoi = context.HttpContext.User.Identity?.Name;
                if (string.IsNullOrWhiteSpace(nguoi)) return false;

                // gộp mọi tham số dạng đối tượng (DTO thường hoặc JsonElement); tham số Guid đơn lẻ tên «id» / «duAnId» cũng tính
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
                static Guid? G(JToken? t) => Guid.TryParse(t?.ToString(), out var g) && g != Guid.Empty ? g : null;
                var duAn = new HashSet<Guid>();
                var con = new List<Guid>();   // Id bản ghi con cần tra bảng

                var daId = G(j.GetValue("DuAnId", StringComparison.OrdinalIgnoreCase));
                if (daId != null) duAn.Add(daId.Value);
                var ids = new List<Guid>();
                var id = G(j.GetValue("Id", StringComparison.OrdinalIgnoreCase));
                if (id != null) ids.Add(id.Value);
                if (j.GetValue("Ids", StringComparison.OrdinalIgnoreCase) is JArray arr)
                    foreach (var x in arr) { var g = G(x); if (g == null) return false; ids.Add(g.Value); }

                if (_chiPhi.Contains(controllerName))
                {
                    // 12/12: thẩm quyền DUYỆT kế hoạch chi phí do admin cấu hình (quyền Duyệt màn) — không qua lệ chủ trì
                    if (action == ActionType.DUYET && controllerName == "kehoachchiphi") return false;
                    // Id phiếu / khoản / dòng kế hoạch đều tra dự án; DuAnId gửi kèm phải trùng
                    ids = ChiPhiPhanCap.LayId(context);
                    if (ids.Count == 0) return false;
                    using var cnc = MoKetNoi(context.HttpContext);
                    foreach (var x in ids)
                    {
                        using var kx = new SqlCommand("SELECT CAST(dbo.fn_DUAN_CHIPHI_DuAnCua(@id) AS VARCHAR(36))", cnc) { CommandTimeout = 30 };
                        kx.Parameters.Add("@id", SqlDbType.UniqueIdentifier).Value = x;
                        var r = G(kx.ExecuteScalar()?.ToString());
                        if (r == null) return false;
                        duAn.Add(r.Value);
                    }
                    ids.Clear();
                }
                if (ids.Count > 0)
                {
                    if (_idLaDuAn.Contains(controllerName))
                    {
                        // có cả DuAnId lẫn Id khác dự án → Id là bản ghi con chưa biết bảng → từ chối
                        if (daId != null && ids.Any(x => x != daId)) return false;
                        foreach (var x in ids) duAn.Add(x);
                    }
                    else if (_bang.ContainsKey(controllerName)) con.AddRange(ids);
                    else return false;
                }

                using var cn = MoKetNoi(context.HttpContext);
                foreach (var c in con.Distinct())
                {
                    using var k = new SqlCommand($"SELECT CAST(DuAnId AS VARCHAR(36)) FROM dbo.{_bang[controllerName]} WHERE Id = @id", cn) { CommandTimeout = 30 };
                    k.Parameters.Add("@id", SqlDbType.UniqueIdentifier).Value = c;
                    var r = G(k.ExecuteScalar()?.ToString());
                    if (r == null) return false;
                    duAn.Add(r.Value);
                }
                if (duAn.Count != 1) return false;
                var da = duAn.First();

                using var cmd = new SqlCommand("SELECT CAST(dbo.fn_DUAN_LaChuTri(@u, @da) AS INT)", cn) { CommandTimeout = 30 };
                cmd.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
                cmd.Parameters.Add("@da", SqlDbType.UniqueIdentifier).Value = da;
                if (Convert.ToInt32(cmd.ExecuteScalar() ?? 0) != 1) return false;
                if (!CoQuyenChuTri(cn, nguoi, action)) return false;   // 12/12: admin bỏ cột này ở «Quyền người chủ trì» → không cho qua

                // 08/12/2026 (A1) — người chủ trì KHÔNG được tự gỡ vai trò chủ trì của chính mình.
                // Chỉ chặn ở ĐƯỜNG NGOẠI LỆ chủ trì này: nếu payload đổi NguoiChuTriId sang người KHÁC người đang gọi → từ chối ngoại lệ.
                // CEO / người có quyền hệ thống đổi chủ trì đã qua quyền thường (AttributePermission) nên không tới đây — vẫn đổi được bình thường.
                var ctMoi = G(j.GetValue("NguoiChuTriId", StringComparison.OrdinalIgnoreCase));
                if (ctMoi != null)
                {
                    using var kc = new SqlCommand("SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @ct AND UserName = @u AND ISNULL(IsDeleted, 0) = 0) THEN 1 ELSE 0 END", cn) { CommandTimeout = 30 };
                    kc.Parameters.Add("@ct", SqlDbType.UniqueIdentifier).Value = ctMoi.Value;
                    kc.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
                    if (Convert.ToInt32(kc.ExecuteScalar() ?? 0) != 1) return false;   // chủ trì mới là người khác → không cho qua ngoại lệ (tự gỡ chủ trì)
                }

                context.HttpContext.Items[KHOA] = da;
                return true;
            }
            catch { return false; }
        }

        /// <summary>
        /// 08/12/2026 (A2) — người CHỦ TRÌ hoặc QUẢN LÝ CHẤM CÔNG ≥1 dự án (không có XEM hệ thống) vẫn MỞ được DANH SÁCH màn Quản lý dự án / Theo dõi dự án,
        /// nhưng service tự THU HẸP về dự án mình CHỦ TRÌ ∪ mình QUẢN LÝ CHẤM CÔNG (đặt cờ KHOA_DS = UserName; QUANLYDUANService truyền @iChuTriCCUser → SP lọc #TEMP).
        /// Chỉ mở XEM / THONGKE cho 2 lệnh danh sách + đếm trạng thái. Người có XEM hệ thống / ceo / admin KHÔNG tới đây (đã qua quyền thường) → thấy toàn bộ.
        /// </summary>
        public static bool ChoPhepDanhSachCuaToi(ActionExecutingContext context, ActionType action, string controllerName, string actionName)
        {
            try
            {
                if (action != ActionType.XEM && action != ActionType.THONGKE) return false;
                var khoa = (controllerName ?? "") + "/" + (actionName ?? "");
                bool laChiPhi = _dsChiPhi.Contains(khoa);
                if (!laChiPhi && !_dsCuaToi.Contains(khoa)) return false;
                var nguoi = context.HttpContext.User.Identity?.Name;
                if (string.IsNullOrWhiteSpace(nguoi)) return false;
                using var cn = MoKetNoi(context.HttpContext);
                if (laChiPhi)
                {
                    if (action != ActionType.XEM || !CoQuyenChuTri(cn, nguoi, ActionType.XEM)) return false;
                    using var kc = new SqlCommand("SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_DUAN_ChuTriCuaToi(@u)) THEN 1 ELSE 0 END", cn) { CommandTimeout = 30 };
                    kc.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
                    return Convert.ToInt32(kc.ExecuteScalar() ?? 0) == 1;
                }
                // 12/12: phần chủ trì chỉ tính khi admin cấp Xem ở «Quyền người chủ trì»; phần quản lý chấm công giữ như cũ
                bool ctXem = CoQuyenChuTri(cn, nguoi, ActionType.XEM);
                using var cmd = new SqlCommand("SELECT CASE WHEN (@ct = 1 AND EXISTS (SELECT 1 FROM dbo.fn_DUAN_ChuTriCuaToi(@u))) OR ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL), 0) & 1 = 1 THEN 1 ELSE 0 END", cn) { CommandTimeout = 30 };
                cmd.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
                cmd.Parameters.Add("@ct", SqlDbType.Bit).Value = ctXem;
                if (Convert.ToInt32(cmd.ExecuteScalar() ?? 0) != 1) return false;
                context.HttpContext.Items[KHOA_DS] = nguoi;
                return true;
            }
            catch { return false; }
        }
    }
}
