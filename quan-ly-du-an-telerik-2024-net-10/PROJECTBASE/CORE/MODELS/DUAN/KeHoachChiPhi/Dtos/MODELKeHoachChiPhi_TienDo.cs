using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.KeHoachChiPhi.Dtos
{
    public class MODELKeHoachChiPhi_TienDo
    {
        public Guid Id { get; set; }
        public Guid KeHoachId { get; set; }
        public int STT { get; set; }
        public string NoiDungCongViec { get; set; } = null!;
        public string? DVT { get; set; }
        [UIHint("Number")]
        public double? SoLuong { get; set; }
        [UIHint("Number")]
        public double? TocDo { get; set; }
        [UIHint("Number")]
        public double? SoTram { get; set; }
        [UIHint("Number")]
        public double? SoNgay { get; set; }
        [UIHint("TextArea")]
        public string? GhiChu { get; set; }
    }
}
