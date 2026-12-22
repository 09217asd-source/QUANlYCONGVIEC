using BE;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Http.Features;
using Microsoft.AspNetCore.Mvc;
using Microsoft.IdentityModel.Tokens;
using REPONSITORY.HETHONG;
using System.Text;

// 06/12/2026 — sinh chuỗi kết nối mã hoá «sb1:…» cho appsettings.json (thay ENCRYPT.dll + License:Key):
//   dotnet BE.dll --ma-hoa-ket-noi "<connection string>"
//   (đặt biến môi trường SB_DB_KEY trước nếu dùng khoá riêng; không đặt → khoá nhúng sẵn). In ra rồi thoát, không chạy web.
if (args.Length >= 2 && args[0] == "--ma-hoa-ket-noi")
{
    var maHoa = new ENCRYPT.EncryptDecrypt();
    var ma = maHoa.EncryptText(args[1]);
    if (maHoa.DecryptText(ma) != args[1]) { Console.Error.WriteLine("Lỗi: giải mã lại không khớp."); return; }
    Console.WriteLine(ma);
    return;
}

// 06/12/2026 — giải chuỗi «sb1:…» (vd khối dự phòng chú thích trong appsettings.json để quay lại bản cũ): dotnet BE.dll --giai-ma-ket-noi "sb1:..."
//   Cần cùng khoá lúc mã hoá (SB_DB_KEY của máy chủ, không đặt → khoá nhúng). In ra rồi thoát.
if (args.Length >= 2 && args[0] == "--giai-ma-ket-noi")
{
    // DecryptText = đúng hàm BE dùng lúc khởi động: chuỗi thường / «sb1:» / «sb2:» / dạng cũ ENCRYPT.dll (khoá License:Key = tham số 3, bỏ trống → khoá cũ nhúng; chỉ Windows)
    try { Console.WriteLine(new ENCRYPT.EncryptDecrypt(null, args.Length >= 3 ? args[2] : null).DecryptText(args[1])); }
    catch (Exception e) { Console.Error.WriteLine("Lỗi: " + e.Message); }
    return;
}

// 11/12/2026 — CỔNG ĐIỀU PHỐI cập nhật không gián đoạn (BE/Helper/CapNhat/CongDieuPhoi.cs): "CapNhat:CheDo": "CongDieuPhoi" / --cong-dieu-phoi
//   → tiến trình này chỉ làm cổng YARP + quản trị cập nhật, tự sinh tiến trình con BE/FE từ App_Data/Releases. Không bật → chạy như cũ.
// 12/12/2026 — dựng bản gốc cho cổng điều phối / dọn bản dựng dở (chạy tay trên máy chủ, không đụng IIS): dotnet BE.dll --dung-ban-goc | --don-ban-do-dang
if (args.Length >= 1 && (args[0] == "--dung-ban-goc" || args[0] == "--don-ban-do-dang")) { Environment.ExitCode = await BE.Helper.CapNhat.CongDieuPhoi.DongLenhAsync(args); return; }
if (BE.Helper.CapNhat.CongDieuPhoi.BatCheDo(args)) { BE.Helper.CapNhat.CongDieuPhoi.Chay(args); return; }

// Nhiều người vào cùng lúc: có sẵn luồng thì không phải chờ tăng dần từng luồng
ThreadPool.GetMinThreads(out var luongMin, out var ioMin);
ThreadPool.SetMinThreads(Math.Max(luongMin, 200), Math.Max(ioMin, 200));

var builder = WebApplication.CreateBuilder(args);
IConfiguration configuration = builder.Configuration;

#region Regist key ASPOSE
BE.Helper.License.SetLicense(BE.Helper.License.AsposeLicenseType.Word);
BE.Helper.License.SetLicense(BE.Helper.License.AsposeLicenseType.Excel);
BE.Helper.License.SetLicense(BE.Helper.License.AsposeLicenseType.PDF);
BE.Helper.License.SetLicense(BE.Helper.License.AsposeLicenseType.BarCode);
#endregion

// Add services to the container.

builder.Services.AddControllers();
// Learn more about configuring Swagger/OpenAPI at https://aka.ms/aspnetcore/swashbuckle
builder.Services.AddEndpointsApiExplorer();
// Hai lớp lồng nhau có thể cùng tên, ví dụ KhoTepToiUu.YeuCau và CatKhoDonDep.YeuCau.
static string SwaggerSchemaId(Type type)
{
    if (type.IsArray) return SwaggerSchemaId(type.GetElementType()!) + "Array";
    var name = (type.FullName ?? type.Name).Split('`')[0].Replace('+', '.');
    return type.IsGenericType
        ? name + "_" + string.Join("_", type.GetGenericArguments().Select(SwaggerSchemaId))
        : name;
}
builder.Services.AddSwaggerGen(options => options.CustomSchemaIds(SwaggerSchemaId));

var cfgCors = builder.Configuration;
builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowSpecificOrigin",
        builder =>
        {
            // 14/12/2026 (Đợt 0): danh sách nguồn được gọi BE từ trình duyệt (SignalR /notificationHub) — "BaoMat:CorsNguon": "https://smart.sjob.vn,http://192.168.x.x:port"
            // (hoặc biến môi trường BaoMat__CorsNguon). Để trống = như cũ (mọi nguồn) — BE xác thực bằng JWT ở header nên trang lạ không mượn được phiên.
            var sbNguon = (cfgCors["BaoMat:CorsNguon"] ?? "").Split(new[] { ',', ';', ' ' }, StringSplitOptions.RemoveEmptyEntries)
                .Select(x => x.Trim().TrimEnd('/')).ToHashSet(StringComparer.OrdinalIgnoreCase);
            builder
            .AllowAnyHeader()
            .AllowAnyMethod()
            .AllowCredentials().SetIsOriginAllowed(nguon => sbNguon.Count == 0 || sbNguon.Contains((nguon ?? "").TrimEnd('/')));
        });
});

//MY CONFIG
builder.Logging.ClearProviders();
builder.Logging.AddLog4Net();
builder.Services.Config(configuration);
// 04/12/2026: hậu kiểm & tổng hợp công chấm công nhanh (thời vụ) định kỳ (mặc định 60 phút) — BE/Helper/ChamNhanhHauKiemService.cs; tắt: "ChamNhanh:HauKiem:Bat": false
builder.Services.AddHostedService<BE.Helper.ChamNhanhHauKiemService>();
// 14/12/2026: Claude hỗ trợ công việc — cảnh báo khai trùng + tóm tắt tuần gửi trưởng phòng (BE/Helper/AiCongViecService.cs, SQL ai_congviec_trung_tomtat_14-12.sql); tắt: "AiCongViec:Bat": false
builder.Services.AddHostedService<BE.Helper.AiCongViecService>();
// 16/12/2026: đánh giá hằng ngày người quản lý chấm công dự án — tính điểm ngày, khen tuần + cộng KPI + vinh danh, bản tin thứ Hai, lời khen AI (BE/Helper/QlccDeuDanService.cs, SQL qlcc_deudan_hangngay_16-12.sql); tắt: "QlccDeuDan:Bat": false
builder.Services.AddHostedService<BE.Helper.QlccDeuDanService>();
// 15/12/2026: chốt số đo «Sử dụng theo đơn vị» mỗi đêm + tính bù (BE/Helper/LuuTru/DonViSuDungApi.cs); tắt: "DonViSuDung:Bat": false
builder.Services.AddHostedService<BE.Helper.LuuTru.DonViSuDungJob>();
builder.Services.AddSignalR();
builder.Services.AddMemoryCache();
builder.Services.Configure<ApiBehaviorOptions>(options => { options.SuppressModelStateInvalidFilter = true; });

builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
.AddJwtBearer(options =>
{
    options.TokenValidationParameters = new TokenValidationParameters
    {
        ValidateIssuer = true,
        ValidateAudience = true,
        ValidateLifetime = true,
        ValidateIssuerSigningKey = true,
        ValidIssuer = builder.Configuration["Jwt:Issuer"],
        ValidAudience = builder.Configuration["Jwt:Issuer"],
        IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(builder.Configuration["Jwt:Key"]))
    };
});

builder.Services.AddSession(options =>
{
    options.Cookie.Name = ".AspNetCore.Session.QUANLYDUAN";
});

builder.Services.Configure<FormOptions>(options =>
{
    options.ValueCountLimit = int.MaxValue;            // Tăng số lượng key/value cho phép
    options.ValueLengthLimit = int.MaxValue;           // Tăng độ dài mỗi value
    options.MultipartBodyLengthLimit = long.MaxValue;       // Nếu bạn dùng form upload
});

// 11/12/2026 — tắt êm 30 giây + (tiến trình con) khoá bảo vệ dùng chung — BE/Helper/CapNhat/HeThongDiemCuoi.cs
BE.Helper.CapNhat.HeThongDiemCuoi.CauHinh(builder, "BE");

// 16/12/2026 — kho tệp thông minh (nén theo luồng + chống trùng SHA-256): ISmartFileStorageService cho mã mới cần lưu tệp theo cách mới
builder.Services.AddSingleton<BE.Helper.KhoTep.ISmartFileStorageService>(sp => new BE.Helper.KhoTep.KhoTepThongMinh(
    sp.GetRequiredService<IWebHostEnvironment>().WebRootPath ?? Path.Combine(sp.GetRequiredService<IWebHostEnvironment>().ContentRootPath, "wwwroot"),
    new BE.Helper.CapNhat.CapNhatSql(builder.Configuration).ChuoiKetNoi));
var app = builder.Build();

// 12/12/2026 — đa đơn vị: kết nối SQL tự mở (DATABASECONNECT.Infrastructure.KetNoiSql.Tao) gắn người gọi như bộ chặn EF DonViSessionInterceptor
{
    var httpNguoiGoi = app.Services.GetRequiredService<Microsoft.AspNetCore.Http.IHttpContextAccessor>();
    DATABASECONNECT.Infrastructure.KetNoiSql.NguoiGoi = () =>
    {
        var claim = httpNguoiGoi.HttpContext?.User?.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name);
        return Guid.TryParse(claim?.Value, out var id) ? id : null;
    };
    // 12/12/2026 B3b-2: làm việc cho đơn vị phụ — BE chỉ đặt ngữ cảnh khi tài khoản được phép (KetNoiSql.LENH_DONVITINH)
    DATABASECONNECT.Infrastructure.KetNoiSql.DonViTinh = () =>
        Guid.TryParse(httpNguoiGoi.HttpContext?.Request?.Headers["X-SB-DVTINH"].FirstOrDefault(), out var dv) && dv != Guid.Empty ? dv : null;
}

// 11/12/2026 — /health (tiến trình + SQL), /version, /__sb/tat (tắt êm theo lệnh cổng) — đặt đầu chuỗi xử lý
BE.Helper.CapNhat.HeThongDiemCuoi.DungDau(app);

app.UseCors("AllowSpecificOrigin");

/* 06/12/2026 — TỆP ĐÍNH KÈM ĐỌC ĐƯỢC DÙ TÊN LẠ:
   (1) tên tiếng Việt lưu dạng Unicode tổ hợp (NFD — tải lên từ Mac) / dựng sẵn (NFC) khác dạng trên ổ đĩa → thử dạng còn lại;
   (2) đuôi tệp UseStaticFiles mặc định không phục vụ (.7z, .heic, .dwg, .msg…) → bổ sung kiểu nội dung. */
var kieuTepTinh = new Microsoft.AspNetCore.StaticFiles.FileExtensionContentTypeProvider();
foreach (var (duoiTep, kieuTep) in new[] { (".7z", "application/x-7z-compressed"), (".heic", "image/heic"), (".heif", "image/heif"), (".dwg", "application/acad"), (".dxf", "application/dxf"), (".msg", "application/vnd.ms-outlook"), (".eml", "message/rfc822"), (".md", "text/markdown"), (".odt", "application/vnd.oasis.opendocument.text"), (".odp", "application/vnd.oasis.opendocument.presentation"), (".srt", "application/x-subrip"), (".vtt", "text/vtt"), (".jfif", "image/jpeg"), (".flac", "audio/flac"), (".opus", "audio/ogg"), (".mkv", "video/x-matroska"), (".log", "text/plain") })
    if (!kieuTepTinh.Mappings.ContainsKey(duoiTep)) kieuTepTinh.Mappings[duoiTep] = kieuTep;
app.Use(async (ctx, next) =>
{
    var p = ctx.Request.Path.Value;
    if (!string.IsNullOrEmpty(p) && p.StartsWith("/Files/", StringComparison.OrdinalIgnoreCase) && (HttpMethods.IsGet(ctx.Request.Method) || HttpMethods.IsHead(ctx.Request.Method)))
    {
        var kho = app.Environment.WebRootFileProvider;
        if (!kho.GetFileInfo(p).Exists)
            foreach (var dang in new[] { System.Text.NormalizationForm.FormC, System.Text.NormalizationForm.FormD })
            {
                string khac; try { khac = p.Normalize(dang); } catch { continue; }
                if (khac != p && kho.GetFileInfo(khac).Exists) { ctx.Request.Path = new PathString(khac); break; }
            }
    }
    await next();
});
// 12/12/2026 — /Files/… sau đăng nhập (appsettings «TepSauDangNhap:CheDo» Tat | GhiNhatKy (mặc định) | Chan) — BE/Helper/TepSauDangNhap.cs
BE.Helper.TepSauDangNhap.Dung(app);
app.Lifetime.ApplicationStopping.Register(() => BE.Helper.TepSauDangNhap.XaGhi(app.Environment));
/* 12/12/2026 — vá lỗ hổng tệp (DOCUMENTS/RaSoat_TongThe_12-12.md mục 1.4, bước tạm trước khi đưa tệp ra sau đăng nhập):
   (1) không phục vụ tệp chạy được (.exe/.dll/.bat/.ps1…) — xoá khỏi bảng kiểu nội dung → 404;
   (2) tệp có thể chạy kịch bản khi mở trên trình duyệt (.html/.svg/.xml/.js…) → ép tải về + CSP sandbox, không chạy như trang của BE (XSS lưu trữ);
   (3) mọi tệp tĩnh: X-Content-Type-Options nosniff (trình duyệt không đoán lại kiểu). */
foreach (var duoiCam in new[] { ".exe", ".dll", ".com", ".bat", ".cmd", ".ps1", ".vbs", ".msi", ".scr", ".hta", ".jar", ".config" })
    kieuTepTinh.Mappings.Remove(duoiCam);
var duoiChayKichBan = new HashSet<string>(StringComparer.OrdinalIgnoreCase) { ".html", ".htm", ".xhtml", ".shtml", ".svg", ".svgz", ".xml", ".xsl", ".js", ".mjs", ".swf" };
// 16/12/2026 — kho tệp thông minh: tệp đã tối ưu («x.pdf.sbz» → Files/__khotep) phục vụ bằng giải nén theo luồng, ETag sha256 / 304, /files/view|download/{Id} — BE/Helper/KhoTep
BE.Helper.KhoTep.KhoTepPhucVu.Dung(app, kieuTepTinh, duoiChayKichBan, new BE.Helper.CapNhat.CapNhatSql(app.Configuration).ChuoiKetNoi);
app.UseStaticFiles(new StaticFileOptions
{
    ContentTypeProvider = kieuTepTinh,
    OnPrepareResponse = x =>
    {
        var h = x.Context.Response.Headers;
        h["X-Content-Type-Options"] = "nosniff";
        if (duoiChayKichBan.Contains(Path.GetExtension(x.File.Name)))
        {
            h["Content-Security-Policy"] = "sandbox; default-src 'none'";
            h["Content-Disposition"] = "attachment; filename*=UTF-8''" + Uri.EscapeDataString(x.File.Name);
        }
    }
});

// SET CULTURES
var supportedCultures = new[] { "vi-VN" };
var localizationOptions = new RequestLocalizationOptions().SetDefaultCulture(supportedCultures[0])
    .AddSupportedCultures(supportedCultures)
    .AddSupportedUICultures(supportedCultures);

// Configure the HTTP request pipeline.
if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
    app.MapGet("/api", () => Results.LocalRedirect("~/swagger/index.html")).ExcludeFromDescription();
}

app.UseHttpsRedirection();

app.UseAuthentication();
app.UseAuthorization();
// 12/12/2026 — tài khoản bị khoá / nhân sự nghỉ việc: mọi lệnh mang JWT bị từ chối 401 trong ≤ 30 giây (BE/Helper/KiemPhienTaiKhoan.cs).
//   ĐẶT SAU UseAuthorization (đã có danh tính) và TRƯỚC «làm thay» (xét người thật). Công tắc ở Cấu hình chung › Đăng nhập Google; lỗi CSDL → cho qua.
app.UseMiddleware<BE.Helper.KiemPhienTaiKhoanMiddleware>();
// 06/12/2026 — uỷ quyền «làm thay» (header X-SB-LAMTHAY): kiểm uỷ quyền, đổi danh tính lệnh sang người uỷ quyền, ghi nhật ký — BE/Helper/UyQuyenLamThay.cs — ĐẶT SAU UseAuthorization: BaseController có [Authorize(AuthenticationSchemes=JwtBearer)] nên UseAuthorization xác thực lại và ghi đè ctx.User (đã thử 06/12: đặt trước thì danh tính KHÔNG đổi)
app.UseMiddleware<BE.Helper.UyQuyenLamThayMiddleware>();

app.UseSession();

app.MapHub<NotificationHub>("/notificationHub");

app.MapControllers();
// 11/12/2026 — API quản trị cập nhật /api/system/updates/… (chế độ trực tiếp IIS: tải lên / kiểm tra / sửa tệp; cài không gián đoạn cần cổng)
BE.Helper.CapNhat.HeThongDiemCuoi.GanApi(app);
// 15/12/2026 — «Kho lưu trữ & Hiệu năng máy chủ» Đợt 1 chỉ đọc: /api/system/kholuutru/… (BE/Helper/LuuTru, thiết kế DOCUMENTS/HeThong/ThietKe_LuuTru_DiDong_GiamSatMayChu_15-12.md)
BE.Helper.LuuTru.KhoLuuTruApi.Map(app, new BE.Helper.CapNhat.CapNhatSql(app.Configuration).ChuoiKetNoi);
// 17/12/2026: «Môi trường .NET» (chỉ đọc, chuẩn bị nâng cấp .NET 10) — BE/Helper/LuuTru/MoiTruongNetApi.cs
BE.Helper.LuuTru.MoiTruongNetApi.Map(app);
// 15/12/2026: «Sử dụng theo đơn vị» (đo để kiểm soát cho thuê dịch vụ dùng chung) — BE/Helper/LuuTru/DonViSuDungApi.cs
BE.Helper.LuuTru.DonViSuDungApi.Map(app, new BE.Helper.CapNhat.CapNhatSql(app.Configuration).ChuoiKetNoi);

// Dựng sẵn mô hình dữ liệu và mở kết nối lúc khởi động: người đăng nhập đầu tiên không phải chờ
app.Lifetime.ApplicationStarted.Register(() => Task.Run(() =>
{
    try
    {
        using var pham = app.Services.CreateScope();
        var db = pham.ServiceProvider.GetRequiredService<ENTITIES.DBContent.QUANLYDUAN_2024Context>();
        db.TAIKHOANs.Select(x => x.Id).FirstOrDefault();
        pham.ServiceProvider.GetService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>();
        pham.ServiceProvider.GetService<REPONSITORY.DUAN.QUANLYCONGVIEC.IQUANLYCONGVIECService>();
    }
    catch (Exception) { }
}));

app.Run();
