namespace MODELS.HETHONG.TAIKHOAN.Requests
{
    public class GetListNhatKyRequest : GetListPagingRequest
    {
        public string Level { get; set; }
        public string? DonViId { get; set; }
        public int LoaiId { get; set; }
        public string LoaiHoatDong { get; set; }
        public string? UserName { get; set; }

        // Lọc theo cây đơn vị › phòng ban › người dùng (UserName ở trên so khớp chính xác)
        public string? KhoaDonVi { get; set; }
        public string? KhoaPhongBan { get; set; }
        /// <summary>true: bảng nhật ký đăng nhập; false: bảng nhật ký thao tác</summary>
        public bool IsTruyCap { get; set; }
        /// <summary>Bỏ dữ liệu thống kê đang nhớ tạm</summary>
        public bool LamMoi { get; set; }
    }
}
