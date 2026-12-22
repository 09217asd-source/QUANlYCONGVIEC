using FE.Constants;
using FE.Helpers;
using FE.Models;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.HETHONG;
using MODELS.HETHONG.MENU.Requests;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using MODELS.HETHONG.TAIKHOAN.Requests;
using Newtonsoft.Json;
using System.Net.Http.Headers;
using System.Runtime.Caching;
using System.Security.Claims;

namespace FE.Controllers.HETHONG
{
    public partial class AccountController : Controller
    {
        ICacheService _cacheService;

        public AccountController()
        {
            _cacheService = new InMemoryCache();
        }

        [AllowAnonymous]
        public IActionResult Index()
        {
            var model = new LoginRequest();
            // 06/12/2026: bỏ license cũ — không hỏi mã đăng ký (license/getcoderegister) khi mở trang đăng nhập nữa
            return View("~/Views/Account/Login.cshtml", model);
        }

        [AllowAnonymous]
        public IActionResult LoginPortal()
        {
            return View("~/Views/Account/LoginPortal.cshtml");
        }

        [HttpPost]
        [AllowAnonymous]
        public async Task<JsonResult> Login(string UserName, string Password)
        {
            try
            {
                var request = new LoginRequest { Password = Password, UserName = UserName };
                if (request != null && ModelState.IsValid)
                {
                    ResponseData response = this.LoginAPI(URL_API.TAIKHOAN_LOGIN, request);
                    if (response.Status)
                    {
                        var userData = JsonConvert.DeserializeObject<MODELTaiKhoan>(response.Data.ToString());
                        _cacheService.Set(userData.UserName.ToLower() + "_info", JsonConvert.SerializeObject(userData), 60 * 12);
                        FE.Controllers.HETHONG.VaiTroController.XoaNhoQuyenFe(userData.UserName);   // 07/12/2026: đăng nhập lại = quyền + menu mới nhất (trước đây giữ bản nhớ tới 60 phút)

                        ResponseData responseConfig = this.LoginAPI(URL_API.CAIDATBAOMAT_GETSESSIONTIME, new { }, userData.Token);
                        if (responseConfig.Status)
                        {
                            FE.Helpers.Common.SessionTime = JsonConvert.DeserializeObject<int>(responseConfig.Data.ToString());
                        }

                        var claims = new List<Claim>();
                        claims.Add(new Claim(ClaimTypes.Name, userData.UserName.ToLower()));
                        var claimsIdentity = new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme);
                        var claimsPrincipal = new ClaimsPrincipal(claimsIdentity);
                        await HttpContext.SignInAsync(claimsPrincipal);
                        // 14/12/2026: đánh dấu vừa đăng nhập → trang đầu tiên hỏi chọn đơn vị nếu tài khoản thuộc ≥ 2 đơn vị (Header/Default.cshtml)
                        Response.Cookies.Append("sb_chon_dv", "1", new CookieOptions { HttpOnly = false, SameSite = SameSiteMode.Lax, Path = "/", Secure = Request.IsHttps, MaxAge = TimeSpan.FromMinutes(10) });

                        return Json(new { IsSuccess = true, Message = "", Data = userData.IsChangePass });
                    }
                    else
                    {
                        throw new Exception(response.Message);
                    }
                }
                else
                {
                    throw new Exception(CommonFunc.GetModelState(this.ModelState));
                }
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }

        [Authorize]
        public async Task<IActionResult> Logout()
        {
            // Báo rời danh sách online. Lấy token trước khi xóa cache; chạy nền để BE chậm cũng không làm chậm đăng xuất
            string cacheInfo = _cacheService.Get<string>(User.Identity.Name.Trim().ToLower() + "_info");
            if (!string.IsNullOrWhiteSpace(cacheInfo))
            {
                var token = JsonConvert.DeserializeObject<MODELTaiKhoan>(cacheInfo).Token;
                var tenMien = Request.Host.Host; _ = Task.Run(() => this.LoginAPI(URL_API.TAIKHOAN_ONLINEROIDI, new { }, token, tenMien));
            }

            List<string> cacheKeys = MemoryCache.Default.Select(kvp => kvp.Key).ToList();
            foreach (string cacheKey in cacheKeys)
            {
                if (MODELS.COMMON.UserCacheKey.BelongsTo(cacheKey, User.Identity.Name)) // 06/12: chỉ xoá cache đúng người (Contains lẫn tên chứa nhau)
                    MemoryCache.Default.Remove(cacheKey);
            }
            if (!string.IsNullOrEmpty(User.Identity?.Name)) FE.Helpers.HeThongDiemCuoi.XoaPhien(User.Identity.Name.ToLower() + "_info");   // 11/12/2026: bản dự phòng đăng nhập (cổng điều phối)
            await HttpContext.SignOutAsync();
            return RedirectToAction("Index", "Account");
        }

        #region FUNCTION
        private ResponseData LoginAPI(string action, object model, string token = "", string? tenMien = null)
        {
            ResponseData response = new ResponseData();
            try
            {
                using (var client = new HttpClient())
                {
                    client.BaseAddress = new Uri(GetBEUrl());
                    client.DefaultRequestHeaders.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));
                    client.DefaultRequestHeaders.Accept.Clear();
                    if (!string.IsNullOrWhiteSpace(token))
                        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);
                    FE.Helpers.Common.GanTenMien(client.DefaultRequestHeaders, tenMien);   // 06/12/2026: đăng nhập vào đúng CSDL của tên miền
                    var responseTask = client.PostAsJsonAsync(action, model);
                    responseTask.Wait();
                    response = ExecuteAPIResponse(responseTask);
                }
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = MODELS.COMMON.CommonFunc.ConvertExceptionToMessage(ex, "Lỗi hệ thống.");
            }
            return response;
        }

        private ResponseData ExecuteAPIResponse(Task<HttpResponseMessage> responseTask)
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

            if (result.IsSuccessStatusCode)
            {
                var readTask = result.Content.ReadAsStringAsync();
                readTask.Wait();

                if (readTask == null)
                {
                    response.Status = false;
                    response.Message = "Lỗi hệ thống";
                }
                else
                {
                    string json = readTask.Result;
                    var resultData = JsonConvert.DeserializeObject<MODELAPIBasic>(json);

                    response.Message = resultData.Message;
                    if (!resultData.Success || resultData.StatusCode != Convert.ToInt32(MODELS.COMMON.StatusCode.Success))
                    {
                        response.Status = false;
                    }
                    else
                    {
                        response.Data = resultData.Result;
                    }
                }
            }
            else if (result.StatusCode == System.Net.HttpStatusCode.InternalServerError)
            {
                response.Status = false;
                response.Message = "Máy chủ đang gặp lỗi, vui lòng thử lại sau.";   // 06/12/2026: bỏ license cũ — lỗi 500 không còn là «chưa đăng ký bản quyền»
            }
            else
            {
                response.Status = false;
                response.Message = "Lỗi hệ thống";
            }

            return response;

        }

        private string GetBEUrl()
        {
            return new ConfigurationBuilder().AddJsonFile("appsettings.json").Build().GetSection("BEUrl").Value.ToString();
        }
        #endregion

        // 06/12/2026: chủ dự án «Bỏ hết license cũ» — đã gỡ ShowLicenseInfo / SetLicense (popup nhập mã bản quyền). Bản quyền mới: /License (CauHinhHeThongController.BanQuyen.cs).
    }
}
