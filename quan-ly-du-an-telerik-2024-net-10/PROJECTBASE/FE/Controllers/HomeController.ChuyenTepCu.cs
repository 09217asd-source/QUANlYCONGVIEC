using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Linq;

namespace FE.Controllers
{
    // 12/12/2026 — «Tạo công việc từ tệp» (sb-cv-tutep.js): tệp Office cũ / định dạng mở không đọc được trên trình duyệt
    // (.doc .rtf .odt → .docx; .xls .ods → .xlsx) được chuyển TRONG BỘ NHỚ bằng Aspose sẵn có (như trình xem tài liệu),
    // trả lại tệp mới để trình duyệt đọc bằng đúng bộ đọc .docx / .xlsx đang dùng. Không ghi đĩa, không lưu tệp, không gọi BE.
    public partial class HomeController
    {
        static readonly string[] DUOI_WORD_CU = { ".doc", ".rtf", ".odt" };
        static readonly string[] DUOI_EXCEL_CU = { ".xls", ".ods" };
        const long TOI_DA_TEP_CU = 25L * 1024 * 1024;

        [HttpPost]
        [RequestSizeLimit(TOI_DA_TEP_CU + 1024 * 1024)]
        [RequestFormLimits(MultipartBodyLengthLimit = TOI_DA_TEP_CU + 1024 * 1024)]
        public IActionResult ChuyenTepCu(IFormFile? tep)
        {
            if (User?.Identity?.IsAuthenticated != true) return StatusCode(401);
            if (tep == null || tep.Length == 0) return BadRequest("Chưa có tệp.");
            if (tep.Length > TOI_DA_TEP_CU) return BadRequest("Tệp lớn hơn 25 MB.");
            var duoi = (Path.GetExtension(tep.FileName ?? "") ?? "").ToLowerInvariant();
            var ten = Path.GetFileNameWithoutExtension(tep.FileName ?? "tep");
            try
            {
                using var vao = new MemoryStream();
                tep.CopyTo(vao); vao.Position = 0;
                var ra = new MemoryStream();
                if (DUOI_WORD_CU.Contains(duoi))
                {
                    var tl = new Aspose.Words.Document(vao, new Aspose.Words.Loading.LoadOptions { LoadFormat = Aspose.Words.LoadFormat.Auto });
                    tl.Save(ra, Aspose.Words.SaveFormat.Docx);
                    ra.Position = 0;
                    return File(ra, "application/vnd.openxmlformats-officedocument.wordprocessingml.document", ten + ".docx");
                }
                if (DUOI_EXCEL_CU.Contains(duoi))
                {
                    var wb = new Aspose.Cells.Workbook(vao, new Aspose.Cells.LoadOptions(duoi == ".ods" ? Aspose.Cells.LoadFormat.Ods : Aspose.Cells.LoadFormat.Excel97To2003));
                    wb.Save(ra, Aspose.Cells.SaveFormat.Xlsx);
                    ra.Position = 0;
                    return File(ra, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", ten + ".xlsx");
                }
                return BadRequest("Loại tệp không cần / không chuyển được.");
            }
            catch (Exception ex)
            {
                // tệp hỏng / có mật khẩu: báo gọn cho người dùng
                var m = ex.GetType().Name.Contains("Password", StringComparison.OrdinalIgnoreCase) || ex.Message.Contains("password", StringComparison.OrdinalIgnoreCase)
                    ? "Tệp có mật khẩu — hãy mở khoá rồi lưu lại." : "Không đọc được tệp (có thể hỏng hoặc không đúng định dạng).";
                return StatusCode(422, m);
            }
        }
    }
}
