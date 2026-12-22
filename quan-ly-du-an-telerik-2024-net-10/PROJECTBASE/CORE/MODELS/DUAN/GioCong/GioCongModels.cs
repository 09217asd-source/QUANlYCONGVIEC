using System;

namespace MODELS.DUAN.GIOCONG
{
    /* Phase 9 (30/11/2026): Duyệt giờ công theo tuần + lập đợt T&M. SP: sp_DUAN_GIOCONG_GetList / _Duyet, sp_DUAN_HOPDONG_LapDotTM. */
    public class GioCongGetListRequest
    {
        public DateTime TuNgay { get; set; }
        public DateTime DenNgay { get; set; }
        public Guid? DuAnId { get; set; }
        public int? TrangThai { get; set; }   // null tất cả · 0 chờ · 1 duyệt · 2 trả lại
        public bool CuaToi { get; set; }
    }

    public class GioCongDuyetRequest
    {
        public string Ids { get; set; } = "";   // Id cách nhau dấu phẩy
        public byte Duyet { get; set; }         // 1 duyệt · 2 trả lại · 0 bỏ duyệt
        public string? LyDo { get; set; }
    }

    public class LapDotTMRequest
    {
        public Guid HopDongId { get; set; }
        public DateTime TuNgay { get; set; }
        public DateTime DenNgay { get; set; }
        public bool XemTruoc { get; set; }
    }

    public class MODELGioCongDong
    {
        public Guid Id { get; set; }
        public DateTime? Ngay { get; set; }
        public string? UserName { get; set; }
        public string? HoTen { get; set; }
        public Guid? DuAnId { get; set; }
        public string? MaDuAn { get; set; }
        public string? TenDuAn { get; set; }
        public Guid CongViecId { get; set; }
        public string? TenCongViec { get; set; }
        public string? TenCongViecCon { get; set; }
        public double SoGioCong { get; set; }
        public bool IsOT { get; set; }
        public int DuyetGio { get; set; }
        public string? NguoiDuyetGio { get; set; }
        public DateTime? NgayDuyetGio { get; set; }
        public string? LyDoTraGio { get; set; }
        public Guid? DotThanhToanId { get; set; }
        public string? TenDot { get; set; }
        public bool DuocDuyet { get; set; }
    }

    public class MODELGioCongDuyetKetQua
    {
        public int SoDong { get; set; }
        public string? ThongBao { get; set; }
    }

    public class MODELLapDotTMKetQua
    {
        public bool Ok { get; set; }
        public string? ThongBao { get; set; }
        public Guid? DotThanhToanId { get; set; }
        public double SoGio { get; set; }
        public double DonGiaGio { get; set; }
        public double SoTien { get; set; }
        public int SoDong { get; set; }
    }
}
