using MODELS.BASE;
using System;
using System.Collections.Generic;

namespace MODELS.DUAN.KeHoachChiPhi.Requests
{
    public class PostKeHoachChiPhiRequest : BaseRequest
    {
        public Guid? Id { get; set; }
        public Guid DuAnId { get; set; }
        public string? TenDuAn { get; set; }
        public string? MaDuAn { get; set; }
        public DateTime NgayKeHoach { get; set; }
        /// <summary>
        /// 0: Lưu nháp / Chưa gửi, 1: Gửi duyệt
        /// </summary>
        public int TrangThai { get; set; }
        public string? TrangThaiText { get; set; }
        public int PhienBan { get; set; }
        public double? ChiPhiTrienKhai { get; set; }
        public double? PhanTramThuong { get; set; } = 5;
        public double? ChiPhiThuong { get; set; }
        public double TongChiPhiKeHoach { get; set; }
        public int SoNhomViec { get; set; }
        public string? NguoiDuyet { get; set; }
        public string? HoTenNguoiDuyet { get; set; }
        public DateTime? NgayDuyet { get; set; }
        public string? LyDoKhongDuyet { get; set; }
        /// <summary>16/12/2026: lý do điều chỉnh — bắt buộc khi sửa kế hoạch ĐÃ DUYỆT (bản cũ vào lịch sử kèm lý do này).</summary>
        public string? LyDoDieuChinh { get; set; }
        /// <summary>16/12/2026 (máy chủ trả về): kế hoạch đã duyệt bị khoá ở màn Chi phí dự án, chỉ sửa qua «Điều chỉnh kế hoạch» ở tab «Kế hoạch thực hiện».</summary>
        public string? LyDoKhoa { get; set; }
        /// <summary>16/12/2026 (máy chủ trả về): số dòng thuộc tab «Kế hoạch thực hiện» — lưu ở màn Chi phí dự án không đổi các dòng này.</summary>
        public int SoDongKeHoachThucHien { get; set; }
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
        public List<PostKeHoachChiPhi_ChiTietRequest> ChiTiet { get; set; } = new();
        public List<PostKeHoachChiPhi_TienDoRequest> TienDo { get; set; } = new();
    }
}
