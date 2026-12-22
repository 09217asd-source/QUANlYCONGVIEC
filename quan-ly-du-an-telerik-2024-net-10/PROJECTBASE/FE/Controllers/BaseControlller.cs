using FE.Constants;
using FE.Helpers;
using FE.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using MODELS;
using MODELS.BASE;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using Newtonsoft.Json;
using System.Net;
using System.Net.Http.Headers;


namespace FE.Controllers
{
    /// <summary>09/12/2026 — giữ TÊN CONTROLLER CŨ (route, [controller], khoá quyền) khi đổi tên lớp theo nguyên tắc «dự án» tổng quát.
    /// .NET 8 không có [ControllerName] sẵn → convention đặt ControllerModel.ControllerName.</summary>
    [AttributeUsage(AttributeTargets.Class)]
    public sealed class TenControllerCuAttribute : Attribute, Microsoft.AspNetCore.Mvc.ApplicationModels.IControllerModelConvention
    {
        public string Ten { get; }
        public TenControllerCuAttribute(string ten) { Ten = ten; }
        public void Apply(Microsoft.AspNetCore.Mvc.ApplicationModels.ControllerModel controller) => controller.ControllerName = Ten;
    }

    /// <summary>09/12/2026 — lớp đổi tên theo nguyên tắc «dự án» nhưng khoá quyền (PHANQUYEN/SYS_MENU.ControllerName — dữ liệu DB) giữ tên cũ:
    /// [KhoaQuyenCu("ten")] → GetPhanQuyen() xét «tencontroller». Route/URL vẫn theo tên lớp mới.</summary>
    [AttributeUsage(AttributeTargets.Class)]
    public sealed class KhoaQuyenCuAttribute : Attribute
    {
        public string Ten { get; }
        public KhoaQuyenCuAttribute(string ten) { Ten = ten; }
    }

    /// <summary>09/12/2026 — SYS_MENU.Controller (dữ liệu DB) còn tên controller cũ → tên lớp mới để Url.Action sinh đúng link.</summary>
    public static class TenControllerMoi
    {
        static readonly Dictionary<string, string> DOI = new(StringComparer.OrdinalIgnoreCase) { ["chamcongnhansuchinhly"] = "ChamCongNhanSuDuAn", ["nhansuchinhly"] = "NhanSuDuAn", ["chamcongchinhly"] = "ChamCongNhanVien" };
        public static string Doi(string? c) => c == null ? "" : (DOI.TryGetValue(c.Trim(), out var m) ? m : c);
    }

    // 12/12/2026 — trả [CustomAuthorizeAttribute] về BaseController: từ 09/12 (commit 87ec41861 chèn TenControllerCuAttribute vào giữa)
    // thuộc tính này gắn nhầm vào lớp TenControllerCuAttribute → mọi trang FE kế thừa BaseController mở được KHÔNG cần đăng nhập và không hỏi BE phiên.
    [CustomAuthorizeAttribute]
    public class BaseController<T> : Controller
    {
        ICacheService _cacheService;

        public BaseController()
        {
            _cacheService = new InMemoryCache();
        }

        // 09/12/2026: lớp có [TenControllerCu("X")] (đổi tên lớp nhưng giữ tên cũ) → khoá quyền là «XController» như URL/PHANQUYEN.
        public MODELPhanQuyen GetPhanQuyen() => GetPhanQuyen(KhoaQuyenLop);
        private static readonly string KhoaQuyenLop =
            (System.Reflection.CustomAttributeExtensions.GetCustomAttribute<KhoaQuyenCuAttribute>(typeof(T))?.Ten
             ?? System.Reflection.CustomAttributeExtensions.GetCustomAttribute<TenControllerCuAttribute>(typeof(T))?.Ten) is string tenCu && tenCu.Length > 0
            ? tenCu + "Controller" : typeof(T).Name;

        // 06/12/2026 — UỶ QUYỀN «LÀM THAY»: GetUser()/GetUserId() trả người ĐƯỢC LÀM THAY (X) để các màn «của tôi» (ViewBag.UserId, lọc theo
        // đơn vị/phòng ban…) hiện đúng dữ liệu của X — khớp BE (middleware đổi danh tính lệnh sang X). Chỗ cần người đăng nhập THẬT
        // (cookie làm thay, đổi mật khẩu / chữ ký / hồ sơ cá nhân, màn Uỷ quyền) dùng GetUserThat()/GetUserIdThat().
        // Hồ sơ X lấy từ BE taikhoan/get-lam-thay-thong-tin (chỉ trả khi uỷ quyền còn hiệu lực), nhớ 10 phút; lỗi → dùng người thật.
        public MODELTaiKhoan GetUser()
        {
            var that = GetUserThat();
            var lt = FE.Helpers.Common.LamThay(HttpContext, that?.Id.ToString());
            if (lt == null) return that;
            var khoa = GetUserName() + "_infoLT" + lt.Value.Id.ToString("N");
            try
            {
                var nho = _cacheService.Get<string>(khoa);
                if (string.IsNullOrWhiteSpace(nho))
                {
                    var r = PostAPI("taikhoan/get-lam-thay-thong-tin", new { });
                    if (!r.Status || r.Data == null) return that;
                    var x = JsonConvert.DeserializeObject<MODELTaiKhoan>(r.Data.ToString());
                    if (x == null || x.Id != lt.Value.Id) return that;
                    x.Token = null;
                    nho = JsonConvert.SerializeObject(x);
                    _cacheService.Set(khoa, nho, 10);
                }
                return JsonConvert.DeserializeObject<MODELTaiKhoan>(nho) ?? that;
            }
            catch { return that; }
        }

        /// <summary>Thay cho đọc thẳng _cacheService.Get(user + "_info"): đang làm thay → JSON hồ sơ người được làm thay; còn lại giữ nguyên chuỗi gốc</summary>
        protected string? InfoHienHanh(string? goc)
        {
            try
            {
                if (FE.Helpers.Common.LamThay(HttpContext, GetUserIdThat()) == null) return goc;
                return JsonConvert.SerializeObject(GetUser());
            }
            catch { return goc; }
        }

        public string GetUserId() => GetUser().Id.ToString();

        /// <summary>Người đăng nhập THẬT (bỏ qua chế độ làm thay)</summary>
        public MODELTaiKhoan GetUserThat()
        {
            try
            {
                if (User != null && User.Identity != null && User.Identity.Name != null)
                {
                    string cacheInfo = _cacheService.Get<string>(GetUserName() + "_info");
                    if (!string.IsNullOrWhiteSpace(cacheInfo))
                    {
                        return JsonConvert.DeserializeObject<MODELTaiKhoan>(cacheInfo);
                    }
                    else
                    {
                        throw new Exception("Vui lòng đăng nhập");
                    }
                }
                else
                {
                    throw new Exception("Vui lòng đăng nhập");
                }
            }
            catch
            {
                throw;
            }
        }
        public string GetUserName()
        {
            try
            {
                if (User != null && User.Identity != null && User.Identity.Name != null)
                {
                    return User?.Identity?.Name?.Trim().ToLower();
                }
                else
                {
                    throw new Exception("Vui lòng đăng nhập");
                }
            }
            catch
            {
                throw;
            }
        }

        /// <summary>Id người đăng nhập THẬT (bỏ qua chế độ làm thay)</summary>
        public string GetUserIdThat()
        {
            try
            {
                if (User != null && User.Identity != null && User.Identity.Name != null)
                {
                    string cacheInfo = _cacheService.Get<string>(GetUserName() + "_info");
                    if (!string.IsNullOrWhiteSpace(cacheInfo))
                    {
                        return JsonConvert.DeserializeObject<MODELTaiKhoan>(cacheInfo).Id.ToString();
                    }
                    else
                    {
                        throw new Exception("Vui lòng đăng nhập");
                    }
                }
                else
                {
                    throw new Exception("Vui lòng đăng nhập");
                }
            }
            catch
            {
                throw;
            }
        }

        /// <summary>06/12/2026 — đang «làm thay cho X» (uỷ quyền): Id người uỷ quyền để gửi header X-SB-LAMTHAY; null nếu không</summary>
        protected string? LamThayId()
        {
            try { return FE.Helpers.Common.LamThay(HttpContext, User?.Identity?.Name != null ? GetUserIdThat() : null)?.Id.ToString(); } catch { return null; }
        }

        /// <summary>12/12/2026: mã đăng nhập BE của người dùng hiện tại — chuyển tiếp tệp /Files/… (HomeController.TepBE.cs).</summary>
        protected string MaDangNhapBE() => GetToken();
        private string GetToken()
        {
            string cacheInfo = _cacheService.Get<string>(GetUserName() + "_info");
            return FE.Helpers.Common.Token(cacheInfo);
        }
        #region Execute API
        public ResponseData GetAPI(string action)
        {
            ResponseData response = new ResponseData();
            try
            {
                using (var client = FE.Helpers.Common.TaoClient())
                {
                    client.BaseAddress = new Uri(GetBEUrl());
                    client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", GetToken()); GanPhanHe(client);

                    var responseTask = client.GetAsync(action);
                    responseTask.Wait();
                    response = ExecuteAPIResponse(responseTask);
                }
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = MODELS.COMMON.CustomException.ConvertExceptionToMessage(ex, "Lỗi hệ thống.");
            }

            return response;
        }

        public ResponseData PostAPI<T>(string action, T model) => PostAPIAsync(action, model).GetAwaiter().GetResult();

        /// <summary>Gắn phân hệ đang mở (X-SB-PH) vào lệnh gọi BE — BE xét quyền theo phân hệ (30/11/2026)</summary>
        private void GanPhanHe(System.Net.Http.HttpClient client)
        {
            try { var ph = FE.Helpers.Common.PhanHeTuYeuCau(HttpContext?.Request); if (ph != null) client.DefaultRequestHeaders.TryAddWithoutValidation("X-SB-PH", ph); } catch { }
            var lt = LamThayId(); if (lt != null) client.DefaultRequestHeaders.TryAddWithoutValidation(FE.Helpers.Common.HEADER_LAMTHAY, lt);
            var h = TenMienNguoiDung(); if (h != null) client.DefaultRequestHeaders.TryAddWithoutValidation("X-SB-Host", h);
            try { var da = FE.Helpers.Common.DaCuaToiTuYeuCau(HttpContext?.Request); if (da != null) client.DefaultRequestHeaders.TryAddWithoutValidation(FE.Helpers.Common.HEADER_DACT, da); } catch { }
            try { var dvt = FE.Helpers.Common.DonViTinhTuYeuCau(HttpContext?.Request); if (dvt != null) client.DefaultRequestHeaders.TryAddWithoutValidation(FE.Helpers.Common.HEADER_DVTINH, dvt); } catch { }   // 12/12: làm việc cho đơn vị phụ
        }

        /// <summary>06/12/2026 — tên miền người dùng đang mở (X-SB-Host): BE chọn CSDL theo dòng bản quyền Google của tên miền này (cột KetNoi)</summary>
        private string? TenMienNguoiDung() { try { var h = HttpContext?.Request.Host.Host; return string.IsNullOrWhiteSpace(h) ? null : h; } catch { return null; } }

        // Nhiều lệnh không phụ thuộc nhau thì gọi cùng lúc; token lấy trước vì luồng khác không được đụng HttpContext
        public Task<ResponseData> PostAPIAsync<T>(string action, T model)
        {
            // Phân hệ đang mở (cửa sổ phân hệ): gửi kèm cho BE để BE xét quyền theo phân hệ (MODELS.COMMON.PhanHeQuyen). Đọc ở đây vì luồng khác không được đụng HttpContext.
            // 06/12/2026: đang làm thay → gửi kèm X-SB-LAMTHAY, bộ nhớ đọc tách riêng theo người được làm thay
            try { var token = GetToken(); var ph = FE.Helpers.Common.PhanHeTuYeuCau(HttpContext?.Request); var lt = LamThayId(); var h = TenMienNguoiDung(); var da = FE.Helpers.Common.DaCuaToiTuYeuCau(HttpContext?.Request); var dvt = FE.Helpers.Common.DonViTinhTuYeuCau(HttpContext?.Request); return FE.Helpers.DocNho.Lay((ph == null ? token : token + "#ph=" + ph) + (lt == null ? "" : "#lt=" + lt) + (h == null ? "" : "#h=" + h) + (da == null ? "" : "#da=" + da) + (dvt == null ? "" : "#dvt=" + dvt), action, model, () => GoiBE(action, model, token, ph, lt, h, da, dvt)); }
            catch (Exception ex) { return Task.FromResult(new ResponseData { Status = false, Message = MODELS.COMMON.CustomException.ConvertExceptionToMessage(ex, "Lỗi hệ thống.") }); }
        }

        /// <summary>Lấy kết quả đã gọi sẵn lúc đăng nhập, chưa có thì gọi ngay</summary>
        protected Task<ResponseData> LayTruoc<T>(string action, T model) => (LamThayId() == null && FE.Helpers.Common.DonViTinhTuYeuCau(HttpContext?.Request) == null ? FE.Helpers.MoTruoc.Lay(GetToken(), action) : null) ?? PostAPIAsync(action, model);

        /// <summary>Lệnh chưa xong thì giữ lại, lần gọi sau nhận tiếp kết quả</summary>
        protected void GiuLai(string action, Task<ResponseData> viec) => FE.Helpers.MoTruoc.Giu(GetToken(), action, viec);

        private async Task<ResponseData> GoiBE<T>(string action, T model, string token, string? ph = null, string? lt = null, string? h = null, string? da = null, string? dvt = null)
        {
            ResponseData response = new ResponseData();
            try
            {
                using (var client = FE.Helpers.Common.TaoClient())
                {
                    client.Timeout = TimeSpan.FromMinutes(5);
                    client.BaseAddress = new Uri(GetBEUrl());
                    client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);
                    if (ph != null) client.DefaultRequestHeaders.TryAddWithoutValidation("X-SB-PH", ph);
                    if (lt != null) client.DefaultRequestHeaders.TryAddWithoutValidation(FE.Helpers.Common.HEADER_LAMTHAY, lt);
                    if (h != null) client.DefaultRequestHeaders.TryAddWithoutValidation("X-SB-Host", h);
                    if (da != null) client.DefaultRequestHeaders.TryAddWithoutValidation(FE.Helpers.Common.HEADER_DACT, da);   // 07/12: «Dự án của tôi»
                    if (dvt != null) client.DefaultRequestHeaders.TryAddWithoutValidation(FE.Helpers.Common.HEADER_DVTINH, dvt);   // 12/12: làm việc cho đơn vị phụ

                    var responseTask = client.PostAsJsonAsync(action, model);
                    var result = await responseTask.ConfigureAwait(false);

                    if (result.IsSuccessStatusCode)
                    {
                        response = ExecuteAPIResponse(responseTask);
                    }
                    else
                    {
                        // Lấy mã lỗi và nội dung trả về nếu có
                        string errorContent = await result.Content.ReadAsStringAsync().ConfigureAwait(false);

                        response.Status = false;
                        response.Message = result.StatusCode == HttpStatusCode.InternalServerError ? "Lỗi hệ thống (500): " + errorContent : $"Lỗi API: {result.StatusCode} - {errorContent}";
                    }
                }
            }
            catch (HttpRequestException httpEx)
            {
                response.Status = false;
                response.Message = "Lỗi kết nối đến server: " + httpEx.Message;
            }
            catch (TaskCanceledException timeoutEx)
            {
                response.Status = false;
                response.Message = "Yêu cầu API bị timeout: " + timeoutEx.Message;
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = MODELS.COMMON.CustomException.ConvertExceptionToMessage(ex, "Lỗi hệ thống.");
            }

            return response;
        }

        public ResponseData PostFormDataAPI(string action, System.Net.Http.MultipartFormDataContent content)
        {
            ResponseData response = new ResponseData();
            try
            {
                using (var client = FE.Helpers.Common.TaoClient())
                {
                    client.BaseAddress = new Uri(GetBEUrl());
                    client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", GetToken()); GanPhanHe(client);

                    client.DefaultRequestHeaders.Accept.Add(new MediaTypeWithQualityHeaderValue("multipart/form-data"));
                    client.DefaultRequestHeaders.Accept.Clear();
                    var responseTask = client.PostAsync(action, content);
                    responseTask.Wait();
                    response = ExecuteAPIResponse(responseTask);
                }
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = MODELS.COMMON.CustomException.ConvertExceptionToMessage(ex, "Lỗi hệ thống.");
            }

            return response;
        }

        /// <summary>Chuyển thẳng luồng tệp từ BE ra trình duyệt, hỗ trợ tải từng đoạn; không giữ cả tệp trong bộ nhớ</summary>
        protected async Task<IActionResult> LuongBE(string url, string? tenTai, CancellationToken huy, bool kemPhien = true, HttpContent? thanPost = null)
        {
            // 06/12/2026: thanPost ≠ null → gửi POST (vd xem tài liệu tải lên — HomeController.DocTep.cs XemTepTaiLen)
            using var yeuCau = new HttpRequestMessage(thanPost != null ? HttpMethod.Post : HttpMethod.Get, Uri.TryCreate(url, UriKind.Absolute, out var u) && u.Scheme.StartsWith("http") ? u : new Uri(new Uri(GetBEUrl()), url));
            if (kemPhien) { yeuCau.Headers.Authorization = new AuthenticationHeaderValue("Bearer", GetToken()); var lt = LamThayId(); if (lt != null) yeuCau.Headers.TryAddWithoutValidation(FE.Helpers.Common.HEADER_LAMTHAY, lt); var dvt = FE.Helpers.Common.DonViTinhTuYeuCau(Request); if (dvt != null) yeuCau.Headers.TryAddWithoutValidation(FE.Helpers.Common.HEADER_DVTINH, dvt); }
            FE.Helpers.Common.GanTenMien(yeuCau.Headers, TenMienNguoiDung());   // 06/12/2026: đúng CSDL của tên miền
            if (thanPost != null) yeuCau.Content = thanPost;
            else foreach (var ten in new[] { "Range", "If-Range", "If-None-Match", "If-Modified-Since" }) if (Request.Headers.TryGetValue(ten, out var v)) yeuCau.Headers.TryAddWithoutValidation(ten, v.ToArray());
            using var client = FE.Helpers.Common.TaoClient(); client.Timeout = TimeSpan.FromMinutes(10);
            using var kq = await client.SendAsync(yeuCau, HttpCompletionOption.ResponseHeadersRead, huy);
            if ((int)kq.StatusCode >= 400) return StatusCode((int)kq.StatusCode, kq.StatusCode == HttpStatusCode.NotFound ? "Không tìm thấy tệp." : (kq.Content.Headers.ContentType?.MediaType == "text/plain" ? await kq.Content.ReadAsStringAsync(huy) : "Không đọc được tệp."));
            Response.StatusCode = (int)kq.StatusCode;
            foreach (var h in kq.Content.Headers.Where(h => h.Key is "Content-Type" or "Content-Length" or "Content-Range" or "Last-Modified")) Response.Headers[h.Key] = h.Value.ToArray();
            foreach (var h in kq.Headers.Where(h => h.Key is "ETag" or "Accept-Ranges" or "Cache-Control")) Response.Headers[h.Key] = h.Value.ToArray();
            Response.Headers["X-Content-Type-Options"] = "nosniff";
            if (!string.IsNullOrEmpty(tenTai)) { var d = new Microsoft.Net.Http.Headers.ContentDispositionHeaderValue("attachment"); d.SetHttpFileName(tenTai); Response.Headers["Content-Disposition"] = d.ToString(); Response.ContentType = "application/octet-stream"; }
            else if (kq.Content.Headers.ContentDisposition != null) Response.Headers["Content-Disposition"] = kq.Content.Headers.ContentDisposition.ToString();
            if (kq.StatusCode != HttpStatusCode.NotModified) await kq.Content.CopyToAsync(Response.Body, huy);
            return new EmptyResult();
        }

        public ResponseData PutAPI<T>(string action, T model)
        {
            ResponseData response = new ResponseData();
            try
            {
                using (var client = FE.Helpers.Common.TaoClient())
                {
                    client.BaseAddress = new Uri(GetBEUrl());
                    client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", GetToken()); GanPhanHe(client);

                    //Called Member default GET All records  
                    //GetAsync to send a GET request   
                    // PutAsync to send a PUT request  
                    client.DefaultRequestHeaders.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));
                    client.DefaultRequestHeaders.Accept.Clear();
                    var responseTask = client.PutAsJsonAsync(action, model);
                    responseTask.Wait();

                    response = ExecuteAPIResponse(responseTask);
                }
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = MODELS.COMMON.CustomException.ConvertExceptionToMessage(ex, "Lỗi hệ thống.");
            }

            return response;
        }

        public ResponseData DeleteAPI(string action)
        {
            ResponseData response = new ResponseData();
            try
            {
                using (var client = FE.Helpers.Common.TaoClient())
                {
                    client.BaseAddress = new Uri(GetBEUrl());
                    client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", GetToken()); GanPhanHe(client);

                    client.DefaultRequestHeaders.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));
                    client.DefaultRequestHeaders.Accept.Clear();
                    var responseTask = client.DeleteAsync(action);
                    responseTask.Wait();

                    //To store result of web api response.   
                    var result = responseTask.Result;

                    response = ExecuteAPIResponse(responseTask);
                }
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = MODELS.COMMON.CustomException.ConvertExceptionToMessage(ex, "Lỗi hệ thống.");
            }

            return response;
        }

        public ResponseData LoginAPI<T>(string action, T model)
        {
            ResponseData response = new ResponseData();
            try
            {
                using (var client = FE.Helpers.Common.TaoClient())
                {
                    client.BaseAddress = new Uri(GetBEUrl());

                    //Called Member default GET All records  
                    //GetAsync to send a GET request   
                    // PutAsync to send a PUT request  
                    client.DefaultRequestHeaders.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));
                    client.DefaultRequestHeaders.Accept.Clear();
                    FE.Helpers.Common.GanTenMien(client.DefaultRequestHeaders, TenMienNguoiDung());   // 06/12/2026: đúng CSDL của tên miền
                    var responseTask = client.PostAsJsonAsync(action, model);
                    responseTask.Wait();
                    response = ExecuteAPIResponse(responseTask);
                }
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = MODELS.COMMON.CustomException.ConvertExceptionToMessage(ex, "Lỗi hệ thống.");
            }

            return response;
        }

        public ResponseData ExecuteAPIResponse(Task<HttpResponseMessage> responseTask)
        {
            ResponseData response = new ResponseData();

            //To store result of web api response.   
            var result = responseTask.Result;

            //CHECK 401
            //if (result.StatusCode == System.Net.HttpStatusCode.Unauthorized)
            //{
            //    HttpContext.SignOutAsync().Wait();
            //    RedirectToAction("Index", "Login").ExecuteResultAsync(this.ControllerContext).Wait();
            //}

            if (result.IsSuccessStatusCode) return FE.Helpers.DocNho.DocKetQua(result.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult());
            response.Status = false;
            response.Message = "Lỗi hệ thống";
            return response;
        }
        protected string GetCurrentUrl()
        {
            return Request.Scheme + "://" + Request.Host.Value;
        }

        private string GetBEUrl()
        {
            return FE.Helpers.Common.CauHinh("BEUrl");
        }

        /// <summary>12/12/2026: địa chỉ cho TRÌNH DUYỆT mở tệp «Files/…» — nay qua FE (sau đăng nhập), xem FE.Helpers.Common.TepTrinhDuyet.
        /// Máy chủ tự gọi BE / bộ xem tài liệu ngoài dùng GetBEFileUrlMayChu().</summary>
        protected string GetBEFileUrl()
        {
            return FE.Helpers.Common.TepTrinhDuyet(HttpContext?.Request);
        }
        protected string GetBEFileUrlMayChu() => FE.Helpers.Common.CauHinh("BEFileUrl");

        protected string GetDocviewerUrl()
        {
            return FE.Helpers.Common.CauHinh("DocviewerUrl");
        }

        // ===== MÀN CỦA CONTROLLER KHÁC ĐẶT TRONG MỘT PHÂN HỆ (mẫu KeToanController.ManPhanHe / QuanLyDuAnController.ManDuAn) =====
        // View bọc (wrapper) nạp NGUYÊN view gốc qua ~/Views/KeToan/PhanHe/_Khung.cshtml → dữ liệu vẫn gọi đúng action/BE API sẵn có, không thêm BE.
        // Luôn ở ngữ cảnh ?sbph=<phân hệ> → GetPhanQuyen() của controller gốc phân hệ = quyền phân hệ (Common.ControllerXetQuyen).
        protected IActionResult ManPhanHeKhung(string sbph, string tenPhanHe, string viewPath, MODELPhanQuyen? quyen = null)
        {
            if (!string.Equals(Request.Query["sbph"].FirstOrDefault(), sbph, StringComparison.OrdinalIgnoreCase))
            {
                var qs = Request.QueryString.HasValue ? Request.QueryString.Value + "&" : "?";
                return Redirect(Request.Path + qs + "sbph=" + sbph);
            }
            ViewBag.KtPhanHe = tenPhanHe;
            return View(viewPath, quyen ?? GetPhanQuyen() ?? new MODELPhanQuyen());
        }

        // 06/12/2026 — uỷ quyền hiệu lực theo NGÀY (hết hạn lúc hết ngày DenNgay, bắt đầu đầu ngày TuNgay): quyền + menu nhớ tối đa 60 phút
        // nhưng không qua nửa đêm → hết hạn / đến ngày hiệu lực là FE thấy ngay ở lần mở trang đầu tiên của ngày mới (BE vẫn tự kiểm mỗi lệnh).
        // 07/12/2026 — người CHỦ TRÌ được toàn quyền dự án mình chủ trì (BE/Helper/ChuTriQuyen.cs kiểm lại mỗi lệnh):
        // danh sách DuAnId người đăng nhập chủ trì, nhớ 1 phút (đổi chủ trì là thấy gần như ngay). Đang làm thay → không áp (BE cũng xét theo người làm thay).
        protected HashSet<Guid> ChuTriCuaToi()
        {
            var kq = new HashSet<Guid>();
            try
            {
                var khoa = GetUserName() + "_chutri" + (LamThayId() == null ? "" : "LT" + LamThayId()!.Replace("-", ""));
                var nho = _cacheService.Get<string>(khoa);
                if (string.IsNullOrEmpty(nho))
                {
                    var r = this.PostAPI(URL_API.QUANLYDUAN_CHUTRICUATOI, new { });
                    nho = r.Status && r.Data != null ? r.Data.ToString() : "[]";
                    _cacheService.Set(khoa, nho, 1);
                }
                foreach (var g in JsonConvert.DeserializeObject<List<Guid>>(nho) ?? new()) kq.Add(g);
            }
            catch { }
            return kq;
        }
        /// <summary>12/12/2026 — danh sách dự án người đăng nhập chủ trì VÀ được admin cấp Sửa ở «Quyền người chủ trì» (nút sửa từng dòng, ViewBag.ChuTri).</summary>
        protected HashSet<Guid> ChuTriDuocSua() => (ChuTriMa() & 4) != 0 ? ChuTriCuaToi() : new HashSet<Guid>();
        protected bool LaChuTriDuAn(Guid? duAnId) => duAnId != null && duAnId != Guid.Empty && ChuTriCuaToi().Contains(duAnId.Value);
        /// <summary>12/12/2026 — PHÂN CẤP CHI PHÍ THEO DỰ ÁN (BE/Helper/ChiPhiPhanCap.cs): phạm vi người đăng nhập ở 3 màn Kế hoạch chi phí /
        /// Chi phí dự án / Ghi nhận chi phí — chuỗi JSON {MoiDuAn, DuAn:[{DuAnId, Muc}]} để trang hiện nút theo từng dòng dự án
        /// (window.SB_CP_PC, wwwroot/js/sb-cp-phancap.js). Lỗi / BE chưa có lệnh → {"MoiDuAn":true} (hiện như cũ, BE vẫn kiểm thật).</summary>
        protected string PhanCapChiPhiJson()
        {
            try
            {
                var khoa = KhoaRoleHienHanh() + "_cppc";
                var nho = _cacheService.Get<string>(khoa);
                if (string.IsNullOrWhiteSpace(nho))
                {
                    var r = PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_PHANCAP, new { });
                    nho = r.Status && r.Data != null ? r.Data.ToString() : null;
                    if (string.IsNullOrWhiteSpace(nho)) return "{\"MoiDuAn\":true}";
                    _cacheService.Set(khoa, nho, 1);
                }
                return nho;
            }
            catch { return "{\"MoiDuAn\":true}"; }
        }
        /// <summary>12/12/2026 — quyền nút trong popup 3 màn chi phí theo phân cấp dự án: xem mọi dự án → quyền màn (vt) như cũ;
        /// không → quyền màn nhưng chỉ dự án mình chủ trì / quản lý chấm công. k: Xem | Them | CapNhat | Xoa | Duyet (giữ để đọc dễ).</summary>
        protected bool QuyenChiPhiDuAn(string k, bool vt, Guid? duAnId)
        {
            try
            {
                var o = Newtonsoft.Json.Linq.JObject.Parse(PhanCapChiPhiJson());
                if (!vt || (o.Value<bool?>("MoiDuAn") ?? true)) return vt;   // mọi quyền do admin phân công: chỉ thu hẹp phạm vi
                if (duAnId == null) return false;
                return (o["DuAn"] as Newtonsoft.Json.Linq.JArray ?? new Newtonsoft.Json.Linq.JArray())
                    .Any(x => Guid.TryParse((string?)x["DuAnId"], out var g) && g == duAnId.Value);
            }
            catch { return vt; }
        }
        /// <summary>12/12/2026 — mã «Quyền người chủ trì» admin cấp cho người đăng nhập (bit 1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê).
        /// Mặc định 63 (nguyên tắc cũ: toàn quyền); lỗi / BE cũ chưa có lệnh → 63. Nhớ 1 phút như danh sách chủ trì.</summary>
        protected int ChuTriMa()
        {
            try
            {
                var khoa = GetUserName() + "_chutrima" + (LamThayId() == null ? "" : "LT" + LamThayId()!.Replace("-", ""));
                var nho = _cacheService.Get<string>(khoa);
                if (string.IsNullOrEmpty(nho))
                {
                    var r = this.PostAPI(URL_API.QUANLYDUAN_CHUTRIMA, new { });
                    nho = r.Status && r.Data != null ? r.Data.ToString() : "63";
                    _cacheService.Set(khoa, nho, 1);
                }
                return int.TryParse(nho, out var m) ? m : 63;
            }
            catch { return 63; }
        }
        /// <summary>Quyền màn + quyền người chủ trì (admin cấp ở chức năng «Dự án · Quyền người chủ trì», mặc định toàn quyền) khi người đăng nhập
        /// chủ trì dự án duAnId (chỉ dùng cho màn / nút thuộc đúng dự án đó).</summary>
        protected MODELPhanQuyen QuyenTheoDuAn(MODELPhanQuyen q, Guid? duAnId)
        {
            q ??= new MODELPhanQuyen();
            if (!LaChuTriDuAn(duAnId)) return q;
            var m = ChuTriMa();
            var kq = FE.Helpers.DocNho.BanRieng(q);
            kq.IsXem |= (m & 1) != 0; kq.IsThem |= (m & 2) != 0; kq.IsCapNhat |= (m & 4) != 0;
            kq.IsXoa |= (m & 8) != 0; kq.IsDuyet |= (m & 16) != 0; kq.IsThongKe |= (m & 32) != 0;
            return kq;
        }

        protected static int PhutNhoQuyen() => Math.Max(1, Math.Min(60, (int)Math.Ceiling((DateTime.Today.AddDays(1) - DateTime.Now).TotalMinutes)));
        /// <summary>Khoá nhớ quyền của người đăng nhập; đang làm thay → khoá riêng (không lẫn quyền làm thay vào quyền của mình)</summary>
        protected string KhoaRoleHienHanh() { var lt = LamThayId(); return GetUserName() + "_role" + (lt == null ? "" : "LT" + lt.Replace("-", "")); }

        /// <summary>12/12/2026 — trang con có dòng SYS_MENU riêng (vd chiphiduan_congnocontroller) xét quyền Xem theo CHÍNH dòng đó,
        /// không theo màn cha — admin bật/tắt ở Phân quyền là có hiệu lực thật (DOCUMENTS/HeThong/RaSoat_PhanQuyen_MenuTrai_12-12.md).
        /// Trả null = được vào; ngược lại trả trang báo chưa được cấp quyền. admin luôn được (GetPhanQuyen → ToanQuyenCeo).</summary>
        protected IActionResult? ChanTrangCon(string ma)
        {
            try { if (GetPhanQuyen(ma)?.IsXem == true) return null; }
            catch { return null; }   // lỗi đọc quyền: giữ như trước (màn cha tự xét)
            ViewBag.TenTrangCon = ma;
            return View("~/Views/Shared/KhongQuyenTrangCon.cshtml");
        }

        /// <summary>16/12/2026 — màn gốc của controller: chưa có quyền Xem → trang báo chưa được cấp quyền (trước là trang trắng). Cùng khoá quyền với GetPhanQuyen().
        /// Chỉ dùng ở màn bọc cả nội dung trong @if (Model.IsXem); màn có phần cho người không có quyền (Dữ liệu chấm công, Quản lý chấm công…) thì KHÔNG dùng.</summary>
        protected IActionResult? ChanMan() => ChanTrangCon(KhoaQuyenLop);

        /// <summary>12/12/2026 — đích link mở từ màn khác (Bảng lương, Lương khoán, Kanban…) có dòng SYS_MENU riêng (DOCUMENTS/HeThong/sysmenu_dich_link_12-12.sql):
        /// như ChanTrangCon nhưng CSDL chưa có dòng đó (chưa chạy SQL) thì KHÔNG chặn — deploy FE trước SQL cũng không khoá ai.
        /// Trong cửa sổ phân hệ (?sbph=) GetPhanQuyen xét theo quyền phân hệ như cũ.</summary>
        protected IActionResult? ChanTheoDong(string ma)
        {
            try
            {
                var q = GetPhanQuyen(ma);
                if (q?.IsXem == true) return null;
                var full = HttpContext?.Items["sb_fullrole"] as List<MODELPhanQuyen>;
                if (full == null || full.Count == 0 || !full.Any(x => string.Equals(x.ControllerName, ma, StringComparison.OrdinalIgnoreCase))) return null;
                // trong phân hệ xét theo màn gốc phân hệ (vd payroll): CSDL thiếu dòng màn gốc thì cũng không chặn (như trước khi có hàm này)
                var xet = FE.Helpers.Common.ControllerXetQuyen(ma, HttpContext?.Request);
                if (!string.Equals(xet, ma, StringComparison.OrdinalIgnoreCase) && !full.Any(x => string.Equals(x.ControllerName, xet, StringComparison.OrdinalIgnoreCase))) return null;
            }
            catch { return null; }
            ViewBag.TenTrangCon = ma;
            return View("~/Views/Shared/KhongQuyenTrangCon.cshtml");
        }

        protected MODELPhanQuyen GetPhanQuyen(string controller)
        {
            List<MODELPhanQuyen> fullRole = new List<MODELPhanQuyen>();

            //Lấy cache
            string cacheMenu = _cacheService.Get<string>(GetUserName() + "_menu");
            // 06/12/2026: đang làm thay → quyền làm thay (BE trả theo header), nhớ riêng; hậu tố không có "_" (UserCacheKey)
            var ltQuyen = LamThayId();
            var khoaRole = GetUserName() + "_role" + (ltQuyen == null ? "" : "LT" + ltQuyen.Replace("-", ""));
            string cacheRole = _cacheService.Get<string>(khoaRole);
            string cacheGroupRole = _cacheService.Get<string>(GetUserName() + "_grouprole");

            // Thiếu cái nào gọi cái đó, gọi cùng lúc
            var goiRole = string.IsNullOrEmpty(cacheRole) ? LayTruoc(URL_API.TAIKHOAN_GETPHANQUYEN, new { UserId = GetUserId() }) : null;
            var goiMenu = string.IsNullOrEmpty(cacheMenu) ? LayTruoc(URL_API.TAIKHOAN_GETLISTMENU, new { UserId = GetUserId() }) : null;
            var goiNhom = string.IsNullOrEmpty(cacheGroupRole) ? LayTruoc(URL_API.NHOMQUYEN_GETALL, new GetAllRequest()) : null;

            if (goiRole != null)
            {
                ResponseData response = goiRole.GetAwaiter().GetResult();
                if (response.Status)
                {
                    _cacheService.Set(khoaRole, response.Data.ToString(), PhutNhoQuyen());
                    fullRole = JsonConvert.DeserializeObject<List<MODELPhanQuyen>>(response.Data.ToString());
                }
            }
            else
            {
                fullRole = FE.Helpers.DocNho.Doi<List<MODELPhanQuyen>>(cacheRole) ?? new();
            }
            if (goiMenu != null)
            {
                ResponseData response = goiMenu.GetAwaiter().GetResult();
                if (response.Status)
                {
                    _cacheService.Set(GetUserName() + "_menu", response.Data.ToString(), PhutNhoQuyen());
                    FE.Helpers.MenuTai.LuuDuPhong(GetUserName(), "menu", response.Data.ToString());
                }
            }
            if (goiNhom != null)
            {
                ResponseData response = goiNhom.GetAwaiter().GetResult();
                if (response.Status)
                {
                    _cacheService.Set(GetUserName() + "_grouprole", response.Data.ToString(), 60);
                    FE.Helpers.MenuTai.LuuDuPhong(GetUserName(), "grouprole", response.Data.ToString());
                }
            }

            // Trong một phân hệ (Kế toán/Lương/Quản lý dự án): mọi chức năng bên trong xét theo quyền controller của phân hệ
            // 07/12/2026 — «không có quyền thì ẩn» (Home/QuyenUrl): giữ danh sách quyền đầy đủ của lệnh này để biết màn nào có xét quyền
            if (HttpContext != null) HttpContext.Items["sb_fullrole"] = fullRole;
            var controllerGoc = controller;   // 07/12: giữ tên màn thật để áp hạn chế riêng khi xét theo quyền phân hệ
            controller = FE.Helpers.Common.ControllerXetQuyen(controller, HttpContext?.Request);
            MODELPhanQuyen result = fullRole.FirstOrDefault(x => x.ControllerName == controller.ToLower());
            // Danh sách quyền dùng chung nên trả bản riêng, nơi gọi được phép chỉnh
            var kq = result == null ? new MODELPhanQuyen { ControllerName = controller.ToLower() } : FE.Helpers.DocNho.BanRieng(result);
            // 07/12/2026 — danh mục mở trong cửa sổ phân hệ: chỉ XEM theo quyền phân hệ; Thêm/Sửa/Xoá/Duyệt theo quyền riêng của danh mục (chỉ admin) — như BE
            if (!string.Equals(controller, controllerGoc, StringComparison.OrdinalIgnoreCase) && MODELS.COMMON.PhanHeQuyen.LaDanhMucChiXem(controllerGoc))
            {
                var rieng = fullRole.FirstOrDefault(x => x.ControllerName != null && x.ControllerName.Equals(controllerGoc, StringComparison.OrdinalIgnoreCase));
                kq.IsThem = rieng?.IsThem == true; kq.IsCapNhat = rieng?.IsCapNhat == true; kq.IsXoa = rieng?.IsXoa == true; kq.IsDuyet = rieng?.IsDuyet == true;
                kq.IsXem = kq.IsXem || rieng?.IsXem == true;
            }
            // 07/12/2026 — HẠN CHẾ RIÊNG từng người thắng mọi nguồn (cả quyền phân hệ): dòng 'qr:<controller>' từ sp_HT_UYQUYEN_QuyenHieuLuc, Is* = bị bỏ
            var hanChe = fullRole.Where(x => x.ControllerName != null && (x.ControllerName.Equals("qr:" + controllerGoc, StringComparison.OrdinalIgnoreCase) || x.ControllerName.Equals("qr:" + controller, StringComparison.OrdinalIgnoreCase))).ToList();
            foreach (var h in hanChe)
            {
                if (h.IsXem) kq.IsXem = kq.IsThem = kq.IsCapNhat = kq.IsXoa = kq.IsDuyet = kq.IsThongKe = false;
                if (h.IsThem) kq.IsThem = false; if (h.IsCapNhat) kq.IsCapNhat = false; if (h.IsXoa) kq.IsXoa = false;
                if (h.IsDuyet) kq.IsDuyet = false; if (h.IsThongKe) kq.IsThongKe = false;
            }
            return ltQuyen != null ? kq : FE.Helpers.Common.ToanQuyenCeo(kq, GetUserName());
        }

        /// <summary>12/12/2026 (P0-3 «mọi quyền do admin phân công»): có quyền Xem chức năng <paramref name="ma"/> THEO PHÂN CÔNG
        /// (vai trò / nhóm / cấp thêm − hạn chế riêng, gồm uỷ quyền) — KHÔNG áp «toàn quyền» của admin/ceo (ToanQuyenCeo).
        /// Dùng cho thao tác đặc biệt trước viết cứng theo tên tài khoản (vd. «hieutc»): admin bật/tắt ở /VaiTro, không ai tự được thêm.</summary>
        /// <summary>12/12/2026 P1-1: ceo (như cũ) HOẶC được admin phân công chức năng SYS_MENU <paramref name="ma"/>.</summary>
        protected bool CeoHoacCo(string ma) => FE.Helpers.Common.LaCeo(GetUserName()) || CoQuyenPhanCong(ma);
        protected bool CoQuyenPhanCong(string ma)
        {
            var kq = GetPhanQuyen(ma);
            if (kq == null || !kq.IsXem) return false;
            if (!FE.Helpers.Common.LaToanQuyen(GetUserName())) return true;
            var ds = HttpContext?.Items["sb_fullrole"] as List<MODELPhanQuyen>;
            return ds != null && ds.Any(x => x?.ControllerName != null && x.ControllerName.Equals(ma, StringComparison.OrdinalIgnoreCase) && x.IsXem)
                && !ds.Any(x => x?.ControllerName != null && x.ControllerName.Equals("qr:" + ma, StringComparison.OrdinalIgnoreCase) && x.IsXem);
        }
        #endregion
    }

    public class CustomAuthorizeAttribute : AuthorizeAttribute, IAuthorizationFilter
    {
        ICacheService _cacheService;

        public CustomAuthorizeAttribute()
        {
            _cacheService = new InMemoryCache();
        }

        public void OnAuthorization(AuthorizationFilterContext context)
        {
            // Action có [AllowAnonymous] thì không ping BE
            if (context.HttpContext.GetEndpoint()?.Metadata.GetMetadata<IAllowAnonymous>() != null) return;

            try
            {
                var token = "";
                string cacheInfo = _cacheService.Get<string>(context.HttpContext.User.Identity.Name + "_info");
                token = FE.Helpers.Common.Token(cacheInfo);

                // Nhiều lệnh cùng lúc của một phiên dùng chung một lần hỏi; phiên hết hạn thì BE vẫn chặn ở chính lệnh đó
                if (FE.Helpers.Common.HoiPhien(token) == HttpStatusCode.Unauthorized)
                {
                    context.Result = new UnauthorizedResult();
                }
            }
            catch
            {
                context.Result = new UnauthorizedResult();
            }
        }
    }
}