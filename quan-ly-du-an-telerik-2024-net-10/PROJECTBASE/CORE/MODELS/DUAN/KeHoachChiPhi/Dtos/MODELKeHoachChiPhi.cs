using System;
using System.Collections.Generic;

namespace MODELS.DUAN.KeHoachChiPhi.Dtos
{
    public class MODELKeHoachChiPhi
    {
        public Guid Id { get; set; }
        public Guid DuAnId { get; set; }
        public string? TenDuAn { get; set; }
        public string? MaDuAn { get; set; }
        public DateTime NgayKeHoach { get; set; }
        public double? ChiPhiTrienKhai { get; set; }
        public double? PhanTramThuong { get; set; }
        public double? ChiPhiThuong { get; set; }
        public double TongChiPhiKeHoach { get; set; }
        public int SoNhomViec { get; set; }
        /// <summary>
        /// 0: Chưa gửi, 1: Chờ duyệt, 2: Đã duyệt, 3: Từ chối
        /// </summary>
        public int TrangThai { get; set; }
        public string? TrangThaiText { get; set; }
        public string? NguoiDuyet { get; set; }
        public string? HoTenNguoiDuyet { get; set; }
        public DateTime? NgayDuyet { get; set; }
        public string? LyDoKhongDuyet { get; set; }
        public string? LyDoDieuChinh { get; set; }
        public int PhienBan { get; set; }
        public double? TongTrangQuyDoi { get; set; }
        public double? TyLeA4 { get; set; }
        public double? SoTrangA4 { get; set; }
        public double? TyLeA3 { get; set; }
        public double? SoTrangA3 { get; set; }
        public double? TyLeA2_A0 { get; set; }
        public double? SoTrangA2_A0 { get; set; }
        public double? SoTrangTrenFile { get; set; }
        public double? TongSoFile { get; set; }
        public int? SoTruongTrenFile { get; set; }
        public int? TongSoTruong { get; set; }
        public string? GhiChuA4 { get; set; }
        public string? GhiChuA3 { get; set; }
        public string? GhiChuA2_A0 { get; set; }
        public List<MODELKeHoachChiPhi_ChiTiet> ChiTiet { get; set; } = new();
        public List<MODELKeHoachChiPhi_TienDo> TienDo { get; set; } = new();
    }
}
