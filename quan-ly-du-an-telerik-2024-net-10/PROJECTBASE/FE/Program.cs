using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Http.Features;
using System.Net;
using System.Text;

var builder = WebApplication.CreateBuilder(args);

Encoding.RegisterProvider(CodePagesEncodingProvider.Instance);

// Trang gọi nhiều API cùng lúc: có sẵn luồng thì không phải chờ tăng dần từng luồng
ThreadPool.GetMinThreads(out var luongMin, out var ioMin);
ThreadPool.SetMinThreads(Math.Max(luongMin, 200), Math.Max(ioMin, 200));

// Nén tệp css, js, svg + (12/12/2026) trang / popup HTML qua FE/Helpers/NenPopup.cs; không nén dữ liệu JSON riêng của người dùng
builder.Services.AddResponseCompression(o =>
{
    o.EnableForHttps = true;
    o.Providers.Add<Microsoft.AspNetCore.ResponseCompression.BrotliCompressionProvider>();
    o.Providers.Add<Microsoft.AspNetCore.ResponseCompression.GzipCompressionProvider>();
    o.MimeTypes = new[] { "text/css", "text/javascript", "application/javascript", "image/svg+xml", "application/vnd.ms-fontobject", "font/ttf", "application/x-font-ttf" };
});
// 12/12/2026: nén thêm mọi trang / popup HTML (nặng 250–430 KB, popup tải lại mỗi lần mở); JSON vẫn không nén — FE/Helpers/NenPopup.cs
builder.Services.AddSingleton<Microsoft.AspNetCore.ResponseCompression.IResponseCompressionProvider, FE.Helpers.NenPopupProvider>();
// Mức nén «Optimal» (br q≈4 / gzip 6) thay «Fastest» mặc định: popup Công việc 301 KB → ~75 KB thay ~107 KB, tốn thêm vài ms máy chủ
builder.Services.Configure<Microsoft.AspNetCore.ResponseCompression.BrotliCompressionProviderOptions>(o => o.Level = System.IO.Compression.CompressionLevel.Optimal);
builder.Services.Configure<Microsoft.AspNetCore.ResponseCompression.GzipCompressionProviderOptions>(o => o.Level = System.IO.Compression.CompressionLevel.Optimal);

// Add services to the container.
builder.Services.AddControllersWithViews();

// 14/12/2026 (Đợt 0 — bảo mật): cookie đăng nhập / phiên chuyển SameSite=None → Lax để trang lạ không gửi được lệnh POST kèm phiên (chống CSRF).
// Liên kết mở từ Zalo / Telegram / email (GET cấp cao nhất) và đăng nhập Google vẫn chạy bình thường.
// Cần quay lại như cũ (vd. nhúng SmartBee trong iframe của tên miền khác): appsettings "BaoMat:CookieSameSite": "None" (hoặc biến môi trường BaoMat__CookieSameSite=None), không cần build lại.
var sbSameSite = (builder.Configuration["BaoMat:CookieSameSite"] ?? "Lax").Trim().ToLowerInvariant() switch
{
    "none" => SameSiteMode.None,
    "strict" => SameSiteMode.Strict,
    _ => SameSiteMode.Lax
};
builder.Services.AddSession(options =>
{
    options.Cookie.SameSite = sbSameSite;
    options.Cookie.SecurePolicy = CookieSecurePolicy.SameAsRequest;
    options.Cookie.IsEssential = true;
});

builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowSpecificOrigin",
        builder =>
        {
            builder.WithOrigins("*").AllowAnyOrigin()
            .AllowAnyHeader()
            .AllowAnyMethod()
            .SetIsOriginAllowed(origin => true) // allow any origin 
            .SetPreflightMaxAge(TimeSpan.FromSeconds(2520));
        });
});

builder.Services.AddMemoryCache();

builder.Services.AddMvc().AddJsonOptions(options =>
{
    options.JsonSerializerOptions.PropertyNamingPolicy = null;
    // Chữ Việt giữ nguyên, không đổi sang \\uXXXX: dữ liệu nhỏ hơn; ký tự < > & vẫn được mã hóa
    options.JsonSerializerOptions.Encoder = System.Text.Encodings.Web.JavaScriptEncoder.Create(System.Text.Unicode.UnicodeRanges.All);
});
builder.Services.AddKendo();
builder.Services.AddHttpContextAccessor();
builder.Services.AddSingleton<IHttpContextAccessor, HttpContextAccessor>();

builder.Logging.ClearProviders();

builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
.AddCookie(options =>
{
    options.Cookie.SameSite = sbSameSite;
    options.Cookie.SecurePolicy = CookieSecurePolicy.Always;
    options.Cookie.IsEssential = true;
    options.ExpireTimeSpan = TimeSpan.FromHours(MODELS.COMMON.CommonConst.ExpireTime);
    options.LoginPath = "/Account/Index";
    // fetch()/AJAX hết phiên: trả 401 thay vì chuyển sang trang đăng nhập (tránh chèn trang đăng nhập vào vùng con)
    options.Events.OnRedirectToLogin = ctx =>
    {
        var rq = ctx.Request;
        if (rq.Headers["X-Requested-With"] == "XMLHttpRequest" || rq.Headers["Sec-Fetch-Dest"] == "empty" || rq.Headers.Accept.ToString().Contains("application/json"))
        { ctx.Response.StatusCode = 401; return Task.CompletedTask; }
        ctx.Response.Redirect(ctx.RedirectUri);
        return Task.CompletedTask;
    };
});
builder.Services.AddAntiforgery(o => o.SuppressXFrameOptionsHeader = true);

builder.Services.Configure<FormOptions>(options =>
{
    options.ValueCountLimit = int.MaxValue;            // Tăng số lượng key/value cho phép
    options.ValueLengthLimit = int.MaxValue;           // Tăng độ dài mỗi value
    options.MultipartBodyLengthLimit = long.MaxValue;       // Nếu bạn dùng form upload
});

//string licensePath = Path.Combine(Directory.GetCurrentDirectory(), "App_Data", "Aspose.Total.NET.lic");

//if (!System.IO.File.Exists(licensePath))
//    throw new FileNotFoundException("License file not found: " + licensePath);

////string licensePathGroup = Path.Combine(Directory.GetCurrentDirectory(), "App_Data", "GroupDocs.Total.lic");

////if (!System.IO.File.Exists(licensePathGroup))
////    throw new FileNotFoundException("License file not found: " + licensePath);
////new GroupDocs.Viewer.License().SetLicense(licensePathGroup);
//new Aspose.Words.License().SetLicense(licensePath);
//new Aspose.Pdf.License().SetLicense(licensePath);
//new Aspose.Cells.License().SetLicense(licensePath);
//new Aspose.Slides.License().SetLicense(licensePath);
////new Aspose.Email.License().SetLicense(licensePath);
//new Aspose.Imaging.License().SetLicense(licensePath);
////new Aspose.BarCode.License().SetLicense(licensePath);
////new Aspose.OCR.License().SetLicense(licensePath);
//new Aspose.Drawing.License().SetLicense(licensePath);
////new Aspose.Zip.License().SetLicense(licensePath);

// Đọc phân trang "mềm" cho mọi JsonConvert.DeserializeObject<GetListPagingResponse>(...) (chấp nhận cả mảng thẳng)
Newtonsoft.Json.JsonConvert.DefaultSettings = () => new Newtonsoft.Json.JsonSerializerSettings { Converters = { new FE.Helpers.PhanTrangMemConverter() } };
// 11/12/2026 — tắt êm + (tiến trình con của cổng điều phối) khoá bảo vệ dùng chung — FE/Helpers/HeThongDiemCuoi.cs
FE.Helpers.HeThongDiemCuoi.CauHinh(builder);
// 12/12/2026 — tác tử FE tự nhận lệnh cài từ BE (triển khai tự động B + C) — chỉ chạy khi đã «Kết nối tác tử FE» — FE/Helpers/CapNhatTaiChoFE.cs
builder.Services.AddHostedService<FE.Helpers.CapNhatTacTuFE>();
// 17/12/2026 — ô bản đồ OSM qua máy chủ, chuẩn chủ quyền (HttpClient «osm» + User-Agent) — FE/Helpers/BanDoTile.cs
FE.Helpers.BanDoTile.CauHinh(builder);
var app = builder.Build();
// 12/12/2026: TepTrinhDuyet() (link tệp «Files/…» qua FE) cần biết yêu cầu hiện tại — FE/Helpers/Common.cs
FE.Helpers.Common.GanNgCanh(app.Services.GetRequiredService<Microsoft.AspNetCore.Http.IHttpContextAccessor>());
// 11/12/2026 — /health, /version, /__sb/tat (cập nhật không gián đoạn) — đặt đầu chuỗi xử lý, không qua đăng nhập / bản quyền
FE.Helpers.HeThongDiemCuoi.DungDau(app);
// 17/12/2026 — GET /api/map/tiles/{z}/{x}/{y}.png: bộ nhớ đĩa + ô biển vùng Biển Đông ngoài khơi — FE/Helpers/BanDoTile.cs
FE.Helpers.BanDoTile.DungDau(app);

// SET CULTURES
var supportedCultures = new[] { "vi-VN" };
var localizationOptions = new RequestLocalizationOptions().SetDefaultCulture(supportedCultures[0])
    .AddSupportedCultures(supportedCultures)
    .AddSupportedUICultures(supportedCultures);
app.UseRequestLocalization(localizationOptions);

// Configure the HTTP request pipeline.
if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Error");
    // The default HSTS value is 30 days. You may want to change this for production scenarios, see https://aka.ms/aspnetcore-hsts.
    app.UseHsts();
}

app.UseCors("AllowSpecificOrigin");

app.UseStatusCodePages(async context =>
{
    var response = context.HttpContext.Response;

    if (response.StatusCode == (int)HttpStatusCode.Unauthorized)
    {
        // Lệnh AJAX / fetch: KHÔNG chuyển hướng (trình duyệt sẽ đi theo và chèn cả trang đăng nhập vào vùng con → "trang lồng trang").
        // Trả 401 + X-SB-HetPhien để site.js hiện một hộp "Phiên đăng nhập đã hết hạn" duy nhất và đưa cả cửa sổ về đăng nhập.
        var rq = context.HttpContext.Request;
        bool ajax = rq.Headers["X-Requested-With"] == "XMLHttpRequest" || rq.Headers.Accept.ToString().Contains("application/json") || rq.Headers["Sec-Fetch-Dest"] == "empty";
        if (ajax)
        {
            response.Headers["X-SB-HetPhien"] = "1";
            response.ContentType = "application/json; charset=utf-8";
            await response.WriteAsync("{\"IsSuccess\":false,\"HetPhien\":true,\"Message\":\"Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.\"}");
        }
        else response.Redirect("/Account/Logout");
    }
});

app.UseHttpsRedirection();
app.UseResponseCompression();
// Tệp có ?v= đổi địa chỉ khi đổi nội dung nên giữ một năm; phông chữ, ảnh giữ một ngày; tệp khác hỏi lại máy chủ
// 06/12/2026: tệp người dùng tải lên FE (/uploads: ảnh CCCD .heic, tệp nén .7z, phụ đề…) — kiểu mặc định không có đuôi thì trả 404 dù tệp còn
var kieuTepTinh = new Microsoft.AspNetCore.StaticFiles.FileExtensionContentTypeProvider();
foreach (var (duoiTep, kieuTep) in new[] { (".7z", "application/x-7z-compressed"), (".heic", "image/heic"), (".heif", "image/heif"), (".dwg", "application/acad"), (".dxf", "application/dxf"), (".msg", "application/vnd.ms-outlook"), (".eml", "message/rfc822"), (".md", "text/markdown"), (".odt", "application/vnd.oasis.opendocument.text"), (".odp", "application/vnd.oasis.opendocument.presentation"), (".srt", "application/x-subrip"), (".vtt", "text/vtt"), (".jfif", "image/jpeg"), (".flac", "audio/flac"), (".opus", "audio/ogg"), (".mkv", "video/x-matroska"), (".log", "text/plain"), (".bcmap", "application/octet-stream"), (".pfb", "application/x-font-type1"), (".mjs", "text/javascript"), (".onnx", "application/octet-stream"), (".geojson", "application/geo+json") })   // 12/12: .bcmap/.pfb = bảng mã + phông chữ pdf.js (/lib/pdfjs); .mjs = lõi onnxruntime (/lib/transformers); .onnx = mô hình Whisper (/lib/whisper)
    if (!kieuTepTinh.Mappings.ContainsKey(duoiTep)) kieuTepTinh.Mappings[duoiTep] = kieuTep;
// 12/12/2026 (chủ dự án: «https://smart.sjob.vn//Files/no-image.png bị lỗi — bị gán // khi không thấy file»): nhiều view ghép địa chỉ gốc (đã có «/» cuối,
//   TepTrinhDuyet / beAddress) với ảnh mặc định «/Files/no-image.png» (CORE TAIKHOANService…) → «//Files/…» không khớp route Files/{**duong} → 404.
//   (1) gộp nhiều «/» liền nhau trong đường dẫn thành một; (2) ảnh mặc định no-image / no-avatar trong /Files/ do FE trả thẳng ảnh sẵn có
//   wwwroot/images/no-image.png — không cần BE (máy chủ BE thật không có tệp này), không cần đăng nhập (trang đăng nhập cũng dùng).
app.Use(async (context, next) =>
{
    var p = context.Request.Path.Value;
    if (!string.IsNullOrEmpty(p) && p.Contains("//"))
    {
        p = System.Text.RegularExpressions.Regex.Replace(p, "/{2,}", "/");
        context.Request.Path = new PathString(p);
    }
    if (!string.IsNullOrEmpty(p) && p.StartsWith("/Files/", StringComparison.OrdinalIgnoreCase)
        && System.Text.RegularExpressions.Regex.IsMatch(p, @"^/Files/(no-?image|no-avatar|default-avatar)\.(png|jpe?g|gif|webp)$", System.Text.RegularExpressions.RegexOptions.IgnoreCase))
        context.Request.Path = new PathString("/images/no-image.png");
    await next();
});
app.UseStaticFiles(new StaticFileOptions
{
    ContentTypeProvider = kieuTepTinh,
    OnPrepareResponse = x =>
    {
        var duoi = Path.GetExtension(x.File.Name).ToLowerInvariant();
        x.Context.Response.Headers.CacheControl = x.Context.Request.Query.ContainsKey("v") && x.Context.Request.Query["v"].ToString().Length >= 20 ? "public,max-age=31536000,immutable"
            : duoi is ".woff" or ".woff2" or ".ttf" or ".eot" or ".png" or ".jpg" or ".jpeg" or ".gif" or ".webp" or ".ico" ? "public,max-age=86400" : "no-cache";
    }
});
app.UseCookiePolicy();
app.UseSession();
// 10/12/2026: cookie đăng nhập còn nhưng thông tin người dùng trong bộ nhớ đệm FE đã mất (FE khởi động lại / hết hạn) → BaseController.GetUserThat()
//   ném «Vui lòng đăng nhập» ra trang 500. Đổi thành 401 để đi đúng nhánh hết phiên ở UseStatusCodePages phía trên
//   (trang → /Account/Logout về đăng nhập; AJAX → JSON HetPhien cho sb-khoaphien.js đăng nhập lại tại chỗ).
app.Use(async (context, next) =>
{
    try { await next(); }
    catch (Exception ex) when (!context.Response.HasStarted && (ex.Message == "Vui lòng đăng nhập" || ex.InnerException?.Message == "Vui lòng đăng nhập"))
    {
        context.Response.Clear();
        var rq = context.Request;
        bool ajax = rq.Headers["X-Requested-With"] == "XMLHttpRequest" || rq.Headers.Accept.ToString().Contains("application/json") || rq.Headers["Sec-Fetch-Dest"] == "empty";
        if (!ajax && HttpMethods.IsGet(rq.Method))
        {
            // mở trang: xoá cookie cũ rồi về đăng nhập, đăng nhập xong quay lại đúng trang đang mở (Login.cshtml đọc ReturnUrl)
            await Microsoft.AspNetCore.Authentication.AuthenticationHttpContextExtensions.SignOutAsync(context);
            context.Response.Redirect("/Account/Index?ReturnUrl=" + Uri.EscapeDataString(rq.Path + rq.QueryString));
        }
        else context.Response.StatusCode = (int)HttpStatusCode.Unauthorized;
    }
});
// 09/12/2026 — tên «dự án» tổng quát (DOCUMENTS/ClaudeMemory/nguyentac-ten-duan-tongquat-0912.md): /ChamCongNhanSuDuAn, /NhanSuDuAn (lớp + view mới).
//   Đường CŨ (link/bookmark đã lưu, SYS_MENU.Controller là dữ liệu DB): GET → chuyển hướng 302 sang đường mới; lệnh khác (POST AJAX trang cũ còn mở) → đổi đường tại chỗ.
var DUONG_DOI_TEN = new[] { ("/ChamCongNhanSuChinhLy", "/ChamCongNhanSuDuAn"), ("/NhanSuChinhLy", "/NhanSuDuAn"), ("/ChamCongChinhLy", "/ChamCongNhanVien") };   // 10/12: đổi tên ChamCongChinhLy → ChamCongNhanVien (thẻ QR đã in vẫn chạy)
app.Use(async (context, next) =>
{
    var p = context.Request.Path.Value ?? "";
    foreach (var (cu, moi) in DUONG_DOI_TEN)
    {
        if (!p.StartsWith(cu, StringComparison.OrdinalIgnoreCase) || (p.Length != cu.Length && p[cu.Length] != '/')) continue;
        var dich = moi + p.Substring(cu.Length);
        if (HttpMethods.IsGet(context.Request.Method)) { context.Response.Redirect(dich + context.Request.QueryString); return; }
        context.Request.Path = dich; break;
    }
    await next();
});
app.UseRouting();

app.UseAuthentication();
app.UseAuthorization();
// 06/12/2026 — kiểm bản quyền (Google Apps Script) theo tên miền người dùng; chỉ chặn khi BE LicenseSettings:EnforceLicense = true — FE/Helpers/BanQuyenMiddleware.cs
app.UseMiddleware<FE.Helpers.BanQuyenMiddleware>();

app.Use(async (context, next) =>
{
    context.Response.Headers.Remove("Strict-Transport-Security");
    await next();
});

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");

// Mở sẵn kết nối tới BE lúc khởi động: lệnh đầu tiên không phải bắt tay
app.Lifetime.ApplicationStarted.Register(() => Task.Run(() => { try { FE.Helpers.Common.HoiPhien("khoidong"); } catch (Exception) { } }));

app.Run();
