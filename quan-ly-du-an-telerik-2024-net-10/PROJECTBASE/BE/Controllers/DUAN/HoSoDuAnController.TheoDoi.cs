using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DUAN.BAOCAOMAU;

namespace BE.Controllers.DUAN;

// 07/12/2026 — tab «Hồ sơ» Xem dự án (hình Drive Smartbee): theo dõi từng giấy tờ (người thực hiện, hạn, trạng thái, phân công / cập nhật hàng loạt,
// import Excel, lịch sử + phục hồi theo lần) + khối lượng lưu trữ theo địa bàn. Tab nằm trong Xem dự án nên DÙNG CHUNG quyền sẵn có:
// đọc = Xem «Hồ sơ dự án» HOẶC «Theo dõi dự án»; ghi = Cập nhật một trong hai (không tạo quyền mới; xét như AttributePermission: phân hệ + hạn chế riêng).
// SQL DOCUMENTS/DuAn/hoso_theodoi_khoiluong_07-12.sql
public partial class HoSoDuAnController
{
    [AttributePermission(Action = ActionType.NONE)]   // quyền kiểm bên trong (Hồ sơ dự án ∨ Theo dõi dự án)   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
    [HttpPost, Route("hstd-doc")]
    public IActionResult HoSoTheoDoiDoc(BaoCaoMauRequest r) => HoSoTheoDoiGoi(r, false);
    [AttributePermission(Action = ActionType.NONE)]   // quyền kiểm bên trong (Hồ sơ dự án ∨ Theo dõi dự án)   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
    [HttpPost, Route("hstd-ghi")]
    public IActionResult HoSoTheoDoiGhi(BaoCaoMauRequest r) => HoSoTheoDoiGoi(r, true);
    private IActionResult HoSoTheoDoiGoi(BaoCaoMauRequest r, bool ghi)
    {
        try
        {
            var a = ghi ? ActionType.CAPNHAT : ActionType.XEM;
            // 07/12: bảng «Tổng hợp khối lượng tài liệu và nhu cầu số hoá» chuyển về «Chấm công – Sản lượng dự án» → thêm quyền dùng chung «Chấm công sản lượng»
            if (!AttributePermission.CoQuyen(HttpContext, "hosoduan", a) && !AttributePermission.CoQuyen(HttpContext, "theodoiduan", a)
                && !AttributePermission.CoQuyen(HttpContext, "chamcongnhansuchinhly", a)
                && !(!ghi && DuocGiaoQuanLy(DuAnTrongYeuCau(r))))   // 07/12: người được giao quản lý dự án mặc định XEM (không ghi)
                return Ok(new ApiResponse(false, 403, ghi ? "Bạn chưa có quyền cập nhật hồ sơ dự án." : "Bạn chưa có quyền xem hồ sơ dự án."));
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().HoSoTheoDoi(r ?? new BaoCaoMauRequest(), ghi);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "hosoduan/hstd: " + ex.Message)); }
    }

    // 07/12/2026 — chủ dự án: «những dự án đang được giao quản lý thì mới thấy màn hình vừa thiết kế (Khối lượng thi công dự án) hoặc được phân quyền mặc định chức năng xem».
    // Người được giao quản lý một dự án = chủ trì (NguoiChuTriId — xét trực tiếp: fn_DUAN_PhanCong_Quyen hiện mất bit chủ trì khi không có dòng giao quyền) /
    // được giao quyền phân công dự án (dbo.fn_DUAN_PhanCong_Quyen) hoặc quản lý chấm công dự án
    // (dbo.fn_CL_CHAMNHANH_Quyen bit xem). Chỉ mở ĐỌC trên đúng dự án đó; không tạo quyền mới, ghi vẫn cần quyền Cập nhật.
    [AttributePermission(Action = ActionType.NONE)]   // quyền kiểm bên trong (Hồ sơ dự án ∨ Theo dõi dự án)   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
    [HttpPost, Route("hstd-quanly")]
    public IActionResult HoSoTheoDoiQuanLy(BaoCaoMauRequest r) => Ok(new ApiOkResponse(new { QuanLy = DuocGiaoQuanLy(DuAnTrongYeuCau(r)) }));

    private static System.Guid DuAnTrongYeuCau(BaoCaoMauRequest? r)
    {
        try
        {
            var j = Newtonsoft.Json.Linq.JObject.Parse(string.IsNullOrWhiteSpace(r?.Json) ? "{}" : r!.Json!);
            return System.Guid.TryParse(j.GetValue("DuAnId", System.StringComparison.OrdinalIgnoreCase)?.ToString(), out var g) ? g : System.Guid.Empty;
        }
        catch { return System.Guid.Empty; }
    }

    private bool DuocGiaoQuanLy(System.Guid duAn)
    {
        try
        {
            var nguoi = HttpContext.User.Identity?.Name;
            if (duAn == System.Guid.Empty || string.IsNullOrWhiteSpace(nguoi)) return false;
            var enc = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<Microsoft.Extensions.Configuration.IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new Microsoft.Data.SqlClient.SqlCommand(
                "SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId WHERE d.Id = @da AND t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0) " +
                "OR ISNULL(dbo.fn_DUAN_PhanCong_Quyen(@u, @da), 0) > 0 OR (CAST(ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, @da), 0) AS INT) & 1) = 1 THEN 1 ELSE 0 END", cn) { CommandTimeout = 30 };
            cmd.Parameters.Add("@u", System.Data.SqlDbType.NVarChar, 100).Value = nguoi;
            cmd.Parameters.Add("@da", System.Data.SqlDbType.UniqueIdentifier).Value = duAn;
            return System.Convert.ToInt32(cmd.ExecuteScalar() ?? 0) == 1;
        }
        catch { return false; }
    }
}
