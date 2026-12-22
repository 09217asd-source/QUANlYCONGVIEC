using MODELS.BASE;
using System;

namespace MODELS.DANHMUC.HESOLUONG.Dtos
{
    public class MODELHeSoLuong : MODELBase
    {
        public Guid Id { get; set; }
        public Guid ChucDanhId { get; set; }
        public string? ChucDanh { get; set; }
        public string MaNgach { get; set; } = string.Empty;
        public double BacLuong { get; set; }
        public double? HeSoLuong { get; set; }
        public bool BacCuoi { get; set; }
        public double? PhanTramThamNien_BatDau { get; set; }
        public double? PhanTramThamNien_Nam { get; set; }
        public string? GhiChu { get; set; }
    }
}
