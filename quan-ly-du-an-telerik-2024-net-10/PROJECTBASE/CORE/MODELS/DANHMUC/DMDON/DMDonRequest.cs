using System.Collections.Generic;

namespace MODELS.DANHMUC.DMDON
{
    // 07/12/2026 — danh mục đơn của nhân sự (Dân tộc / Tôn giáo / Quốc tịch / Mối quan hệ / Nơi làm việc chỉnh lý): một mẫu yêu cầu dùng chung cho màn sửa tại chỗ.
    public class DMDonRequest
    {
        public string? Id { get; set; }              // rỗng = thêm mới (Quốc tịch: số)
        public string? TenGoi { get; set; }          // Quốc tịch: tên quốc tịch (vd «Vietnamese»)
        public string? TenTiengViet { get; set; }    // Quốc tịch: tên nước tiếng Việt (hiện ở ô chọn)
        public string? TenTiengAnh { get; set; }     // Quốc tịch: tên nước tiếng Anh
        public string? KhuVuc { get; set; }
        public string? Ma { get; set; }              // Nơi làm việc chỉnh lý: mã
        public string? DiaChi { get; set; }          // Nơi làm việc chỉnh lý: địa chỉ
        public string? MoTa { get; set; }
        public string? GhiChu { get; set; }
        public int? ThuTu { get; set; }
        public bool? DangDung { get; set; }          // Quốc tịch: IsActived
        public bool? MacDinh { get; set; }           // Quốc tịch: IsDefault
        public bool DaXoa { get; set; }              // danh sách: xem mục đã xoá (để phục hồi)
        public List<string>? Ids { get; set; }       // xoá / phục hồi nhiều mục
    }
}
