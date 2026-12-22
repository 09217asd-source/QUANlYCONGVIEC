using MODELS.BASE;
using System;

namespace MODELS.DANHMUC.HINHTHUCKHENTHUONG.Dtos
{
    public class MODELHinhThucKhenThuong : MODELBase
    {
        public Guid Id { get; set; }
        public string? Ma { get; set; }
        public string TenGoi { get; set; } = string.Empty;
        public string? MoTa { get; set; }
    }
}
