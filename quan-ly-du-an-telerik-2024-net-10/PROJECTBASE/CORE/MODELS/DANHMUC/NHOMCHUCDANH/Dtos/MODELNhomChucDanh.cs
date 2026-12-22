using MODELS.BASE;
using System;

namespace MODELS.DANHMUC.NHOMCHUCDANH.Dtos
{
    public class MODELNhomChucDanh : MODELBase
    {
        public Guid Id { get; set; }
        public string? Ma { get; set; }
        public string TenGoi { get; set; } = string.Empty;
        public string? GhiChu { get; set; }
        public bool IsQuanLy { get; set; }
    }
}
