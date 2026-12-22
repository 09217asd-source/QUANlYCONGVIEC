using System;

namespace MODELS.DANHMUC.DANHMUCNHANH
{
    /* Danh mục gọn (30/11/2026): Ca làm việc + Chủng loại tài sản — trước chỉ có API combobox, màn Index chưa có. */
    public class DMCaLamViecRow
    {
        public Guid Id { get; set; }
        public string TenCa { get; set; } = "";
        public string? KyHieu { get; set; }
        public string? ThoiGianBatDau { get; set; }   // "HH:mm"
        public string? ThoiGianKetThuc { get; set; }  // "HH:mm"
        public string? GhiChu { get; set; }
        public bool IsNoiBo { get; set; }
        public bool IsActived { get; set; }
    }

    public class DMChungLoaiTaiSanRow
    {
        public Guid Id { get; set; }
        public string Ma { get; set; } = "";
        public string TenGoi { get; set; } = "";
        public string? MoTa { get; set; }
        public bool IsActived { get; set; }
        public int SoLoai { get; set; }
    }
}
