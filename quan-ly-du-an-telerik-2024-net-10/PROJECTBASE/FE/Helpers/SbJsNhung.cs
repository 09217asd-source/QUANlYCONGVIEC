namespace FE.Helpers
{
    // 08/12/2026 — Serialize JSON để NHÚNG an toàn vào bên trong <script> của trang.
    // Lý do: Newtonsoft KHÔNG escape "</script>", '<', '>' và ký tự U+2028/U+2029. Một giá trị bất kỳ
    // (tên tệp đính kèm, ghi chú, bình luận, tên công việc, tên việc con… dán từ Word/web) chứa chuỗi
    // "</script>" sẽ ĐÓNG SỚM thẻ <script> khi trình duyệt phân tích HTML → phần còn lại tràn ra ngoài,
    // jQuery .html() lỗi "appendChild Invalid token" → HUỶ toàn bộ script của popup (mọi hàm "is not
    // defined", loader kẹt, lộ mã JS). Dùng hàm này thay cho JsonConvert.SerializeObject(...) ở MỌI chỗ
    // được nhúng thẳng vào <script> hoặc <script type="application/json">.
    // Escape ra dạng \uXXXX vẫn là JSON hợp lệ và JS hợp lệ — JSON.parse/khối application/json đọc lại
    // nguyên giá trị gốc, nên không làm sai dữ liệu.
    public static class SbJsNhung
    {
        public static string Js(object value)
        {
            return (Newtonsoft.Json.JsonConvert.SerializeObject(value) ?? "null")
                .Replace("<", "\\u003c")
                .Replace(">", "\\u003e")
                .Replace("\u2028", "\\u2028")
                .Replace("\u2029", "\\u2029");
        }
    }
}
