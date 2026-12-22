namespace MODELS.HETHONG.TAIKHOAN.Requests
{
    // 11/12/2026 — người dùng gửi giao diện đang dùng (chỉ của chính mình; tên lấy từ token ở BE).
    public class TaiKhoanGiaoDienRequest
    {
        public string Theme { get; set; }
        public string PhongChu { get; set; }
        public string CoChu { get; set; }
        public string Nen { get; set; }
        public string MatDo { get; set; }
    }
}
