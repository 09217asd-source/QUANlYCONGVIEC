using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using REPONSITORY.KETOAN;
using System.Data;

namespace BE.Helper
{
    /// <summary>
    /// 07/12/2026 — BỊT LỖ HỔNG api/ketoan-tienich/dinh-kem-*: trước để Action = NONE (chỉ FE chặn) → ai có JWT cũng đọc / tải / xoá tệp đính kèm mọi RefType.
    /// Kho KT_DINHKEM dùng chung nhiều màn, mỗi RefType do MỘT màn (cầu nối FE) quản lý → BE xét QUYỀN CỦA MÀN ĐÓ theo RefType (không quyền mới, đúng luật
    /// FE từng cầu nối đang kiểm). Lệnh theo Id tệp (tai / xoa / phuchoi) lấy RefType thật trong kho, không tin RefType gửi lên.
    /// Luật xét một thao tác: AttributePermission.CoQuyen (admin thật toàn quyền, quyền phân hệ X-SB-PH hoặc quyền màn, hạn chế riêng thắng).
    /// Ngoại lệ «Dự án của tôi» (header X-SB-DACT): tệp hợp đồng HDDA của chính dự án — xem / tải lên / phục hồi, KHÔNG xoá (như QuanLyDuAnController.HdDinhKem).
    /// </summary>
    public static class DinhKemQuyen
    {
        public const string XEM = "xem", GHI = "ghi", XOA = "xoa";

        // Luật theo màn: «tc» = xem: XEM · ghi: XEM + (THÊM | CẬP NHẬT) · xoá: XEM + (XOÁ | CẬP NHẬT)   (Payroll, chấm công, nhân sự, dự án…)
        //                «kt» = như tc nhưng xoá chỉ XOÁ                                                  (/KeToan/KtTienIch — sb-kt-congcu.js)
        //                «tg» = ghi / xoá: XEM + (THÊM | CẬP NHẬT | XOÁ)                                    (KeHoach.KbtDinhKem, TienDoDuAn.BctdDinhKem)
        //                «bm» = xem: XEM hosomau | hosoduan | cayhosoduan · ghi / xoá: + CẬP NHẬT hosomau   (TheoDoiDuAn.BmDinhKem)
        private static readonly Dictionary<string, (string Ctl, string Luat)> _bang = new(StringComparer.OrdinalIgnoreCase)
        {
            // Kế toán (sb-kt-congcu.js → /KeToan/KtTienIch): chứng từ, hoá đơn, TSCĐ, tài khoản, sao kê, mẫu lương (Sổ lương), GPKD / điều lệ, HSQT, đề xuất mua hàng
            ["BUTTOAN"] = ("ketoan", "kt"), ["HOADON"] = ("ketoan", "kt"), ["TSCD"] = ("ketoan", "kt"), ["TAIKHOAN"] = ("ketoan", "kt"),
            ["SAOKE"] = ("ketoan", "kt"), ["NHOMDT"] = ("ketoan", "kt"), ["MAULUONG"] = ("ketoan", "kt"), ["DONVI"] = ("ketoan", "kt"),
            ["HSQT"] = ("ketoan", "kt"), ["DXMH"] = ("ketoan", "kt"),
            ["QTBL"] = ("payroll", "tc"),                     // PayrollController.QtDinhKem
            ["HDDA"] = ("quanlyduan", "tc"),                  // QuanLyDuAnController.HdDinhKem (+ ngoại lệ «Dự án của tôi»)
            ["KHNL"] = ("quanlyduan", "tc"),                  // [16/12] QuanLyDuAnController.KhnlDinhKem: báo giá / hợp đồng thuê theo dòng kế hoạch nguồn lực (RefId = DUAN_KHTH_NGUONLUC.Id)
            ["BMKEM"] = ("hosomau", "bm"),                    // TheoDoiDuAnController.BmDinhKem
            ["CCCV"] = ("chamcongnhansuchinhly", "tc"),       // ChamCongNhanSuDuAnController.CcDinhKem (khoá quyền giữ tên cũ)
            ["HDLD"] = ("thongtinnhansu", "tc"), ["PLHD"] = ("thongtinnhansu", "tc"),   // ThongTinNhanSuController.HdldDinhKem
            ["KTKL"] = ("khenthuongkyluat", "tc"),            // KhenThuongKyLuatController.KtklDinhKem
            ["QDDT"] = ("quyetdinhdaotaoboiduong", "tc"),     // QuyetDinhDaoTaoBoiDuongController.QddtDinhKem
            ["KBT"] = ("kehoach", "tg"),                      // KeHoachController.KbtDinhKem
            ["BCTD"] = ("tiendoduan", "tg"),                  // TienDoDuAnController.BctdDinhKem
            ["LCTGM"] = ("dangkylichcongtac_thanhphan", "tc"), ["LCTBB"] = ("dangkylichcongtac_thanhphan", "tc"),   // [07/12] DangKyLichCongTac_ThanhPhanController.LctDinhKem: giấy mời / tài liệu · biên bản họp
            // cầu nối có sẵn nhưng service chưa nhận RefType này (REF trong KeToanTienIchService) — ghi luật sẵn để khi mở thì quyền đã đúng
            ["TCTHU"] = ("quanlythu", "tc"),                  // QuanLyThuController.TheoDoiThu
            ["XEGT"] = ("thongtintaisan", "tc"), ["XEGN"] = ("thongtintaisan", "tc"),   // ThongTinTaiSanController.GiaoNhan
        };

        private static bool Q(HttpContext h, string ctl, params ActionType[] a) => AttributePermission.CoQuyen(h, ctl, a);

        private static bool TheoLuat(HttpContext h, string refType, string loai)
        {
            if (!_bang.TryGetValue(refType, out var x)) return false;
            if (x.Luat == "bm")
            {
                var xem = Q(h, "hosomau", ActionType.XEM) || Q(h, "hosoduan", ActionType.XEM) || Q(h, "cayhosoduan", ActionType.XEM);
                return xem && (loai == XEM || Q(h, "hosomau", ActionType.CAPNHAT));
            }
            if (!Q(h, x.Ctl, ActionType.XEM)) return false;
            if (loai == XEM) return true;
            if (x.Luat == "tg") return Q(h, x.Ctl, ActionType.THEMMOI, ActionType.CAPNHAT, ActionType.XOA);
            if (loai == GHI) return Q(h, x.Ctl, ActionType.THEMMOI, ActionType.CAPNHAT);
            return x.Luat == "kt" ? Q(h, x.Ctl, ActionType.XOA) : Q(h, x.Ctl, ActionType.XOA, ActionType.CAPNHAT);
        }

        private static SqlConnection Mo(HttpContext h)
        {
            var enc = h.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = h.RequestServices.GetRequiredService<IConfiguration>();
            var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext"))); cn.Open(); return cn;
        }

        public static bool ChoPhep(ActionExecutingContext context, string loai)
        {
            try
            {
                var h = context.HttpContext;
                var r = context.ActionArguments.Values.OfType<KtTienIchRequest>().FirstOrDefault();
                if (r == null) return false;
                var action = ((Microsoft.AspNetCore.Mvc.Controllers.ControllerActionDescriptor)context.ActionDescriptor).ActionName.ToLowerInvariant();
                string refType; var refIds = new List<Guid>();
                if (action is "dinhkemtai" or "dinhkemxoa" or "dinhkemphuchoi")
                {   // theo Id tệp: RefType / RefId thật trong kho (kể cả tệp đã xoá mềm — phục hồi)
                    if (r.Id == null || r.Id == Guid.Empty) return false;
                    using var cn = Mo(h);
                    using var cmd = new SqlCommand("SELECT RefType, RefId FROM dbo.KT_DINHKEM WHERE Id = @id", cn) { CommandTimeout = 30 };
                    cmd.Parameters.Add("@id", SqlDbType.UniqueIdentifier).Value = r.Id.Value;
                    using var rd = cmd.ExecuteReader();
                    if (!rd.Read() || rd.IsDBNull(0)) return false;
                    refType = rd.GetString(0).Trim().ToUpperInvariant();
                    if (!rd.IsDBNull(1)) refIds.Add(rd.GetGuid(1));
                    // RefType gửi lên (cầu nối ép loại) phải khớp loại thật — không mượn quyền màn này để đụng tệp màn khác
                    if (!string.IsNullOrWhiteSpace(r.RefType) && !string.Equals(r.RefType.Trim(), refType, StringComparison.OrdinalIgnoreCase)) return false;
                }
                else
                {
                    refType = (r.RefType ?? "").Trim().ToUpperInvariant();
                    if (refType.Length == 0) return false;
                    if (r.RefId != null) refIds.Add(r.RefId.Value);
                    if (r.Ids != null) refIds.AddRange(r.Ids);
                }
                if (TheoLuat(h, refType, loai)) return true;
                return refType == "HDDA" && loai != XOA && HddaDaCuaToi(h, loai, refIds);
            }
            catch { return false; }
        }

        /// <summary>«Dự án của tôi»: header X-SB-DACT = DuAnId, người gọi được phân công chấm công dự án (fn_CL_CHAMNHANH_Quyen bit 1 xem / bit 2 tải lên · phục hồi),
        /// chức năng «Tiến độ · hợp đồng» (td) đã mở, mọi hợp đồng (RefId) thuộc dự án đó (DUAN_QUANLYDUAN_HOPDONG — cùng nguồn lệnh dact-tdhd).</summary>
        private static bool HddaDaCuaToi(HttpContext h, string loai, List<Guid> hopDong)
        {
            if (!Guid.TryParse(h.Request.Headers[DaCuaToiQuyen.HEADER].FirstOrDefault(), out var da) || da == Guid.Empty) return false;
            var nguoi = h.User.Identity?.Name;
            if (string.IsNullOrWhiteSpace(nguoi) || hopDong.Count == 0) return false;
            using var cn = Mo(h);
            using (var cmd = new SqlCommand("SELECT CAST(ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, @da), 0) AS INT), ISNULL(dbo.fn_CL_DACT_ChucNang(@u, @da), N'')", cn) { CommandTimeout = 30 })
            {
                cmd.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
                cmd.Parameters.Add("@da", SqlDbType.UniqueIdentifier).Value = da;
                using var rd = cmd.ExecuteReader();
                if (!rd.Read()) return false;
                var quyen = rd.IsDBNull(0) ? 0 : rd.GetInt32(0);
                var cnMo = rd.IsDBNull(1) ? "" : rd.GetString(1);
                if ((quyen & (loai == GHI ? 2 : 1)) == 0) return false;
                if (cnMo != "*" && !cnMo.Contains(",td,", StringComparison.OrdinalIgnoreCase)) return false;
            }
            foreach (var hd in hopDong.Distinct())
            {
                using var k = new SqlCommand("SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_HOPDONG WHERE Id = @id AND DuAnId = @da AND ISNULL(IsDeleted, 0) = 0", cn) { CommandTimeout = 30 };
                k.Parameters.Add("@id", SqlDbType.UniqueIdentifier).Value = hd;
                k.Parameters.Add("@da", SqlDbType.UniqueIdentifier).Value = da;
                if (Convert.ToInt32(k.ExecuteScalar() ?? 0) == 0) return false;
            }
            return true;
        }
    }

    /// <summary>07/12/2026 — gắn lên lệnh dinh-kem-* của api/ketoan-tienich: Loai = xem | ghi | xoa (BE/Helper/DinhKemQuyen.cs).
    /// Kế thừa AttributePermission vì SercurityFilter (bộ lọc toàn cục) chỉ cho qua lệnh có thuộc tính kiểu AttributePermission; tự xét theo RefType, không dùng luật controller.</summary>
    public class QuyenDinhKemAttribute : AttributePermission
    {
        public string Loai { get; set; } = DinhKemQuyen.XEM;
        public override void OnActionExecuting(ActionExecutingContext context)
        {
            if (DinhKemQuyen.ChoPhep(context, Loai)) return;   // được — không gọi luật controller của lớp cha (Action = NONE)
            context.Result = new JsonResult(new { status = StatusCode.BadRequest, Message = "Không có quyền truy cập", Data = "" });
        }
    }
}
