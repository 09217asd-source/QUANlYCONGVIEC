using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.COMMON;
using Newtonsoft.Json;
using System;
using System.Data;

namespace BE.Controllers.DUAN;

// 09/12/2026 — Chi tiết người tham gia cho màn Quản lý dự án (Index 2 cột, cột phải):
//   POST api/QuanLyDuAn/nguoithamgia-chitiet { Id } → { ThanhVien:[...], QuanLyCC:[...] } (dbo.sp_DUAN_NguoiThamGia_ChiTiet).
//   Mỗi người: Id, Ten, PhongBan, Sdt, Cccd, TaiKhoan. Chỉ ĐỌC, quyền XEM dùng chung màn Quản lý dự án.
//   Đối tác đọc riêng qua /QuanLyDuAn/DoiTacApi (sp_DUAN_DOITAC) nên không gộp ở đây.
public partial class QuanLyDuAnController
{
    public class NguoiThamGiaChiTietRequest { public Guid Id { get; set; } }

    [HttpPost, Route("nguoithamgia-chitiet")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult NguoiThamGiaChiTiet([FromBody] NguoiThamGiaChiTietRequest request)
    {
        try
        {
            if (request == null || request.Id == Guid.Empty)
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Thiếu mã dự án."));

            var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand("dbo.sp_DUAN_NguoiThamGia_ChiTiet", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 30 };
            cmd.Parameters.Add("@iDuAnId", SqlDbType.UniqueIdentifier).Value = request.Id;
            var js = Convert.ToString(cmd.ExecuteScalar()) ?? "";
            object data = string.IsNullOrWhiteSpace(js)
                ? new { ThanhVien = Array.Empty<object>(), QuanLyCC = Array.Empty<object>() }
                : JsonConvert.DeserializeObject(js);
            return Ok(new ApiOkResponse(data));
        }
        // SP chưa deploy (2812) → trả rỗng để FE vẫn chạy, không vỡ màn
        catch (SqlException ex) when (ex.Number == 2812)
        {
            return Ok(new ApiOkResponse(new { ThanhVien = Array.Empty<object>(), QuanLyCC = Array.Empty<object>() }));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi NguoiThamGiaChiTiet"), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }
}
