using System.Linq;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;

namespace BE.Controllers.BASE
{
    [Route("api/[controller]")]
    [ApiController]
    public partial class UploadFileController : BaseController<UploadFileController>
    {
        IWebHostEnvironment _webHostEnvironment;

        public UploadFileController(IWebHostEnvironment webHostEnvironment)
        {
            _webHostEnvironment = webHostEnvironment;
        }

        [HttpPost]
        [DisableRequestSizeLimit]
        [RequestFormLimits(ValueLengthLimit = int.MaxValue, MultipartBodyLengthLimit = long.MaxValue)]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> Post(List<IFormFile> files, [FromForm] string FolderName)
        {
            try
            {
                // 12/12/2026: chặn ghi ra ngoài thư mục tạm (RaSoat_TongThe_12-12 mục 1.1) — tên thư mục chỉ dạng GUID, tên tệp chỉ phần tên + không nhận tệp chạy được
                var folderPath = MODELS.COMMON.DuongTepAnToan.ThuMucTam(_webHostEnvironment.WebRootPath, FolderName);
                var tenTep = (files ?? new List<IFormFile>()).Where(f => f.Length > 0).Select(f => MODELS.COMMON.DuongTepAnToan.TenTep(f.FileName)).ToList();   // kiểm hết trước khi ghi tệp nào
                if (!Directory.Exists(folderPath))
                    Directory.CreateDirectory(folderPath);

                var thu = 0;
                foreach (var file in files ?? new List<IFormFile>())
                {
                    if (file.Length > 0)
                    {
                        using (var stream = new FileStream(MODELS.COMMON.DuongTepAnToan.TrongGoc(folderPath, tenTep[thu++]), FileMode.Create))
                        {
                            await file.CopyToAsync(stream);
                        }
                    }
                }

                return Ok(new ApiOkResponse(result: null, success: true, statusCode: (int)MODELS.COMMON.StatusCode.Success, message: ""));
            }

            catch (ArgumentException ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi UPLOAD FILE"), ex);
                return BadRequest(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        private static readonly System.Collections.Concurrent.ConcurrentDictionary<string, SemaphoreSlim> _dangChuyen = new();
        private static readonly string _khoXem = Path.Combine(Path.GetTempPath(), "smartbee-xem");
        private static DateTime _donKho = DateTime.MinValue;

        // Xem tài liệu trên trình duyệt: PDF trả thẳng, Word và Excel chuyển một lần rồi dùng lại tới khi tệp gốc thay đổi
        [HttpGet, Route("xem-pdf")]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> XemPdf(string file, CancellationToken huy)
        {
            var goc = Path.GetFullPath(_webHostEnvironment.WebRootPath).TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
            string duong;
            try { var tg = (file ?? "").Trim().Replace('\\', '/').TrimStart('~').TrimStart('/'); if (tg.StartsWith("wwwroot/", StringComparison.OrdinalIgnoreCase)) tg = tg.Substring(8); duong = Path.GetFullPath(Path.Combine(goc, tg)); } catch { return Content400("Đường dẫn tài liệu không hợp lệ."); }
            if (!duong.StartsWith(goc, StringComparison.OrdinalIgnoreCase)) return Content400("Đường dẫn tài liệu không hợp lệ.");
            var tep = TimTep(duong);   // 06/12/2026: tên tiếng Việt lưu NFD (tải lên từ Mac) / NFC khác dạng trên ổ đĩa vẫn tìm được
            if (tep == null) return NotFound();
            duong = tep.FullName;
            var duoi = tep.Extension.ToLowerInvariant();
            if (duoi == ".pdf") return TraPdf(duong, tep.LastWriteTimeUtc);
            if (!LoaiChuyen(duoi, out var word, out var slide)) return Content400("Chưa hỗ trợ xem trực tiếp định dạng này, vui lòng tải tệp về.");   // 06/12/2026: danh sách đuôi dùng chung (UploadFileController.XemTaiLen.cs)
            if (tep.Length > 80L * 1024 * 1024) return Content400("Tài liệu vượt quá 80 MB, vui lòng tải tệp về.");
            var khoa = Convert.ToHexString(System.Security.Cryptography.SHA256.HashData(System.Text.Encoding.UTF8.GetBytes(duong.ToLowerInvariant() + "|" + tep.Length + "|" + tep.LastWriteTimeUtc.Ticks)))[..40];
            var ban = Path.Combine(_khoXem, khoa + ".pdf");
            if (!System.IO.File.Exists(ban))
            {
                var khoaGiu = _dangChuyen.GetOrAdd(khoa, _ => new SemaphoreSlim(1, 1));
                await khoaGiu.WaitAsync(huy);
                try
                {
                    if (!System.IO.File.Exists(ban))
                    {
                        Directory.CreateDirectory(_khoXem); DonKho();
                        var tam = Path.Combine(_khoXem, Guid.NewGuid().ToString("N") + ".tam");
                        ChuyenPdf(duong, word, slide, tam);   // 06/12/2026: dùng chung với xem-pdf-tai-len (UploadFileController.XemTaiLen.cs)
                        System.IO.File.Move(tam, ban, true);
                    }
                }
                catch (OperationCanceledException) { throw; }
                catch (Exception ex)
                {
                    LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi XEM PDF"), ex);
                    return Content400("Không mở được tài liệu, vui lòng tải tệp về.");
                }
                finally { khoaGiu.Release(); _dangChuyen.TryRemove(khoa, out _); }
            }
            return TraPdf(ban, tep.LastWriteTimeUtc);
        }
        /// <summary>06/12/2026: tìm tệp theo đường dẫn, thử thêm dạng Unicode NFC / NFD của tên (và thư mục) — null nếu không có.</summary>
        private static FileInfo TimTep(string duong)
        {
            var thu = new List<string> { duong };
            foreach (var dang in new[] { System.Text.NormalizationForm.FormC, System.Text.NormalizationForm.FormD })
                try { var n = duong.Normalize(dang); if (!thu.Contains(n)) thu.Add(n); } catch { }
            foreach (var d in thu) { var f = new FileInfo(d); if (f.Exists) return f; }
            // 16/12/2026: tệp đã tối ưu (kho tệp thông minh, «x.pdf.sbz») → bản giải nén trong thư mục đệm (chỉ để đọc: xem trước / ảnh nhỏ)
            foreach (var d in thu)
                try { var dd = MODELS.COMMON.KhoTepDoc.DuongDoc(d, BE.Helper.KhoTep.KhoTepPhucVu.ThuMucDem); if (dd != null) return new FileInfo(dd); } catch { }
            try
            {   // thư mục đúng nhưng tên tệp khác dạng chuẩn hoá → so tên đã chuẩn hoá trong thư mục
                var thuMuc = new DirectoryInfo(Path.GetDirectoryName(duong) ?? "");
                if (!thuMuc.Exists) thuMuc = new DirectoryInfo((Path.GetDirectoryName(duong) ?? "").Normalize(System.Text.NormalizationForm.FormC));
                if (!thuMuc.Exists) thuMuc = new DirectoryInfo((Path.GetDirectoryName(duong) ?? "").Normalize(System.Text.NormalizationForm.FormD));
                if (!thuMuc.Exists) return null;
                var ten = Path.GetFileName(duong).Normalize(System.Text.NormalizationForm.FormC);
                return thuMuc.EnumerateFiles().FirstOrDefault(f => string.Equals(f.Name.Normalize(System.Text.NormalizationForm.FormC), ten, StringComparison.OrdinalIgnoreCase));
            }
            catch { return null; }
        }
        private IActionResult TraPdf(string duong, DateTime sua)
        {
            Response.Headers["Cache-Control"] = "private,max-age=300";
            return PhysicalFile(duong, "application/pdf", new DateTimeOffset(sua), null, enableRangeProcessing: true);
        }
        private IActionResult Content400(string tin) => new ContentResult { StatusCode = 400, Content = tin, ContentType = "text/plain; charset=utf-8" };
        // Bản chuyển cũ hơn 7 ngày thì bỏ, mỗi ngày dọn một lần
        private static void DonKho()
        {
            if (DateTime.UtcNow - _donKho < TimeSpan.FromDays(1)) return;
            _donKho = DateTime.UtcNow;
            foreach (var t in new DirectoryInfo(_khoXem).GetFiles()) if (t.LastWriteTimeUtc < DateTime.UtcNow.AddDays(-7)) try { t.Delete(); } catch { }
        }

        [AttributePermission(Action = ActionType.NONE)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("remove")]
        public async Task<IActionResult> Remove(MODELUploadFile param)
        {
            try
            {
                // 10/12: chặn đi ngược thư mục (lệnh mở cho mọi người đăng nhập — chỉ xoá trong Files/Temp/UploadFile)
                static bool TenAnToan(string? t) => !string.IsNullOrWhiteSpace(t) && !t.Contains("..") && t.IndexOfAny(new[] { '/', '\\', ':' }) < 0;
                if (!TenAnToan(param.FolderName) || param.Files == null || !param.Files.All(TenAnToan)) throw new ArgumentException("Tên thư mục / tệp không hợp lệ");
                var folderPath = Path.Combine(_webHostEnvironment.WebRootPath, "Files/Temp/UploadFile/" + param.FolderName);
                if (!Directory.Exists(folderPath)) throw new Exception("Không tìm thấy thư mục");

                foreach (var file in param.Files)
                {
                    if (System.IO.File.Exists(Path.Combine(folderPath, file)))
                    {
                        System.IO.File.Delete(Path.Combine(folderPath, file));
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy tệp đính kèm");
                    }
                }

                return Ok(new ApiOkResponse(result: null, success: true, statusCode: (int)MODELS.COMMON.StatusCode.Success, message: ""));
            }

            catch (ArgumentException ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi REMOVE FILE"), ex);
                return BadRequest(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        //vunx thêm dùng để lấy file khi dùng grid và đẩy file từ grid lên tệp đính kèm
        //Directory.GetCurrentDirectory(),
        [HttpPost, Route("GetListFileUpload")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListFileUpload([FromBody] RequestGetListFileUpload request)
        {
            try
            {
                var result = new List<MODELTepDinhKem>();

                if (string.IsNullOrWhiteSpace(request?.FolderName))
                    return BadRequest("Tên thư mục không hợp lệ.");

                var folderName = Path.GetFileName(request.FolderName);

                if (folderName != request.FolderName)
                    return BadRequest("Tên thư mục không hợp lệ.");

                var uploadFolder = Path.Combine(
                    Directory.GetCurrentDirectory(),
                    "wwwroot",
                    "Files",
                    "Temp",
                    "UploadFile",
                    folderName
                );

                if (Directory.Exists(uploadFolder))
                {
                    foreach (var filePath in Directory.GetFiles(uploadFolder))
                    {
                        var fileInfo = new FileInfo(filePath);

                        result.Add(new MODELTepDinhKem
                        {
                            Id = Guid.NewGuid(),
                            RefType = 0,
                            LienKetId = Guid.Empty,
                            TenFile = Path.GetFileNameWithoutExtension(filePath),
                            TenMoRong = fileInfo.Extension,
                            DoLon = fileInfo.Length,
                            Url = $"Files/Temp/UploadFile/{folderName}/{fileInfo.Name}",
                            TenTapTinFull = fileInfo.Name
                        });
                    }
                }

                return Ok(new ApiOkResponse(result));
            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }

        [HttpPost, Route("RemoveFileUpload")]
        [AttributePermission(Action = ActionType.NONE)]
        public string RemoveFileUpload(RequestRemoveFileUpload request)
        {
            if (request == null)
                throw new Exception("Dữ liệu không hợp lệ.");

            if (string.IsNullOrWhiteSpace(request.FolderUpload))
                return string.Empty;

            // Kiểm tra tên thư mục
            var folderName = Path.GetFileName(request.FolderUpload);

            if (folderName != request.FolderUpload)
                throw new Exception("Tên thư mục không hợp lệ.");

            // Đường dẫn thư mục upload tạm tại BE
            var uploadRoot = Path.GetFullPath(
                Path.Combine(
                    Directory.GetCurrentDirectory(),
                    "wwwroot",
                    "Files",
                    "Temp",
                    "UploadFile"
                )
            );

            var folderPath = Path.GetFullPath(
                Path.Combine(uploadRoot, folderName)
            );

            // Kiểm tra đường dẫn nằm trong thư mục upload
            var rootPath = uploadRoot.TrimEnd(
                Path.DirectorySeparatorChar,
                Path.AltDirectorySeparatorChar
            ) + Path.DirectorySeparatorChar;

            if (!folderPath.StartsWith(
                rootPath,
                StringComparison.OrdinalIgnoreCase))
            {
                throw new Exception("Đường dẫn thư mục không hợp lệ.");
            }

            // Thư mục không tồn tại
            if (!Directory.Exists(folderPath))
                return string.Empty;

            // Lấy danh sách tên file tạm cần giữ lại
            var listFileTam = (request.ListTepDinhKem
                    ?? new List<MODELTepDinhKem>())
                .Where(x => x != null && x.LienKetId == Guid.Empty)
                .Select(x => x.TenTapTinFull)
                .Where(x => !string.IsNullOrWhiteSpace(x))
                .Select(x =>
                {
                    var fileName = Path.GetFileName(x);

                    // Loại bỏ dữ liệu tên file không hợp lệ
                    return string.Equals(fileName, x, StringComparison.Ordinal)
                        ? fileName
                        : null;
                })
                .Where(x => !string.IsNullOrWhiteSpace(x))
                .ToHashSet(StringComparer.OrdinalIgnoreCase);

            // Lấy toàn bộ file thực tế trong thư mục tạm
            var files = Directory.GetFiles(
                folderPath,
                "*",
                SearchOption.TopDirectoryOnly
            );

            // Xóa các file không còn trong danh sách
            foreach (var filePath in files)
            {
                var fileName = Path.GetFileName(filePath);

                if (!listFileTam.Contains(fileName))
                {
                    System.IO.File.Delete(filePath);
                }
            }

            // Kiểm tra thư mục còn file hay không
            if (!Directory.GetFiles(
                folderPath,
                "*",
                SearchOption.TopDirectoryOnly
            ).Any())
            {
                Directory.Delete(folderPath, true);
                return string.Empty;
            }

            // Vẫn còn file trong thư mục
            return folderName;
        }
    }
}
