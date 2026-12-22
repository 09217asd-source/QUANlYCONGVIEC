using MODELS.BASE;
using System;

namespace MODELS.DANHMUC.CHUCDANH.Dtos
{
    public class MODELChucDanh : MODELBase
    {
        public Guid Id { get; set; }
        public string? Ma { get; set; }
        public string TenGoi { get; set; } = string.Empty;
        public Guid? NhomChucDanhId { get; set; }
        public string? NhomChucDanh { get; set; }
        public double? HeSo { get; set; }
        public bool IsThoiVu { get; set; }
        public string? GhiChu { get; set; }
    }
}
