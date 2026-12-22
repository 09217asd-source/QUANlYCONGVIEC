using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.COMMON;
using Newtonsoft.Json.Linq;
using System.Data;

namespace BE.Controllers.DUAN;

// 10/12/2026 — Xem nhật ký thao tác nhạy cảm của một dự án (THEM / SUA_HOPDONG / DOI_TRANGTHAI / DONG / XOA) ở khung chi tiết màn Quản lý dự án.
//   POST api/QuanLyDuAn/nhatky-thaotac { Id } → [{ Id, HanhDong, NoiDung (JSON), Nguoi, Ten, NguoiThat, NgayTao }] mới nhất trước, tối đa 200.
//   Quyền XEM màn Quản lý dự án (dùng chung) + trong phạm vi dự án (ChanNgoaiPhamVi). Người không xem được hợp đồng:
//   bỏ phần số liệu hợp đồng (SUA_HOPDONG chỉ còn «đã sửa hợp đồng», THEM bỏ khối HopDong). Chỉ đọc.
public partial class QuanLyDuAnController
{
    public class NhatKyThaoTacRequest { public Guid Id { get; set; } }

    [HttpPost, Route("nhatky-thaotac")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult NhatKyThaoTac([FromBody] NhatKyThaoTacRequest request)
    {
        try
        {
            if (request == null || request.Id == Guid.Empty) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Thiếu dự án."));
            var chanPV = ChanNgoaiPhamVi(request.Id); if (chanPV != null) return chanPV;
            bool xemHD = CanViewProjectContract(HttpContext);
            var ds = new List<object>();
            var enc = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand(@"IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_THAOTAC_LOG') IS NULL SELECT TOP 0 CAST(0 AS BIGINT) Id, '' HanhDong, N'' NoiDung, N'' Nguoi, N'' Ten, N'' NguoiThat, GETDATE() NgayTao
ELSE SELECT TOP 200 l.Id, l.HanhDong, l.NoiDung, l.Nguoi,
       COALESCE(ns.HoTen, l.Nguoi) AS Ten, l.NguoiThat, l.NgayTao
FROM dbo.DUAN_QUANLYDUAN_THAOTAC_LOG l
OUTER APPLY (SELECT TOP 1 t.NhanSuId FROM dbo.TAIKHOAN t WHERE t.UserName = l.Nguoi AND ISNULL(t.IsDeleted, 0) = 0) tk
LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = tk.NhanSuId
WHERE l.DuAnId = @d
ORDER BY l.NgayTao DESC, l.Id DESC", cn) { CommandTimeout = 30 };
            cmd.Parameters.Add("@d", SqlDbType.UniqueIdentifier).Value = request.Id;
            using var rd = cmd.ExecuteReader();
            while (rd.Read())
            {
                string hd = rd.GetString(1);
                string? nd = rd.IsDBNull(2) ? null : rd.GetString(2);
                bool daAn = false;
                if (!xemHD && nd != null)
                {
                    if (hd == "SUA_HOPDONG") { nd = null; daAn = true; }
                    else
                    {
                        try { var o = JObject.Parse(nd); if (o.Remove("HopDong")) daAn = true; nd = o.ToString(Newtonsoft.Json.Formatting.None); }
                        catch { nd = null; daAn = true; }
                    }
                }
                ds.Add(new
                {
                    Id = rd.GetInt64(0), HanhDong = hd, NoiDung = nd, DaAnHopDong = daAn,
                    Nguoi = rd.IsDBNull(3) ? null : rd.GetString(3), Ten = rd.IsDBNull(4) ? null : rd.GetString(4),
                    NguoiThat = rd.IsDBNull(5) ? null : rd.GetString(5), NgayTao = rd.GetDateTime(6)
                });
            }
            return Ok(new ApiOkResponse(ds));
        }
        catch (Exception e)
        {
            LogError(Nguoi(HttpContext) + " / nhatky-thaotac", e);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
        }
    }
}
