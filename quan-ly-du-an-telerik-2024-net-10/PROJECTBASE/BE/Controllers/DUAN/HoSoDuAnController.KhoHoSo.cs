using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using Newtonsoft.Json.Linq;

namespace BE.Controllers.DUAN;

// 13/12/2026 — KHO HỒ SƠ DỰ ÁN (Quản lý dự án › Hồ sơ dự án theo hình). SQL DOCUMENTS/DuAn/kho_hoso_duan_13-12.sql (sp_DUAN_KhoHS).
// Danh sách tệp lấy ở quanlyduan/tep-tat-ca (sẵn có, lọc quyền màn gốc); ở đây chỉ thông tin lưu trữ + danh mục + lịch sử + thêm tệp.
// Quyền (mọi quyền là dòng SYS_MENU admin bật / tắt):
//   chức năng = 'hosoduan_khohosoduan' (cấp sẵn theo màn «Hồ sơ dự án») hoặc màn «Hồ sơ dự án»;
//   phạm vi: có Xem chức năng / «Quản lý dự án · Toàn quyền mọi dự án» → mọi dự án; còn lại chỉ dự án mình chủ trì / được phân công / quản lý chấm công;
//   ghi thông tin + thêm tệp: Cập nhật / Thêm chức năng (trong phạm vi) hoặc người chủ trì (quyền chủ trì, dự án mình chủ trì);
//   sửa cây danh mục: Xoá chức năng (cấu hình chung toàn công ty).
public partial class HoSoDuAnController
{
    private const string KHOHS = "hosoduan_khohosoduan";

    private bool KhoCo(params ActionType[] a) => AttributePermission.CoQuyen(HttpContext, KHOHS, a) || AttributePermission.CoQuyen(HttpContext, "hosoduan", a);
    private bool KhoMoiDuAn() => KhoCo(ActionType.XEM) || AttributePermission.CoQuyen(HttpContext, "duan_moiduan", ActionType.XEM);

    [AttributePermission(Action = ActionType.NONE)]   // quyền kiểm bên trong (chức năng Kho hồ sơ ∨ Hồ sơ dự án ∨ phạm vi dự án)
    [HttpPost, Route("khohs")]
    public IActionResult KhoHoSo([FromBody] System.Text.Json.JsonElement? than)
    {
        try
        {
            // 13/12 sửa: BE đọc thân bằng System.Text.Json → tham số JObject luôn rỗng («Lệnh không hợp lệ» trên PROD); nhận JsonElement rồi chuyển
            var r = than is System.Text.Json.JsonElement je && je.ValueKind == System.Text.Json.JsonValueKind.Object ? JObject.Parse(je.GetRawText()) : new JObject();
            var lenh = ((string?)r["Lenh"] ?? "").Trim().ToLowerInvariant();
            var json = r["Json"] as JObject ?? new JObject();
            var nguoi = HttpContext.User.Identity?.Name ?? "";
            var tatCa = KhoMoiDuAn();
            Guid.TryParse((string?)json["DuAnId"], out var duAn);
            bool trongPhamVi() => duAn != Guid.Empty && (tatCa || DuocGiaoQuanLy(duAn));
            string? loi = lenh switch
            {
                "duan" => null,
                "doc" or "ls" => trongPhamVi() ? null : "Bạn chưa có quyền xem hồ sơ dự án này.",
                "luu" or "phuchoi" => (KhoCo(ActionType.CAPNHAT) && trongPhamVi()) || ChuTriQuyen.LaChuTri(HttpContext, duAn, ActionType.CAPNHAT) ? null : "Bạn chưa có quyền cập nhật hồ sơ dự án này.",
                "dm-luu" => KhoCo(ActionType.XOA) ? null : "Chỉ người được giao quản lý danh mục hồ sơ (quyền Xoá «Kho hồ sơ dự án») mới sửa được cây danh mục.",
                _ => "Lệnh không hợp lệ."
            };
            if (loi != null) return Ok(new ApiResponse(false, 403, loi));
            if (lenh == "phuchoi")
            {   // lô phục hồi phải thuộc đúng dự án đang xét quyền
                var lo = Goi("ls", new JObject { ["DuAnId"] = duAn }, nguoi, tatCa)[0];
                if (!lo.Any(x => string.Equals(x.TryGetValue("Lo", out var v) ? Convert.ToString(v) : null, (string?)json["Lo"], StringComparison.OrdinalIgnoreCase))) return Ok(new ApiResponse(false, 403, "Lô không thuộc dự án này."));
            }
            var kq = Goi(lenh, json, nguoi, tatCa);
            return Ok(new ApiOkResponse(new { Bang = kq, Quyen = new { Sua = KhoCo(ActionType.CAPNHAT), Them = KhoCo(ActionType.THEMMOI), DanhMuc = KhoCo(ActionType.XOA), MoiDuAn = tatCa } }));
        }
        catch (Microsoft.Data.SqlClient.SqlException ex) when (ex.Number >= 50000) { return Ok(new ApiResponse(false, 400, ex.Message)); }
        catch (Exception ex) { LogError("hosoduan/khohs", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "hosoduan/khohs: " + ex.Message)); }
    }

    // Thêm tệp: FE đã tải tệp vào thư mục tạm (/Home/UploadFile, FolderName) → chuyển vào Files/HOSODUAN_TEPDINHKEM như màn Hồ sơ dự án cũ → ghi bảng Hồ sơ dự án + thông tin lưu trữ
    [AttributePermission(Action = ActionType.NONE)]
    [HttpPost, Route("khohs-them")]
    public IActionResult KhoHoSoThem([FromBody] System.Text.Json.JsonElement? than)
    {
        try
        {
            // 13/12 sửa: BE đọc thân bằng System.Text.Json → tham số JObject luôn rỗng («Lệnh không hợp lệ» trên PROD); nhận JsonElement rồi chuyển
            var r = than is System.Text.Json.JsonElement je && je.ValueKind == System.Text.Json.JsonValueKind.Object ? JObject.Parse(je.GetRawText()) : new JObject();
            Guid.TryParse((string?)r["DuAnId"], out var duAn);
            var thuMuc = (string?)r["FolderUpload"];
            if (duAn == Guid.Empty || string.IsNullOrWhiteSpace(thuMuc)) return Ok(new ApiResponse(false, 400, "Chưa chọn dự án hoặc chưa có tệp."));
            var duoc = ((KhoCo(ActionType.THEMMOI) || KhoCo(ActionType.CAPNHAT)) && (KhoMoiDuAn() || DuocGiaoQuanLy(duAn))) || ChuTriQuyen.LaChuTri(HttpContext, duAn, ActionType.CAPNHAT);
            if (!duoc) return Ok(new ApiResponse(false, 403, "Bạn chưa có quyền thêm hồ sơ cho dự án này."));
            var tt = r["ThongTin"] as JObject ?? new JObject();
            var teps = new JArray();
            var ds = MODELS.COMMON.CommonFunc.UploadData(Guid.NewGuid(), _webHostEnvironment.WebRootPath, "HOSODUAN_TEPDINHKEM", thuMuc);
            foreach (var f in ds)
            {
                var o = (JObject)tt.DeepClone();
                o["Id"] = f.Id.ToString(); o["TenFile"] = f.TenFile; o["TenMoRong"] = f.TenMoRong; o["DoLon"] = f.DoLon ?? 0; o["Url"] = f.Url;
                if (ds.Count > 1 && o["SoHieu"] != null) o.Remove("SoHieu");   // nhiều tệp một lần: số hiệu để trống, sửa từng tệp sau
                teps.Add(o);
            }
            if (teps.Count == 0) return Ok(new ApiResponse(false, 400, "Không nhận được tệp nào."));
            var kq = Goi("them", new JObject { ["DuAnId"] = duAn, ["Teps"] = teps }, HttpContext.User.Identity?.Name ?? "", true);
            return Ok(new ApiOkResponse(new { Bang = kq, Tep = System.Text.Json.JsonDocument.Parse(teps.ToString(Newtonsoft.Json.Formatting.None)).RootElement }));
        }
        catch (Microsoft.Data.SqlClient.SqlException ex) when (ex.Number >= 50000) { return Ok(new ApiResponse(false, 400, ex.Message)); }
        catch (Exception ex) { LogError("hosoduan/khohs-them", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "hosoduan/khohs-them: " + ex.Message)); }
    }

    // 13/12 sửa: Ok() của BE ghi bằng System.Text.Json → JObject ra «[]»; trả Dictionary thường
    private List<List<Dictionary<string, object?>>> Goi(string lenh, JObject json, string nguoi, bool tatCa)
    {
        var enc = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
        var cfg = HttpContext.RequestServices.GetRequiredService<Microsoft.Extensions.Configuration.IConfiguration>();
        using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
        cn.Open();
        using var cmd = new Microsoft.Data.SqlClient.SqlCommand("dbo.sp_DUAN_KhoHS", cn) { CommandType = System.Data.CommandType.StoredProcedure, CommandTimeout = 60 };
        cmd.Parameters.Add("@Lenh", System.Data.SqlDbType.VarChar, 20).Value = lenh;
        cmd.Parameters.Add("@Json", System.Data.SqlDbType.NVarChar, -1).Value = json.ToString(Newtonsoft.Json.Formatting.None);
        cmd.Parameters.Add("@Nguoi", System.Data.SqlDbType.NVarChar, 256).Value = nguoi;
        cmd.Parameters.Add("@XemTatCa", System.Data.SqlDbType.Bit).Value = tatCa;
        var kq = new List<List<Dictionary<string, object?>>>();
        using var rd = cmd.ExecuteReader();
        do
        {
            var bang = new List<Dictionary<string, object?>>();
            while (rd.Read())
            {
                var o = new Dictionary<string, object?>();
                for (var i = 0; i < rd.FieldCount; i++) o[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                bang.Add(o);
            }
            kq.Add(bang);
        } while (rd.NextResult());
        return kq;
    }
}
