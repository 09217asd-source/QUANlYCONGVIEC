using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using Newtonsoft.Json;
using System;
using System.Data;
using System.Text.Json;

namespace BE.Controllers.DUAN;

// 13/12/2026 — ẢNH ĐẠI DIỆN (avatar) DỰ ÁN — dbo.sp_DUAN_AnhDaiDien (DOCUMENTS/DuAn/duan_anhdaidien_13-12.sql), bảng phụ, không ALTER DUAN_QUANLYDUAN.
//   anh-ds        {Ids:[…], Biet:{id:phien}}     chỉ cần đăng nhập (ảnh hiện ở mọi màn có dự án; SP nối DUAN_QUANLYDUAN nên RLS đa đơn vị vẫn áp)
//   anh-ls        {DuAnId}                       quyền XEM màn Quản lý dự án hoặc người chủ trì
//   anh-quyen     {DuAnId}                       quyền CẬP NHẬT Quản lý dự án hoặc người chủ trì (ngoại lệ ChuTriQuyen — admin chỉnh ở «Quyền người chủ trì»)
//   anh-ghi-luu / anh-ghi-go / anh-ghi-phuchoi    cùng quyền CẬP NHẬT như trên — tham số khoá là DuAnId (không đặt tên «Id» để cổng chủ trì hiểu đúng dự án)
public partial class QuanLyDuAnController
{
    private IActionResult AnhGoi(string lenh, JsonElement body)
    {
        try
        {
            var json = body.ValueKind == JsonValueKind.Object ? body.GetRawText() : "{}";
            if (json.Length > 600_000) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Ảnh quá lớn."));
            var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand("dbo.sp_DUAN_AnhDaiDien", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 30 };
            cmd.Parameters.Add("@Lenh", SqlDbType.VarChar, 20).Value = lenh;
            cmd.Parameters.Add("@Nguoi", SqlDbType.NVarChar, 100).Value = HttpContext.User.Identity?.Name ?? "";
            cmd.Parameters.Add("@Json", SqlDbType.NVarChar, -1).Value = json;
            var js = Convert.ToString(cmd.ExecuteScalar()) ?? "";
            return Ok(new ApiOkResponse(string.IsNullOrWhiteSpace(js) ? null : JsonConvert.DeserializeObject(js)));
        }
        catch (SqlException ex) when (ex.Number == 2812)   // SQL chưa chạy → không vỡ màn (ds rỗng)
        {
            return lenh == "ds" ? Ok(new ApiOkResponse(Array.Empty<object>())) : Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng ảnh đại diện dự án chưa được cài trên CSDL."));
        }
        catch (SqlException ex) when (ex.Number >= 50000)
        {
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
        catch (Exception ex)
        {
            LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi AnhDaiDien " + lenh), ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
        }
    }

    [HttpPost, Route("anh-ds")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult AnhDs([FromBody] JsonElement body) => AnhGoi("ds", body);

    [HttpPost, Route("anh-ls")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult AnhLs([FromBody] JsonElement body) => AnhGoi("ls", body);

    [HttpPost, Route("anh-quyen")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult AnhQuyen([FromBody] JsonElement body) => Ok(new ApiOkResponse(new { Co = 1 }));

    [HttpPost, Route("anh-ghi-luu")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult AnhLuu([FromBody] JsonElement body) => AnhGoi("luu", body);

    [HttpPost, Route("anh-ghi-go")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult AnhGo([FromBody] JsonElement body) => AnhGoi("go", body);

    [HttpPost, Route("anh-ghi-phuchoi")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult AnhPhucHoi([FromBody] JsonElement body) => AnhGoi("phuchoi", body);
}
