using System;
using System.Collections.Generic;

namespace MODELS.DUAN.ChiPhiDuAn.Dtos
{
    public class ModelChiPhiDuAnExport
    {
        // I. Thông tin chung
        public string? TenDuAn { get; set; }
        public string? MaDuAn { get; set; }
        public string? NgayDuyet { get; set; }
        public string? ChuDauTu { get; set; }
        public string? DiaBanTrienKhai { get; set; }
        public string? GiamDocDuAn { get; set; }
        public string? ThoiGianBaoCao { get; set; }
        public string? NguoiLap { get; set; }

        // II. Các trường MergeField Bảng 1: Tổng hợp toàn dự án
        // 1. Chi phí dự án
        public string? TongChiPhiKeHoach { get; set; }
        public string? TongChiPhiThucTe { get; set; }
        public string? NganSachConLai { get; set; }
        public string? TyLeSuDungChiPhi { get; set; }
        public string? DanhGiaChiPhi { get; set; }

        // 2. Chi phí phát sinh
        public string? ChiPhiPhatSinh { get; set; }
        public string? ConLaiPhatSinh { get; set; }
        public string? TyLePhatSinh { get; set; }
        public string? DanhGiaPhatSinh { get; set; }

        // 3. Khối lượng sản lượng
        public string? TongKhoiLuongKeHoach { get; set; }
        public string? TongKhoiLuongHoanThanh { get; set; }
        public string? KhoiLuongConLai { get; set; }
        public string? TyLeKhoiLuong { get; set; }
        public string? DanhGiaKhoiLuong { get; set; }

        // III. JSON strings từ Stored Procedure
        public string? JsonBangChiTiet { get; set; }
        public string? JsonKhoanChiPhatSinh { get; set; }

        // IV. Danh sách lặp động cho Bảng 2 & Bảng 3
        public List<ModelChiPhiDuAnExportBangChiTiet>? BangChiTiet { get; set; }
        public List<ModelChiPhiDuAnExportKhoanPhatSinh>? KhoanPhatSinhs { get; set; }
    }

    public class ModelChiPhiDuAnExportBangChiTiet
    {
        public int? STT { get; set; }
        public string? TenNhomViec { get; set; }
        public string? ChiPhiKeHoach { get; set; }
        public string? ChiPhiThucTe { get; set; }
        public string? ChenhLech { get; set; }
        public string? KhoiLuongKeHoach { get; set; }
        public string? KhoiLuongHoanThanh { get; set; }
        public string? TyLeSuDung { get; set; }
        public string? TrangThai { get; set; }
    }

    public class ModelChiPhiDuAnExportKhoanPhatSinh
    {
        public int? STT { get; set; }
        public string? NgayChi { get; set; }
        public string? NoiDungChi { get; set; }
        public string? SoTien { get; set; }
        public string? GhiChu { get; set; }
    }
}
