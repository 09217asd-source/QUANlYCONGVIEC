using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Controllers;
using Microsoft.AspNetCore.Mvc.Filters;
using MODELS.COMMON;
using Newtonsoft.Json;
using REPONSITORY.HETHONG;
using REPONSITORY.HETHONG.CAIDATBAOMAT;
using REPONSITORY.HETHONG.TAIKHOAN;
using System.Net;
using System.Reflection;

namespace BE.Helper
{
    public class SercurityFilter : IActionFilter
    {
        private IConfiguration _config;
        private ICAIDATBAOMATService _caiDatService;
        private ICacheService _cacheService;

        // Nhớ kết quả soi thuộc tính và danh sách chặn: lệnh nào cũng đi qua đây
        private static readonly System.Collections.Concurrent.ConcurrentDictionary<MethodInfo, bool> _coQuyen = new();
        private static string _chanChu = ""; private static List<string> _chanDs = new();

        public SercurityFilter(IConfiguration config, ICacheService cacheService, ICAIDATBAOMATService caiDatService)
        {
            _caiDatService = caiDatService;
            _config = config;
            _cacheService = cacheService;
        }

        public void OnActionExecuting(ActionExecutingContext context)
        {
            try
            {
                if (!_coQuyen.GetOrAdd((context.ActionDescriptor as ControllerActionDescriptor).MethodInfo, m => m.GetCustomAttributes<AttributePermission>().Any())) throw new Exception("Không có quyền truy cập");

                var controllerName = ((Microsoft.AspNetCore.Mvc.Controllers.ControllerActionDescriptor)context.ActionDescriptor).ControllerName.ToLower();
                //CHECK LICENSE — 06/12/2026: chủ dự án «Bỏ hết license cũ» (cờ IsCheckLicense + mã đăng ký License:Lic / ENCRYPT.License đã gỡ).
                // Bản quyền chỉ còn kiểm thẳng từ Google Apps Script (REPONSITORY/HETHONG/BanQuyenService.cs): Google bảo chặn (EXPIRED / LOCKED …)
                // thì từ chối; PENDING / localhost / lỗi phía script → cho qua. License:Key + ENCRYPT.dll cũng đã bỏ (06/12, chuỗi kết nối «sb1:» — CORE/REPONSITORY/KETNOIDB).
                // Luôn cho qua: controller license, api …/banquyen-*, lệnh [AllowAnonymous] (đăng nhập, chấm công QR công khai, webhook).
                var bqDuongDan = context.HttpContext.Request.Path.Value ?? "";
                var bqMienTru = controllerName.Contains("license") || bqDuongDan.Contains("/banquyen-", StringComparison.OrdinalIgnoreCase)
                    || context.ActionDescriptor.EndpointMetadata.OfType<Microsoft.AspNetCore.Authorization.IAllowAnonymous>().Any();
                if (!bqMienTru)
                {
                    // FE thường gọi BE qua localhost → KHÔNG dùng Host của BE (sẽ luôn «bỏ qua localhost»); tên miền + localhost do FE middleware kiểm
                    var bqHost = context.HttpContext.Request.Headers["X-SB-Host"].ToString();
                    var bq = context.HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.IBanQuyenService>().DanhGia(bqHost);
                    if (!bq.BoQua && bq.Enforce && !bq.ChoPhep) throw new Exception("Bản quyền phần mềm: " + bq.LyDo);
                }

                #region BLOCK IP
                //LAY DANH SACH BLOCK IP
                List<string> blockIps = new List<string>();
                string cacheBLOCKIP = _cacheService.Get<string>("BLOCKIP");
                if (string.IsNullOrEmpty(cacheBLOCKIP))
                {
                    var blockIPResponse = _caiDatService.GetListBlockIP(new MODELS.GetAllRequest());
                    if (!blockIPResponse.Error)
                    {
                        _cacheService.Set("BLOCKIP", JsonConvert.SerializeObject(blockIPResponse.Data), 60);
                        blockIps = blockIPResponse.Data;
                    }
                    else
                    {
                        throw new Exception();
                    }
                }
                else
                {
                    if (!ReferenceEquals(cacheBLOCKIP, _chanChu)) { _chanDs = JsonConvert.DeserializeObject<List<string>>(cacheBLOCKIP) ?? new(); _chanChu = cacheBLOCKIP; }
                    blockIps = _chanDs;
                }

                //CHECK BLOCK IP, DOMAIN
                var host = context.HttpContext.Request.Host.Host;
                var ip = blockIps.Count == 0 ? Array.Empty<string>() : TraIp(host);
                var existIPBlock = blockIps.Find(x => x.Equals(host) || Array.Exists(ip, c => c.Equals(x)));
                if (existIPBlock != null)
                {
                    throw new Exception("IP, Domain đã bị chặn bởi hệ thống");
                }
                #endregion
            }
            catch (Exception ex)
            {
                var _res = new { status = StatusCode.BadRequest, Message = ex.Message, Data = "" };
                context.Result = new JsonResult(_res);
            }
        }
        // Nhớ kết quả tra DNS 10 phút; trước đây tra lại ở mỗi lệnh
        private static readonly System.Collections.Concurrent.ConcurrentDictionary<string, (DateTime Luc, string[] Ip)> _ip = new();
        private static string[] TraIp(string host)
        {
            if (_ip.TryGetValue(host, out var x) && DateTime.UtcNow - x.Luc < TimeSpan.FromMinutes(10)) return x.Ip;
            var ip = Dns.GetHostAddresses(host).Select(y => y.ToString()).ToArray();
            if (_ip.Count > 200) _ip.Clear();
            _ip[host] = (DateTime.UtcNow, ip);
            return ip;
        }

        public void OnActionExecuted(ActionExecutedContext context)
        {
            // Do something after the action executes.
        }
    }

    /// <summary>
    /// Đa đơn vị: mỗi lần mở kết nối CSDL, báo SQL Server biết tài khoản nào đang gọi (SESSION_CONTEXT 'UserId', chỉ đọc).
    /// Row-Level Security (DOCUMENTS/HeThong/da_don_vi.sql) dựa vào đó lọc dữ liệu theo đơn vị đang chọn của tài khoản.
    /// Không có người dùng (đăng nhập, job nền) thì không đặt gì: CSDL trả dữ liệu như cũ.
    /// </summary>
    public class DonViSessionInterceptor : Microsoft.EntityFrameworkCore.Diagnostics.DbConnectionInterceptor
    {
        private readonly IHttpContextAccessor _http;
        public DonViSessionInterceptor(IHttpContextAccessor http) { _http = http; }

        public override System.Data.Common.DbConnection ConnectionCreated(Microsoft.EntityFrameworkCore.Diagnostics.ConnectionCreatedEventData eventData, System.Data.Common.DbConnection result)
        {
            // Bắt sự kiện mở ở chính kết nối: phủ cả trường hợp thư viện tự Open() ngoài EF
            result.StateChange += (s, e) =>
            {
                if (e.CurrentState != System.Data.ConnectionState.Open || s is not System.Data.Common.DbConnection cn) return;
                var claim = _http.HttpContext?.User?.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name);
                if (!Guid.TryParse(claim?.Value, out var userId)) return;
                using var cmd = cn.CreateCommand();
                cmd.CommandText = "IF SESSION_CONTEXT(N'UserId') IS NULL EXEC sys.sp_set_session_context N'UserId', @u, 1; "
                                + "ELSE IF TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')) <> @u THROW 50001, N'Phiên kết nối CSDL lẫn người dùng', 1;";
                var p = cmd.CreateParameter();
                p.ParameterName = "@u";
                p.DbType = System.Data.DbType.Guid;
                p.Value = userId;
                cmd.Parameters.Add(p);
                // 12/12/2026 B3b-2: «làm việc cho đơn vị phụ» (header X-SB-DVTINH) → SESSION_CONTEXT('DonViTinh') nếu tài khoản được phép (lệnh dùng chung KetNoiSql)
                var dvt = _http.HttpContext?.Request?.Headers["X-SB-DVTINH"].FirstOrDefault();
                if (Guid.TryParse(dvt, out var dvId) && dvId != Guid.Empty)
                {
                    cmd.CommandText += " " + DATABASECONNECT.Infrastructure.KetNoiSql.LENH_DONVITINH;
                    var p2 = cmd.CreateParameter(); p2.ParameterName = "@dv"; p2.DbType = System.Data.DbType.Guid; p2.Value = dvId; cmd.Parameters.Add(p2);
                }
                cmd.ExecuteNonQuery();
            };
            return result;
        }
    }

    /// <summary>
    /// 06/12/2026 — NHẬT KÝ TỆP ĐÃ XOÁ: mọi lần EF xoá HẲN dòng ở bảng tệp đính kèm cũ (tên bảng có «DINHKEM», + biểu mẫu NGHIEPVU_HOSOMAU_BIEUMAU)
    /// → ghi 1 dòng vào dbo.HT_TEP_DAXOA (JSON đủ cột, người xoá, ngày xoá) TRƯỚC khi lưu, cùng kết nối / giao dịch của EF.
    /// Không dùng trigger trên bảng EF. Tệp vật lý được chuyển vào Files/_ThungRac (MODELS.COMMON.TepThungRac). Phục hồi: Hồ sơ chung › Thùng rác.
    /// Chưa có bảng HT_TEP_DAXOA hoặc lỗi ghi nhật ký → bỏ qua, không chặn thao tác gốc.
    /// </summary>
    public class TepDaXoaInterceptor : Microsoft.EntityFrameworkCore.Diagnostics.SaveChangesInterceptor
    {
        private readonly IHttpContextAccessor _http;
        private static readonly JsonSerializerSettings _jsonNgay = new() { DateTimeZoneHandling = DateTimeZoneHandling.Unspecified, DateFormatString = "yyyy-MM-dd'T'HH:mm:ss.fff" };   // OPENJSON đọc lại được vào datetime
        public TepDaXoaInterceptor(IHttpContextAccessor http) { _http = http; }
        private static bool LaBangTep(string? bang) => !string.IsNullOrEmpty(bang)
            && (bang.IndexOf("DINHKEM", StringComparison.OrdinalIgnoreCase) >= 0 || string.Equals(bang, "NGHIEPVU_HOSOMAU_BIEUMAU", StringComparison.OrdinalIgnoreCase));

        public override Microsoft.EntityFrameworkCore.Diagnostics.InterceptionResult<int> SavingChanges(Microsoft.EntityFrameworkCore.Diagnostics.DbContextEventData eventData, Microsoft.EntityFrameworkCore.Diagnostics.InterceptionResult<int> result)
        { Ghi(eventData.Context); return result; }
        public override ValueTask<Microsoft.EntityFrameworkCore.Diagnostics.InterceptionResult<int>> SavingChangesAsync(Microsoft.EntityFrameworkCore.Diagnostics.DbContextEventData eventData, Microsoft.EntityFrameworkCore.Diagnostics.InterceptionResult<int> result, CancellationToken cancellationToken = default)
        { Ghi(eventData.Context); return new ValueTask<Microsoft.EntityFrameworkCore.Diagnostics.InterceptionResult<int>>(result); }

        private void Ghi(Microsoft.EntityFrameworkCore.DbContext? db)
        {
            if (db == null) return;
            try
            {
                var ds = new List<object>();
                foreach (var en in db.ChangeTracker.Entries())
                {
                    if (en.State != Microsoft.EntityFrameworkCore.EntityState.Deleted) continue;
                    var bang = Microsoft.EntityFrameworkCore.RelationalEntityTypeExtensions.GetTableName(en.Metadata);
                    if (!LaBangTep(bang)) continue;
                    var d = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase);
                    foreach (var pr in en.Properties)
                        d[Microsoft.EntityFrameworkCore.RelationalPropertyExtensions.GetColumnName(pr.Metadata) ?? pr.Metadata.Name] = pr.OriginalValue;
                    string? Lay(params string[] ks) { foreach (var k in ks) if (d.TryGetValue(k, out var v) && v != null && !string.IsNullOrWhiteSpace(v.ToString())) return v.ToString(); return null; }
                    ds.Add(new { Bang = bang, TepId = Lay("Id"), Ten = Lay("TenFile", "TenTapTin", "TenTep", "TenBieuMau"), Url = Lay("Url", "URL", "DuongDan"), DuLieu = JsonConvert.SerializeObject(d, _jsonNgay) });
                }
                // 06/12/2026: thay tệp (dòng cập nhật, không xoá) — bản cũ do service gửi qua HttpContext.Items (TepThungRac.GhiThayThe)
                var http = _http.HttpContext;
                if (http?.Items[MODELS.COMMON.TepThungRac.KhoaThayThe] is List<Dictionary<string, object?>> thay)
                {
                    http.Items.Remove(MODELS.COMMON.TepThungRac.KhoaThayThe);
                    foreach (var t in thay)
                    {
                        if (t.GetValueOrDefault("DuLieu") is not Dictionary<string, object?> d || !LaBangTep(t.GetValueOrDefault("Bang")?.ToString())) continue;
                        string? Lay(string k) => d.TryGetValue(k, out var v) && v != null && !string.IsNullOrWhiteSpace(v.ToString()) ? v.ToString() : null;
                        ds.Add(new { Bang = t["Bang"]!.ToString(), TepId = Lay("Id"), TraId = t.GetValueOrDefault("TraId")?.ToString(), Ten = (Lay("TenFile") ?? "Tệp") + " (bản cũ — đã thay)", Url = Lay("Url"), DuLieu = JsonConvert.SerializeObject(d, _jsonNgay) });
                    }
                }
                if (ds.Count == 0) return;
                var nguoi = (_http.HttpContext?.User?.Identity?.Name ?? "system").Trim();
                Microsoft.EntityFrameworkCore.RelationalDatabaseFacadeExtensions.ExecuteSqlRaw(db.Database,
                    // 06/12/2026: dự án của tệp (tra vw_HT_HOSO_TEP lúc dòng còn trong DB) ghi vào JSON khoá «__DuAnId» → Thùng rác lọc theo dự án (phục hồi bỏ qua khoá này)
                    @"IF OBJECT_ID('dbo.HT_TEP_DAXOA') IS NULL RETURN;
IF OBJECT_ID('dbo.vw_HT_HOSO_TEP') IS NOT NULL
    INSERT dbo.HT_TEP_DAXOA (Bang, TepId, TenFile, DuongDan, DuLieu, NguoiXoa)
    SELECT x.Bang, TRY_CONVERT(UNIQUEIDENTIFIER, x.TepId), x.Ten, x.Url,
           CASE WHEN COALESCE(da.DuAnId, hs.DuAnId) IS NULL THEN x.DuLieu ELSE JSON_MODIFY(x.DuLieu, '$.__DuAnId', CAST(COALESCE(da.DuAnId, hs.DuAnId) AS NVARCHAR(36))) END, {1}
    FROM OPENJSON({0}) WITH (Bang SYSNAME '$.Bang', TepId NVARCHAR(50) '$.TepId', TraId NVARCHAR(50) '$.TraId', Ten NVARCHAR(1000) '$.Ten', Url NVARCHAR(2000) '$.Url', DuLieu NVARCHAR(MAX) '$.DuLieu') x
    OUTER APPLY (SELECT TOP 1 v.DuAnId FROM dbo.vw_HT_HOSO_TEP v WHERE v.TepId = COALESCE(TRY_CONVERT(UNIQUEIDENTIFIER, x.TraId), TRY_CONVERT(UNIQUEIDENTIFIER, x.TepId)) AND v.DuAnId IS NOT NULL) da
    -- 06/12/2026: tệp Hồ sơ dự án (view không có) → dự án theo hồ sơ cha (LienKetId)
    OUTER APPLY (SELECT TOP 1 h.DuAnId FROM dbo.DUAN_HOSODUAN h WHERE x.Bang = N'DUAN_HOSODUAN_TEPDINHKEM' AND h.Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(x.DuLieu, '$.LienKetId'))) hs;
ELSE
    INSERT dbo.HT_TEP_DAXOA (Bang, TepId, TenFile, DuongDan, DuLieu, NguoiXoa)
    SELECT Bang, TRY_CONVERT(UNIQUEIDENTIFIER, TepId), Ten, Url, DuLieu, {1}
    FROM OPENJSON({0}) WITH (Bang SYSNAME '$.Bang', TepId NVARCHAR(50) '$.TepId', Ten NVARCHAR(1000) '$.Ten', Url NVARCHAR(2000) '$.Url', DuLieu NVARCHAR(MAX) '$.DuLieu');",
                    JsonConvert.SerializeObject(ds), nguoi);
            }
            catch { /* nhật ký lỗi → không chặn xoá */ }
        }
    }
}
