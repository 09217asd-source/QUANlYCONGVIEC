using FE.Constants;
using FE.Helpers;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Requests;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using MODELS.THONGKE.HOME.Dtos;
using MODELS.THONGKE.HOME.Requests;
using MODELS.THONGKE.QUANLICONGVIEC.Dtos;
using MODELS.THONGKE.QUANLICONGVIEC.Requests;
using Newtonsoft.Json;


namespace FE.Controllers
{
    public class DashboardNhanSuController : BaseController<DashboardNhanSuController>
    {
        ICacheService _cacheService;



        public DashboardNhanSuController()
        {

            _cacheService = new InMemoryCache();

        }

        [HttpPost]
        public JsonResult TongQuan()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_TONGQUAN, new { });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<MODELS.QUANLYNHANSU.PAYROLL.Dtos.TongQuanNhanSuModel>(response.Data.ToString()) : null });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message });
            }
        }

        public IActionResult Index(Guid? Id)
        {
            // 07/12/2026 gom dashboard cùng ý nghĩa: view chính «Tổng quan nhân sự» (/ThongTinNhanSu/TongQuanNhanSu), màn này là tab #dashboard
            // (nạp trong tab với ?sbgoc=1 → không chuyển nữa). Người không có quyền xem màn chính thì giữ màn cũ như trước.
            if (Request.Query["sbgoc"] != "1" && (GetPhanQuyen("thongtinnhansu_tongquannhansucontroller").IsXem || GetPhanQuyen("thongtinnhansucontroller").IsXem))
                // 12/12/2026 — chủ dự án «mặc định chọn tab đầu tiên»: menu «Tổng quan» (SYS_MENU dashboardnhansucontroller) trỏ về đây →
                // mở tab đầu «Tổng quan theo tháng», KHÔNG gắn #dashboard. Liên kết muốn mở thẳng tab «Cảnh báo & thống kê» dùng
                // /ThongTinNhanSu/TongQuanNhanSu#dashboard (link sâu #dashboard vẫn thắng ở sbTabThem).
                return Redirect("/ThongTinNhanSu/TongQuanNhanSu" + Request.QueryString.Value);

            try
            {
                MODELHome obj = new MODELHome();

                // Trang chỉ dùng các thẻ số; chi tiết nhân sự và thông báo không hiện ở đây nên không đọc
                ResponseData responseGetKPI = this.PostAPI(URL_API.HOME_GET_KPI, new { });
                if (responseGetKPI.Status)
                {
                    obj.KPICards = JsonConvert.DeserializeObject<List<MODELKPICard>>(responseGetKPI.Data.ToString());
                }

                ViewBag.PhanQuyenThongBao = GetPhanQuyen("thongbaocontroller");
                ViewBag.PhanQuyenLichCongTac = GetPhanQuyen("DangKyLichCongTac_thanhPhanController");
                //Lấy cache
                string cacheInfo = InfoHienHanh(_cacheService.Get<string>(User.Identity.Name + "_info"));   // 06/12: làm thay → người được làm thay
                var userId = Guid.Empty;
                if (!string.IsNullOrEmpty(cacheInfo))
                {
                    var taiKhoan = JsonConvert.DeserializeObject<MODELTaiKhoan>(cacheInfo);
                    userId = taiKhoan.Id;
                }
                ViewBag.UserId = userId;

                //obj.Notes = new List<MODELNote>
                //{
                //    new MODELNote
                //    {
                //        Id = Guid.NewGuid(),
                //        content = "Kendo UI là một bộ thư viện UI component (giao diện người dùng) được phát triển bởi Progress Telerik. Nó cung cấp rất nhiều component sẵn có: Grid, Chart, Scheduler, DropDown, DatePicker, Editor, Upload, v.v. Điểm mạnh của Kendo UI là nó không chỉ lo phần hiển thị mà còn tích hợp sẵn nhiều tính năng “enterprise level” (ví dụ: phân trang, lọc, sắp xếp, export Excel/PDF)."
                //    },
                //    new MODELNote
                //    {
                //        Id = Guid.NewGuid(),
                //        content = "Kendo UI chia thành nhiều “flavor” để phù hợp với framework:\r\nKendo UI for jQuery – phiên bản đầu tiên, gốc dựa trên jQuery.\r\nKendoReact – phiên bản viết thuần React, không phụ thuộc jQuery.\r\nKendo UI for Angular – viết native Angular.\r\nKendo UI for Vue – hỗ trợ Vue.\r\nKendo UI for ASP.NET MVC/Core – cho .NET developers.",
                //    },
                //    new MODELNote
                //    {
                //        Id = Guid.NewGuid(),
                //        content = "Nhiều component mạnh mẽ: Grid và Chart là hai component nổi tiếng nhất vì khả năng xử lý dữ liệu lớn, nhiều tính năng nâng cao.\r\nHỗ trợ tốt cho enterprise: có export báo cáo, localization, accessibility (hỗ trợ screen reader).\r\nThương mại, có support: nghĩa là bạn trả phí nhưng sẽ được cập nhật, fix bug, và hỗ trợ từ Telerik.",
                //    },
                //    new MODELNote
                //    {
                //        Id = Guid.NewGuid(),
                //        content = "Có phí (không như Material UI hay Bootstrap).\r\nNếu dự án nhỏ hoặc không cần nhiều tính năng nâng cao, có thể hơi \"nặng\"."
                //    },
                //};

                return View("~/Views/QuanLyNhanSu/DashboardNhanSu/Index.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        public IActionResult ThongKeCongViecCaNhan(PostThongKeCongViecCaNhanRequest? param)
        {
            try
            {
                var request = this.PostAPI(URL_API.THONGKEBAOCAOCONGVIECCANHANNEW, param);
                var ThongKeModel = new MODELThongKeKetQuaCongViecCaNhan();
                if (request.Status)
                {
                    ThongKeModel = JsonConvert.DeserializeObject<MODELThongKeKetQuaCongViecCaNhan>(request.Data.ToString());
                    return Json(ThongKeModel);
                }
                else
                {
                    throw new Exception(request.Message);
                }
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Không xuất được dữ liệu! " + ex.Message
                });
            }
        }
        public IActionResult NoPermission()
        {
            return View("~/Views/Shared/NoPermission.cshtml");
        }

        public IActionResult Error()
        {
            var exceptionFeature = HttpContext.Features.Get<IExceptionHandlerFeature>();
            return View("~/Views/Shared/Error.cshtml", exceptionFeature.Error.Message);
        }

        [HttpPost]
        [DisableRequestSizeLimit]
        [RequestFormLimits(ValueLengthLimit = int.MaxValue, MultipartBodyLengthLimit = long.MaxValue)]
        public IActionResult UploadFile(IFormCollection data)
        {
            try
            {
                var multiForm = new System.Net.Http.MultipartFormDataContent();

                // add API method parameters
                foreach (var file in data.Files)
                {
                    multiForm.Add(new StreamContent(file.OpenReadStream()), "files", file.FileName);
                }

                multiForm.Add(new StringContent(data["FolderName"]), "FolderName");

                ResponseData response = this.PostFormDataAPI(URL_API.UPLOADFILE, multiForm);

                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }

                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi upload file: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        [DisableRequestSizeLimit]
        [RequestFormLimits(ValueLengthLimit = int.MaxValue, MultipartBodyLengthLimit = int.MaxValue)]
        public async Task<ActionResult> Upload_File_Save(IEnumerable<IFormFile> uploadFileBase, string folderName)
        {
            try
            {
                var multiForm = new System.Net.Http.MultipartFormDataContent();
                if (uploadFileBase == null) throw new Exception("Không nhận được tệp đính kèm");
                // add API method parameters
                foreach (var file in uploadFileBase)
                {
                    multiForm.Add(new StreamContent(file.OpenReadStream()), "files", file.FileName);
                }

                multiForm.Add(new StringContent(folderName), "FolderName");

                ResponseData response = this.PostFormDataAPI(URL_API.UPLOADFILE, multiForm);

                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }

                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi remove file: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult Upload_File_Remove(List<string> fileNames, string folderName)
        {
            if (fileNames != null)
            {
                this.PostAPI(URL_API.UPLOADFILE_REMOVE, new MODELUploadFile { Files = fileNames, FolderName = folderName });
            }

            return Content("");
        }

        public IActionResult Download(string filePath)
        {
            try
            {
                string beAddress = new ConfigurationBuilder().AddJsonFile("appsettings.json").Build().GetSection("BEFileUrl").Value.ToString();
                // 12/12/2026: filePath chỉ là đường dẫn tương đối trên BE — chặn «://», «@», «\», «//…», «..» (tránh gọi sang máy khác / ra ngoài thư mục)
                var fp = (filePath ?? "").Trim();
                if (fp.Length == 0 || fp.Contains("://") || fp.Contains('@') || fp.Contains('\\') || fp.StartsWith("//") || fp.Split('/').Any(d => d == ".." || d == ".")) return BadRequest("Đường dẫn tệp không hợp lệ");
                string fullPath = beAddress.TrimEnd('/') + "/" + fp.TrimStart('/');
                using (var client = new HttpClient())
                {
                    // 12/12/2026: BE /Files/… sau đăng nhập → kèm mã đăng nhập người dùng
                    var maDn = MaDangNhapBE(); if (!string.IsNullOrEmpty(maDn)) client.DefaultRequestHeaders.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", maDn);
                    using (var result = client.GetAsync(fullPath).Result)
                    {
                        var fileName = Path.GetFileName(fullPath);
                        var content = result.Content.ReadAsByteArrayAsync().Result;
                        var contentType = "application/octet-stream";

                        return File(content, contentType, fileName);

                    }
                }
            }
            catch (Exception ex)
            {
                throw ex;
            }
        }

        public IActionResult ShowPopupDocumentReader(string documentUrl)
        {
            if (string.IsNullOrWhiteSpace(documentUrl))
            {
                // file mặc định nếu không có URL
                documentUrl = "/files/empty.pdf";
            }
            string beAddress = new ConfigurationBuilder().AddJsonFile("appsettings.json").Build().GetSection("BEFileUrl").Value.ToString();
            var docViewerUrl = GetDocviewerUrl();
            string fullPath = docViewerUrl + documentUrl + "&host=" + beAddress;
            ViewBag.Src = fullPath;
            return PartialView("~/Views/Home/PopupDocumnetReader.cshtml");
        }

        public IActionResult ShowPartialUploadFileInGrid(List<MODELTepDinhKem> obj, string[]? fileValidate, bool isMultiple = true)
        {
            ViewBag.IsMultiple = isMultiple;
            ViewBag.FileValidate = fileValidate ?? MODELS.COMMON.CommonConst._fileValid;
            return PartialView("~/Views/Shared/Components/UploadFileInGrid.cshtml", obj);
        }

        public ActionResult ShowPopupRecoder(MODELRecorder obj)
        {
            ViewBag.Domain = FE.Helpers.Common.TepTrinhDuyet(Request).TrimEnd('/');   // 12/12/2026: tệp qua FE (sau đăng nhập)

            return PartialView("~/Views/Home/PopupRecorder.cshtml", obj);
        }

        public ActionResult ShowPopupScanQRCode()
        {
            return PartialView("~/Views/Home/PopupScanQRCode.cshtml");
        }




        public IActionResult StreamPdf(string file)
        {
            if (string.IsNullOrWhiteSpace(file))
                file = "info/empty.pdf";

            // 12/12/2026: trước chỉ xoá «..» → đường dẫn tuyệt đối «C:\…» vẫn đọc được tệp bất kỳ trên máy chủ; nay bắt buộc nằm trong wwwroot
            string sourcePath;
            try { sourcePath = MODELS.COMMON.DuongTepAnToan.TrongGoc(Path.Combine(Directory.GetCurrentDirectory(), "wwwroot"), file); }
            catch (ArgumentException) { return BadRequest("Đường dẫn tài liệu không hợp lệ"); }
            string extension = Path.GetExtension(sourcePath).ToLowerInvariant();
            string contentType = "application/octet-stream";

            if (!System.IO.File.Exists(sourcePath))
            {
                return BadRequest("Không tồn tại tài liệu");
            }

            MemoryStream outputStream = new MemoryStream();

            try
            {
                switch (extension)
                {
                    // Office files → convert to PDF
                    case ".doc":
                    case ".docx":
                        var doc = new Aspose.Words.Document(sourcePath);
                        doc.Save(outputStream, Aspose.Words.SaveFormat.Pdf);
                        contentType = "application/pdf";
                        break;

                    case ".xls":
                    case ".xlsx":
                        var workbook = new Aspose.Cells.Workbook(sourcePath);
                        workbook.Save(outputStream, Aspose.Cells.SaveFormat.Pdf);
                        contentType = "application/pdf";
                        break;


                    // PDF
                    case ".pdf":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "application/pdf";
                        break;

                    // Images
                    case ".jpg":
                    case ".jpeg":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "image/jpeg";
                        break;

                    case ".png":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "image/png";
                        break;

                    case ".gif":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "image/gif";
                        break;

                    case ".bmp":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "image/bmp";
                        break;

                    // Video
                    case ".mp4":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "video/mp4";
                        break;

                    case ".mov":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "video/quicktime";
                        break;

                    case ".avi":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "video/x-msvideo";
                        break;

                    case ".mkv":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "video/x-matroska";
                        break;

                    // Audio
                    case ".mp3":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "audio/mpeg";
                        break;

                    case ".wav":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "audio/wav";
                        break;

                    // Text
                    case ".txt":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "text/plain";
                        break;

                    case ".csv":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "text/csv";
                        break;

                    // Archives
                    case ".zip":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "application/zip";
                        break;

                    case ".rar":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "application/vnd.rar";
                        break;

                    case ".7z":
                        outputStream = new MemoryStream(System.IO.File.ReadAllBytes(sourcePath));
                        contentType = "application/x-7z-compressed";
                        break;

                    default:
                        return BadRequest("Không hỗ trợ định dạng tệp này.");
                }

                outputStream.Position = 0;
                return File(outputStream, contentType);
            }
            catch (Exception ex)
            {
                return BadRequest($"Lỗi khi xử lý file: {ex.Message}");
            }
        }

        // View Razor gọi PDF.js và truyền URL dynamic
        public IActionResult ViewDocument(string file)
        {
            if (string.IsNullOrWhiteSpace(file))
                file = "/info/empty.pdf";
            var tenfile = Path.GetFileName(file);
            ViewBag.FileName = tenfile;
            if (string.IsNullOrWhiteSpace(file))
            {
                // file mặc định nếu không có URL
                file = "/files/empty.pdf";
            }
            string beAddress = new ConfigurationBuilder().AddJsonFile("appsettings.json").Build().GetSection("BEFileUrl").Value.ToString();
            var docViewerUrl = GetDocviewerUrl();
            string fullPath = docViewerUrl + file + "&host=" + beAddress;
            ViewBag.Src = fullPath;
            return PartialView("~/Views/Home/ViewDocument.cshtml");
        }

        #region temp ViewDocument

        // Controller


        //public IActionResult ViewDocumentbk(string fileName)
        //{
        //    if (string.IsNullOrWhiteSpace(fileName))
        //        fileName = "info/empty.pdf";

        //    fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //    string physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    var tenfile = Path.GetFileName(physicalPath);
        //    if (!System.IO.File.Exists(physicalPath))
        //    {

        //        fileName = "info/empty.pdf";
        //        fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //        physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    }


        //    string extension = Path.GetExtension(physicalPath).ToLowerInvariant();
        //    string htmlContent = string.Empty;
        //    string virtualPath = "/" + fileName.Replace("\\", "/"); // dùng cho src trong thẻ <img> <iframe>...
        //    switch (extension)
        //    {
        //        case ".doc":
        //        case ".docx":
        //            var wordDoc = new Aspose.Words.Document(physicalPath);
        //            var wordOptions = new Aspose.Words.Saving.HtmlSaveOptions
        //            {
        //                ExportImagesAsBase64 = true,
        //                ExportFontResources = true,
        //                ExportHeadersFootersMode = Aspose.Words.Saving.ExportHeadersFootersMode.FirstPageHeaderFooterPerSection,
        //                PrettyFormat = true
        //            };
        //            using (var ms = new MemoryStream())
        //            {
        //                wordDoc.Save(ms, wordOptions);
        //                ms.Position = 0;
        //                using var reader = new StreamReader(ms);
        //                htmlContent = reader.ReadToEnd();
        //            }
        //            break;

        //        case ".xls":
        //        case ".xlsx":
        //            var workbook = new Aspose.Cells.Workbook(physicalPath);
        //            var excelOptions = new Aspose.Cells.HtmlSaveOptions
        //            {
        //                ExportImagesAsBase64 = true,
        //                ExportActiveWorksheetOnly = true,
        //                PresentationPreference = true
        //            };
        //            using (var ms = new MemoryStream())
        //            {
        //                workbook.Save(ms, excelOptions);
        //                ms.Position = 0;
        //                using var reader = new StreamReader(ms);
        //                htmlContent = reader.ReadToEnd();
        //            }
        //            break;

        //        case ".ppt":
        //        case ".pptx":
        //            var presentation = new Aspose.Slides.Presentation(physicalPath);
        //            var slidesOptions = new Aspose.Slides.Export.HtmlOptions
        //            {
        //                HtmlFormatter = Aspose.Slides.Export.HtmlFormatter.CreateDocumentFormatter("", false),

        //                SlideImageFormat = new Aspose.Slides.Export.SlideImageFormat
        //                {

        //                }
        //            };

        //            using (var stream = new MemoryStream())
        //            {
        //                presentation.Save(stream, Aspose.Slides.Export.SaveFormat.Html, slidesOptions);
        //                stream.Position = 0;
        //                using var reader = new StreamReader(stream);
        //                htmlContent = reader.ReadToEnd();
        //            }
        //            break;

        //        case ".pdf":
        //            var pdf = new Aspose.Pdf.Document(physicalPath);
        //            using (var stream = new MemoryStream())
        //            {
        //                var options = new Aspose.Pdf.HtmlSaveOptions
        //                {
        //                    PartsEmbeddingMode = Aspose.Pdf.HtmlSaveOptions.PartsEmbeddingModes.EmbedAllIntoHtml,
        //                    RasterImagesSavingMode = Aspose.Pdf.HtmlSaveOptions.RasterImagesSavingModes.AsEmbeddedPartsOfPngPageBackground,
        //                    CompressSvgGraphicsIfAny = true,
        //                    FontSavingMode = Aspose.Pdf.HtmlSaveOptions.FontSavingModes.AlwaysSaveAsWOFF
        //                };

        //                pdf.Save(stream, options);
        //                stream.Position = 0;
        //                using var reader = new StreamReader(stream);
        //                htmlContent = reader.ReadToEnd();
        //            }
        //            break;


        //        case ".jpg":
        //        case ".jpeg":
        //        case ".png":
        //        case ".gif":
        //        case ".bmp":
        //            htmlContent = $"<img src='{virtualPath}' style='max-width:100%; height:auto;' />";
        //            break;

        //        case ".mp4":
        //        case ".mov":
        //        case ".avi":
        //        case ".mkv":
        //            htmlContent = $"<video width='100%' height='auto' controls><source src='{virtualPath}' type='video/mp4'>Trình duyệt không hỗ trợ video.</video>";
        //            break;

        //        case ".mp3":
        //        case ".wav":
        //            htmlContent = $"<audio controls><source src='{virtualPath}' type='audio/mpeg'>Trình duyệt không hỗ trợ audio.</audio>";
        //            break;

        //        case ".txt":
        //        case ".csv":
        //            htmlContent = $"<iframe src='{virtualPath}' style='width:100%; height:600px; border:none;'></iframe>";
        //            break;

        //        case ".zip":
        //        case ".rar":
        //        case ".7z":
        //            htmlContent = $"<p><i class='fas fa-file-archive text-muted'></i> <a href='{virtualPath}' download>Tải xuống tệp nén</a></p>";
        //            break;

        //        default:
        //            htmlContent = $"<p>Định dạng <b>{extension}</b> chưa hỗ trợ xem trực tiếp. <a href='{virtualPath}' download>Tải xuống</a></p>";
        //            break;
        //    }
        //    try
        //    {

        //    }
        //    catch (Exception ex)
        //    {
        //        htmlContent = $"<div class='alert alert-danger'>Không thể hiển thị tệp: {ex.Message}</div>";
        //    }

        //    ViewBag.FileName = tenfile;
        //    ViewBag.HtmlContent = htmlContent;
        //    return PartialView("~/Views/Home/ViewDocument.cshtml");
        //}


        //public IActionResult ViewDocument(string fileName)
        //{
        //    if (string.IsNullOrWhiteSpace(fileName))
        //        fileName = "info/empty.pdf";

        //    fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //    string physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    var fileOnly = Path.GetFileName(physicalPath);

        //    if (!System.IO.File.Exists(physicalPath))
        //    {
        //        fileName = "info/empty.pdf";
        //        fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //        physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    }


        //    string htmlContent = string.Empty;
        //    List<string> htmlPages = new List<string>();

        //    using (var viewer = new GroupDocs.Viewer.Viewer(physicalPath))
        //    {
        //        // Chuẩn bị viewOptions mà không cần lambda trả về MemoryStream
        //        var viewOptions = GroupDocs.Viewer.Options.HtmlViewOptions.ForEmbeddedResources(
        //            pageNumber => new MemoryStream(),
        //            (pageNumber, stream) =>
        //            {
        //                using var reader = new StreamReader(stream);
        //                var content = reader.ReadToEnd();
        //                htmlPages.Add(content);
        //            });

        //        viewer.View(viewOptions);


        //    }

        //    ViewBag.FileName = fileOnly;
        //    ViewBag.HtmlContent = string.Join("<hr/>", htmlPages); ;
        //    return PartialView("~/Views/Home/ViewDocument.cshtml");
        //}
        //public IActionResult ViewDocument(string fileName)
        //{
        //    if (string.IsNullOrWhiteSpace(fileName))
        //        fileName = "info/empty.pdf";

        //    fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //    var physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));

        //    if (!System.IO.File.Exists(physicalPath))
        //    {
        //        fileName = "info/empty.pdf";
        //        fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //        physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    }

        //    var htmlPages = new List<string>();

        //    using (var viewer = new GroupDocs.Viewer.Viewer(physicalPath))
        //    {
        //        var htmlViewOptions = HtmlViewOptions.ForEmbeddedResources(
        //            pageNumber => new MemoryStream(),
        //            (pageNumber, stream) =>
        //            {
        //                stream.Position = 0;
        //                using var reader = new StreamReader(stream);
        //                htmlPages.Add(reader.ReadToEnd());
        //            });

        //        viewer.View(htmlViewOptions);
        //    }

        //    ViewBag.FileName = Path.GetFileName(physicalPath);
        //    ViewBag.HtmlContent = string.Join("<hr style='margin:20px 0;'/>", htmlPages);
        //    return PartialView("~/Views/Home/ViewDocument.cshtml");
        //}
        //public ActionResult LoadDocumentTemplate(string documentUrl, string documentMode, bool isDownLoad = true)
        //{
        //    string doc_name = documentUrl;
        //    if (string.IsNullOrWhiteSpace(doc_name))
        //    {
        //        return Forbid("Tên tài liệu không hợp lệ");
        //    }
        //    string raw_mode = documentMode;
        //    bool HTML_mode;
        //    if (raw_mode == "1")
        //    {
        //        HTML_mode = false;
        //    }
        //    else if (raw_mode == "2")
        //    {
        //        HTML_mode = true;
        //    }
        //    else
        //    {
        //        return BadRequest("Tham số 'documentMode' không hợp lệ.");
        //    }
        //    ViewBag.Filename = doc_name;
        //    ViewBag.Mode = HTML_mode;
        //    ViewBag.Download = isDownLoad;
        //    return PartialView("~/Views/Home/DocumentTemplate.cshtml");
        //}

        //public IActionResult ViewDocument(string fileName)
        //{
        //    if (string.IsNullOrWhiteSpace(fileName))
        //        fileName = "info/empty.pdf";

        //    fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //    string physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));

        //    if (!System.IO.File.Exists(physicalPath))
        //    {
        //        fileName = "info/empty.pdf";
        //        fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //        physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    }
        //    ViewBag.FileName = Path.GetFileName(physicalPath);
        //    ViewData["DocumnetUrl"] = physicalPath;


        //    ViewBag.Src = physicalPath;

        //    return PartialView("~/Views/Home/ViewDocument.cshtml");
        //}
        //public IActionResult ViewDocument(string fileName)
        //{
        //    if (string.IsNullOrWhiteSpace(fileName))
        //        fileName = "info/empty.pdf";

        //    fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //    string physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));

        //    if (!System.IO.File.Exists(physicalPath))
        //    {
        //        fileName = "info/empty.pdf";
        //        fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //        physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    }
        //    ViewBag.Src = physicalPath;
        //    //var outputDir = Path.Combine(_env.WebRootPath, "viewer-temp", Guid.NewGuid().ToString());
        //    //Directory.CreateDirectory(outputDir);

        //    //using (var viewer = new GroupDocs.Viewer.Viewer(physicalPath))
        //    //{
        //    //    var viewOptions = HtmlViewOptions.ForEmbeddedResources(outputDir);
        //    //    viewer.View(viewOptions);
        //    //}

        //    //ViewBag.FileName = Path.GetFileName(fileName);
        //    //ViewBag.Pages = Directory.GetFiles(outputDir, "*.html")
        //    //    .OrderBy(f => f)
        //    //    .Select(f => "/" + Path.GetRelativePath(_env.WebRootPath, f).Replace("\\", "/"))
        //    //    .ToList();

        //    return PartialView("~/Views/Home/ViewDocument.cshtml");
        //}
        //public IActionResult ViewDocument(string fileName)
        //{
        //    if (string.IsNullOrWhiteSpace(fileName))
        //        fileName = "info/empty.pdf";

        //    fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //    string physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    string fileOnly = Path.GetFileName(physicalPath);

        //    if (!System.IO.File.Exists(physicalPath))
        //    {
        //        fileName = "info/empty.pdf";
        //        physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    }

        //    var htmlPages = new List<string>();

        //    using (var viewer = new GroupDocs.Viewer.Viewer(physicalPath))
        //    {
        //        var htmlViewOptions = HtmlViewOptions.ForEmbeddedResources(
        //      pageNumber => new MemoryStream(),
        //      (pageNumber, stream) =>
        //      {
        //          stream.Position = 0;
        //          using var reader = new StreamReader(stream);
        //          htmlPages.Add(reader.ReadToEnd());
        //      });

        //        viewer.View(htmlViewOptions);
        //    }

        //    ViewBag.FileName = Path.GetFileName(physicalPath);
        //    ViewBag.HtmlPages = htmlPages;



        //    return PartialView("~/Views/Home/ViewDocument.cshtml");
        //}

        #endregion

        // Lịch công tác
        public IActionResult GetListLichCongTac(PostDangKyLichCongTac_ThanhPhanGetListPagingRequest request)
        {
            try
            {

                var currentUser = HttpContext.User.Identity.Name;

                request.PageIndex -= 1;
                request.TextSearch = request.TextSearch == null ? string.Empty : request.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.HOME_GET_LICH_CONG_TAC, request);
                var result = new List<MODELDangKyLichCongTac_ThanhPhan>();
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELDangKyLichCongTac_ThanhPhan>>(dataResult.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                ViewBag.PhanQuyenLichCongTac = GetPhanQuyen("DangKyLichCongTac_thanhPhanController");

                return PartialView("~/Views/Home/_ListLichCongTacPartial.cshtml", result);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        MODELPhanQuyen GetPhanQuyen(string controllerName)
        {
            List<MODELPhanQuyen> fullRole = new List<MODELPhanQuyen>();

            //Lấy cache
            string cacheMenu = _cacheService.Get<string>(GetUserName() + "_menu");
            string cacheRole = _cacheService.Get<string>(KhoaRoleHienHanh());
            string cacheGroupRole = _cacheService.Get<string>(GetUserName() + "_grouprole");

            if (string.IsNullOrEmpty(cacheRole))
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETPHANQUYEN, new { UserId = GetUserId() });
                if (response.Status)
                {
                    _cacheService.Set(KhoaRoleHienHanh(), response.Data.ToString(), PhutNhoQuyen());   // 06/12: uỷ quyền
                    fullRole = JsonConvert.DeserializeObject<List<MODELPhanQuyen>>(response.Data.ToString());
                }
            }
            else
            {
                fullRole = JsonConvert.DeserializeObject<List<MODELPhanQuyen>>(cacheRole);
            }
            if (string.IsNullOrEmpty(cacheMenu))
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETLISTMENU, new { UserId = GetUserId() });
                if (response.Status)
                {
                    _cacheService.Set(GetUserName() + "_menu", response.Data.ToString(), PhutNhoQuyen());   // 06/12: uỷ quyền
                }
            }
            if (string.IsNullOrEmpty(cacheGroupRole))
            {
                ResponseData response = this.PostAPI(URL_API.NHOMQUYEN_GETALL, new GetAllRequest());
                if (response.Status)
                {
                    _cacheService.Set(GetUserName() + "_grouprole", response.Data.ToString(), 60);
                }
            }

            MODELPhanQuyen result = fullRole.FirstOrDefault(x => x.ControllerName == controllerName.ToLower());
            result = result == null ? new MODELPhanQuyen { ControllerName = controllerName.ToLower() } : FE.Helpers.DocNho.BanRieng(result);

            return FE.Helpers.Common.ToanQuyenCeo(result, GetUserName());
        }

        // Chart Bug
        public IActionResult GetBugChartData(POSTBugChartRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GET_BUG_CHART, request);
                var result = new List<MODELBugChart>();
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELBugChart>>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(new { IsSuccess = true, Message = "", Data = result });
            }
            catch (Exception ex)
            {
                string message = "Lỗi lấy thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        // Trạng thái nhân viên
        public IActionResult GetListTrangThaiNhanVien([DataSourceRequest] DataSourceRequest request, GetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELTrangThaiNhanVien>();

                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.HOME_GET_LIST_TRANG_THAI_NHAN_VIEN, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    // Chấp nhận cả dạng phân trang {Data, TotalRow} lẫn mảng thẳng (một số nguồn trả mảng) → không còn lỗi "Cannot deserialize JSON array"
                    var tho = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString());
                    long tong;
                    if (tho is Newtonsoft.Json.Linq.JArray mang) { result = mang.ToObject<List<MODELTrangThaiNhanVien>>() ?? new(); tong = result.Count; }
                    else { var dataResult = tho.ToObject<GetListPagingResponse>(); result = dataResult?.Data == null ? new() : JsonConvert.DeserializeObject<List<MODELTrangThaiNhanVien>>(dataResult.Data.ToString()) ?? new(); tong = dataResult?.TotalRow ?? result.Count; }
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = (int)tong;
                    dataSourceResult.Data = result;
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(dataSourceResult);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }
    }
}