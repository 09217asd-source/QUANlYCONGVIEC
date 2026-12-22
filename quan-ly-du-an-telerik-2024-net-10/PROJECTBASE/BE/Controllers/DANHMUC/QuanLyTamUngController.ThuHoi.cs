using System.Data;
using System.Text.Json;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using REPONSITORY.KETOAN;

namespace BE.Controllers.DANHMUC;

// 16/12/2026 — «Tạm ứng và thu hồi»: dbo.sp_TC_TamUng_ThuHoi (DOCUMENTS/TaiChinh/tc_tamung_thuhoi_16-12.sql).
// Người = token; thủ tục tự kiểm ai được xem / gửi / xác nhận / gia hạn. Trả về mọi bảng kết quả theo thứ tự: [[dòng…], [dòng…], …].
public partial class QuanLyTamUngController
{
    private static readonly HashSet<string> _thLenh = new(StringComparer.OrdinalIgnoreCase)
        { "ds", "chitiet", "canhbao", "gui", "xacnhan", "tuchoi", "rut", "huy", "giahan", "giahan-xl", "giahan-rut", "nhac", "quydinh", "quydinh-luu" };

    private SqlConnection ThMo()
    {
        var enc = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
        var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
        var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
        cn.Open();
        return cn;
    }

    private List<List<Dictionary<string, object?>>> ThGoi(SqlConnection cn, string lenh, string json)
    {
        var nguoi = (User?.Identity?.Name ?? "").Trim();
        if (nguoi.Length == 0) throw new Exception("Vui lòng đăng nhập.");
        using var cmd = new SqlCommand("dbo.sp_TC_TamUng_ThuHoi", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
        cmd.Parameters.Add("@iLenh", SqlDbType.VarChar, 20).Value = lenh;
        cmd.Parameters.Add("@iUser", SqlDbType.NVarChar, 256).Value = nguoi;
        cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = json;
        var bang = new List<List<Dictionary<string, object?>>>();
        using var rd = cmd.ExecuteReader();
        do
        {
            if (rd.FieldCount == 0) continue;
            var ds = new List<Dictionary<string, object?>>();
            while (rd.Read())
            {
                var d = new Dictionary<string, object?>(rd.FieldCount);
                for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                ds.Add(d);
            }
            bang.Add(ds);
        } while (rd.NextResult());
        return bang;
    }

    private IActionResult ThLoi(Exception ex) => Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError,
        ex is SqlException s && s.Errors.Count > 0 ? s.Errors[0].Message : ex.Message));

    [HttpPost, Route("thuhoi/{lenh}")]
    [AttributePermission(Action = ActionType.XEM, Controller = "quanlytamung_thuhoi")]
    public IActionResult ThuHoi(string lenh, [FromBody] JsonElement? r)
    {
        try
        {
            lenh = (lenh ?? "").Trim().ToLowerInvariant();
            if (!_thLenh.Contains(lenh)) throw new Exception("Chức năng không hợp lệ.");
            using var cn = ThMo();
            return Ok(new ApiOkResponse(ThGoi(cn, lenh, r.HasValue && r.Value.ValueKind == JsonValueKind.Object ? r.Value.GetRawText() : "{}")));
        }
        catch (Exception ex) { return ThLoi(ex); }
    }

    /// <summary>Tệp hoá đơn / biên lai của một lần thu hồi (kho KT_DINHKEM, loại TUTH). Lệnh «tep» của thủ tục kiểm người xem / người được thêm;
    /// lệnh theo mã tệp phải đúng tệp của lần thu hồi đó.</summary>
    [HttpPost, Route("thuhoi-tep/{lenh}")]
    [RequestSizeLimit(40_000_000)]
    [AttributePermission(Action = ActionType.XEM, Controller = "quanlytamung_thuhoi")]
    public IActionResult ThuHoiTep(string lenh, [FromBody] KtTienIchRequest r)
    {
        try
        {
            lenh = (lenh ?? "").Trim().ToLowerInvariant();
            if (r?.RefId == null) throw new Exception("Thiếu khoản thu hồi.");
            bool ghi = lenh is "dinh-kem-luu" or "dinh-kem-xoa" or "dinh-kem-phuchoi", theoTep = lenh is "dinh-kem-tai" or "dinh-kem-xoa" or "dinh-kem-phuchoi";
            using (var cn = ThMo())
            {
                ThGoi(cn, "tep", JsonSerializer.Serialize(new { Id = r.RefId, Ghi = ghi }));
                if (theoTep)
                {
                    using var cmd = new SqlCommand("SELECT COUNT(*) FROM dbo.KT_DINHKEM WHERE Id = @id AND RefType = 'TUTH' AND RefId = @ref", cn);
                    cmd.Parameters.Add("@id", SqlDbType.UniqueIdentifier).Value = (object?)r.Id ?? DBNull.Value;
                    cmd.Parameters.Add("@ref", SqlDbType.UniqueIdentifier).Value = r.RefId;
                    if ((int)cmd.ExecuteScalar()! == 0) throw new Exception("Không tìm thấy tệp.");
                }
            }
            r.RefType = "TUTH";
            var kho = HttpContext.RequestServices.GetRequiredService<IKeToanTienIchService>();
            var kq = lenh switch
            {
                "dinh-kem-list" => kho.DinhKemDanhSach(r),
                "dinh-kem-tai" => kho.DinhKemTai(r),
                "dinh-kem-luu" => kho.DinhKemLuu(r),
                "dinh-kem-xoa" => kho.DinhKemXoa(r),
                "dinh-kem-daxoa" => kho.DinhKemDaXoa(r),
                "dinh-kem-phuchoi" => kho.DinhKemPhucHoi(r),
                _ => throw new Exception("Chức năng không hợp lệ.")
            };
            if (kq.Error) throw new Exception(kq.Message);
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (Exception ex) { return ThLoi(ex); }
    }
}
