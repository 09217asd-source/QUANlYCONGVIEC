using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.ResponseCompression;
using Microsoft.Extensions.Options;

namespace FE.Helpers
{
    /// <summary>
    /// 12/12/2026 — NÉN HTML (trang + popup). Trước đây Program.cs cố ý không nén trang HTML; nhưng trang / popup rất nặng
    /// (Quản lý việc ~385 KB, Hồ sơ nhân sự ~426 KB, popup Cập nhật công việc ~300 KB, tải lại mỗi lần mở) → nén br/gzip còn ~20–25%.
    /// Bước 1 chỉ popup (đường dẫn chứa «popup»), bước 2 thêm Hồ sơ nhân sự + Phân công, bước 3 (chủ dự án «Nén mọi màn») mọi trang text/html.
    /// An toàn: mã chống giả mạo (AntiForgeryToken) của ASP.NET Core mã hoá lại ngẫu nhiên mỗi lần sinh nên không đoán được qua kích thước
    /// bản nén. Dữ liệu JSON vẫn không nén như cũ (chỉ thêm text/html). Phản hồi một đoạn (Content-Range) không nén.
    /// </summary>
    public class NenPopupProvider : ResponseCompressionProvider
    {
        public NenPopupProvider(IServiceProvider services, IOptions<ResponseCompressionOptions> options) : base(services, options) { }

        public override bool ShouldCompressResponse(HttpContext context)
        {
            if (base.ShouldCompressResponse(context)) return true;
            try
            {
                var kieu = context.Response.ContentType;
                if (string.IsNullOrEmpty(kieu) || !kieu.StartsWith("text/html", StringComparison.OrdinalIgnoreCase)) return false;
                if (context.Response.Headers.ContainsKey("Content-Range")) return false;
                return true;
            }
            catch { return false; }
        }
    }
}
