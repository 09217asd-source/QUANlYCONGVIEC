using System;

namespace MODELS.DUAN.ChiPhiDuAn.Dtos
{
    public class ModelTuChiGetList
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public DateTime NgayChi { get; set; }

        public Guid NguoiChiId { get; set; }

        public string? TenNguoiChi { get; set; }

        public string? PhongBan { get; set; }

        public double SoTien { get; set; }

        public string NoiDungChi { get; set; } = null!;

        public int? HinhThucThanhToan { get; set; }

        public string? HinhThucThanhToanText { get; set; }

        public string? GhiChu { get; set; }

        public DateTime NgayTao { get; set; }
    }
}
