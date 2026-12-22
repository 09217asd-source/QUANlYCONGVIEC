using System;

namespace MODELS.DUAN.QUANLYVANBAN.Requests
{
    /// <summary>Chuyển một văn bản đến người nhận để xử lý.</summary>
    public class PostVanBanChuyenRequest
    {
        public Guid VanBanId { get; set; }
        public Guid? NguoiNhanId { get; set; }
        public string? NoiDungChuyen { get; set; }
    }

    /// <summary>Cập nhật trạng thái một bước luân chuyển (đã nhận / đã xử lý + ý kiến).</summary>
    public class PostVanBanCapNhatLuanChuyenRequest
    {
        public Guid Id { get; set; }
        public int TrangThai { get; set; }
        public string? YKienXuLy { get; set; }
    }
}
