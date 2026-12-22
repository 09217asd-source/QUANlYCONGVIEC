using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.DUAN;

// 07/12/2026 — người CHỦ TRÌ được toàn quyền dự án mình chủ trì (BE/Helper/ChuTriQuyen.cs).
// api/quanlyduan/chutri-cua-toi: danh sách DuAnId người đang đăng nhập chủ trì — FE dùng để hiện nút Sửa / Xoá / Phân công trên đúng dòng dự án đó.
// Chỉ trả Id dự án của CHÍNH người gọi (dbo.fn_DUAN_ChuTriCuaToi), nên không cần quyền màn (Action NONE).
public partial class QuanLyDuAnController
{
    [HttpPost, Route("chutri-cua-toi")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult ChuTriCuaToi() => Tra("ChuTriCuaToi", () =>
    {
        var ds = new List<Guid>();
        var nguoi = HttpContext.User.Identity?.Name;
        if (!string.IsNullOrWhiteSpace(nguoi))
        {
            var enc = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand("SELECT DuAnId FROM dbo.fn_DUAN_ChuTriCuaToi(@u)", cn) { CommandTimeout = 30 };
            cmd.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
            using var rd = cmd.ExecuteReader();
            while (rd.Read()) ds.Add(rd.GetGuid(0));
        }
        return new MODELS.BaseResponse<List<Guid>> { Data = ds };
    });

    // 12/12/2026 — «Quyền người chủ trì» do admin phân công (SYS_MENU duan_chutricontroller): mã bit 1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê
    // của CHÍNH người gọi (FE QuyenTheoDuAn bật nút theo mã này). Chưa chạy SQL → 63 (như trước).
    [HttpPost, Route("chutri-ma")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult ChuTriMa() => Tra("ChuTriMa", () => new MODELS.BaseResponse<int> { Data = BE.Helper.ChuTriQuyen.MaQuyenChuTri(HttpContext) });

    // 08/12/2026 (A2) — người gọi có được VÀO danh sách Quản lý dự án theo VAI TRÒ không:
    // CHỦ TRÌ ≥1 dự án HOẶC QUẢN LÝ CHẤM CÔNG ≥1 dự án (fn_CL_CHAMNHANH_Quyen(u, NULL) & 1). FE dùng để hiện menu/mở gate cho người chỉ-chủ-trì/chấm-công.
    // Trùng vị ngữ cổng ngoại lệ ChuTriQuyen.ChoPhepDanhSachCuaToi. Chỉ xét CHÍNH người gọi nên không cần quyền màn (Action NONE).
    [HttpPost, Route("co-vao-ds-chutri")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult CoVaoDanhSachChuTri() => Tra("CoVaoDanhSachChuTri", () =>
    {
        var co = false;
        var nguoi = HttpContext.User.Identity?.Name;
        if (!string.IsNullOrWhiteSpace(nguoi))
        {
            var enc = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            // 11/12/2026 khuya — hạn chế riêng bỏ Xem «Quản lý dự án» (HT_QUYEN_RIENG MaBo & 1, «hạn chế riêng thắng mọi nhóm») thì KHÔNG mở
            // lối vào theo vai trò (menu «Quản lý dự án» / «Báo cáo & Thống kê» + gate danh sách) — chủ dự án chỉ cho hienltt thấy menu theo hình.
            using var cmd = new SqlCommand("SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG R JOIN dbo.TAIKHOAN T ON T.Id = R.TaiKhoanId WHERE T.UserName = @u AND ISNULL(T.IsDeleted, 0) = 0 AND R.ControllerName = 'quanlyduancontroller' AND R.MaBo & 1 = 1) THEN 0 WHEN EXISTS (SELECT 1 FROM dbo.fn_DUAN_ChuTriCuaToi(@u)) OR ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL), 0) & 1 = 1 THEN 1 ELSE 0 END", cn) { CommandTimeout = 30 };
            cmd.Parameters.Add("@u", SqlDbType.NVarChar, 100).Value = nguoi;
            co = Convert.ToInt32(cmd.ExecuteScalar() ?? 0) == 1;
        }
        return new MODELS.BaseResponse<bool> { Data = co };
    });
}
