using System;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.KeHoachChiPhi.Requests
{
    public class PostKeHoachChiPhi_TienDoRequest
    {
        public Guid? Id { get; set; }
        public int STT { get; set; }
        public string? NoiDungCongViec { get; set; }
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