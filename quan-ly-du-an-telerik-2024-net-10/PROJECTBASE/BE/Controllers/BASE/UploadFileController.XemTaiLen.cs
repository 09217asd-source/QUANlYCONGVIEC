using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.BASE
{
    /* 06/12/2026 — XEM TÀI LIỆU KHÔNG NẰM TRÊN MÁY CHỦ TỆP: tệp Word / Excel / PowerPoint định dạng cũ (.doc .xls .ppt), .rtf .odt .ods
       lấy ra từ tệp nén (.zip/.rar), đính kèm thư (.eml/.msg) hay lưu trong DB — trình duyệt gửi nội dung lên, máy chủ chuyển PDF (cùng bộ chuyển với xem-pdf),
       không lưu tệp gốc; bản PDF nhớ theo SHA-256 nội dung trong kho tạm smartbee-xem (dọn sau 7 ngày). Tối đa 80 MB. */
    public partial class UploadFileController
    {
        private const long XEM_TOI_DA = 80L * 1024 * 1024;

        [HttpPost, Route("xem-pdf-tai-len")]
        [RequestSizeLimit(XEM_TOI_DA + 1024 * 1024)]
        [RequestFormLimits(MultipartBodyLengthLimit = XEM_TOI_DA + 1024 * 1024)]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> XemPdfTaiLen(IFormFile file, CancellationToken huy)
        {
            if (file == null || file.Length == 0) return Content400("Không nhận được tệp.");
            if (file.Length > XEM_TOI_DA) return Content400("Tài liệu vượt quá 80 MB, vui lòng tải tệp về.");
            var duoi = Path.GetExtension(file.FileName ?? "").ToLowerInvariant();
            if (!LoaiChuyen(duoi, out var word, out var slide)) return Content400("Chưa hỗ trợ xem trực tiếp định dạng này, vui lòng tải tệp về.");

            Directory.CreateDirectory(_khoXem); DonKho();
            var nguon = Path.Combine(_khoXem, Guid.NewGuid().ToString("N") + duoi);
            try
            {
                string khoa;
                await using (var ghi = new FileStream(nguon, FileMode.CreateNew, FileAccess.ReadWrite, FileShare.None, 81920, FileOptions.Asynchronous))
                {
                    await file.CopyToAsync(ghi, huy);
                    ghi.Position = 0;
                    khoa = "tl-" + Convert.ToHexString(await System.Security.Cryptography.SHA256.HashDataAsync(ghi, huy))[..40] + duoi.TrimStart('.');
                }
                var ban = Path.Combine(_khoXem, khoa + ".pdf");
                if (!System.IO.File.Exists(ban))
                {
                    var khoaGiu = _dangChuyen.GetOrAdd(khoa, _ => new SemaphoreSlim(1, 1));
                    await khoaGiu.WaitAsync(huy);
                    try
                    {
                        if (!System.IO.File.Exists(ban))
                        {
                            var tam = Path.Combine(_khoXem, Guid.NewGuid().ToString("N") + ".tam");
                            ChuyenPdf(nguon, word, slide, tam);
                            System.IO.File.Move(tam, ban, true);
                        }
                    }
                    catch (OperationCanceledException) { throw; }
                    catch (Exception ex)
                    {
                        LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi XEM PDF TẢI LÊN"), ex);
                        return Content400("Không mở được tài liệu, vui lòng tải tệp về.");
                    }
                    finally { khoaGiu.Release(); _dangChuyen.TryRemove(khoa, out _); }
                }
                return TraPdf(ban, System.IO.File.GetLastWriteTimeUtc(ban));
            }
            finally { try { System.IO.File.Delete(nguon); } catch { } }
        }

        /// <summary>06/12/2026: đuôi tệp máy chủ chuyển được sang PDF — Word (Aspose.Words), PowerPoint (Aspose.Slides — .pptx/.ppsx khi trình duyệt không dựng được), còn lại Excel (Aspose.Cells).</summary>
        internal static bool LoaiChuyen(string duoi, out bool word, out bool slide)
        {
            word = duoi is ".doc" or ".docx" or ".docm" or ".dot" or ".dotx" or ".dotm" or ".odt" or ".ott" or ".rtf";
            slide = duoi is ".ppt" or ".pps" or ".pot" or ".pptx" or ".ppsx";
            var excel = duoi is ".xls" or ".xlsx" or ".xlsm" or ".xlsb" or ".xlt" or ".xltx" or ".xltm" or ".ods" or ".ots" or ".csv";
            return word || slide || excel;
        }

        /// <summary>Chuyển Word / Excel / PowerPoint sang PDF bằng Aspose (Libs) — dùng chung xem-pdf và xem-pdf-tai-len.</summary>
        private static void ChuyenPdf(string duong, bool word, bool slide, string tam)
        {
            if (word) new Aspose.Words.Document(duong).Save(tam, Aspose.Words.SaveFormat.Pdf);
            else if (slide)
            {
                System.Text.Encoding.RegisterProvider(System.Text.CodePagesEncodingProvider.Instance);   // bản Slides cũ đọc bảng mã IBM437 — .NET 8 cần đăng ký
                using var tr = new Aspose.Slides.Presentation(duong);
                tr.Save(tam, Aspose.Slides.Export.SaveFormat.Pdf);
            }
            else
            {
                using var wb = new Aspose.Cells.Workbook(duong);
                foreach (Aspose.Cells.Worksheet ws in wb.Worksheets) { ws.PageSetup.FitToPagesWide = 1; ws.PageSetup.FitToPagesTall = 0; }
                wb.Save(tam, new Aspose.Cells.PdfSaveOptions { AllColumnsInOnePagePerSheet = true });
            }
        }
    }
}
