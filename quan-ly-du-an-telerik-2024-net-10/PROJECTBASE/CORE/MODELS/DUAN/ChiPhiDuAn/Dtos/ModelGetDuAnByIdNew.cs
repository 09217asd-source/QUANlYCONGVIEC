using System;
using System.Collections.Generic;

namespace MODELS.DUAN.ChiPhiDuAn.Dtos
{
    public class ModelGetDuAnByIdNew : ModelGetDuAnById
    {
        /// <summary>
        /// Chi phí kế hoạch lấy từ DUAN_KEHOACH_CHIPHI (TongChiPhiKeHoach)
        /// </summary>
        public double ChiPhiKeHoach { get; set; }

        public Guid? KeHoachId { get; set; }

        public int? TrangThaiKeHoach { get; set; }

        public string? TrangThaiKeHoachText { get; set; }

        /// <summary>
        /// Chi phí thực tế lấy từ DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI (Tổng ThanhTienThucTe)
        /// </summary>
        public double ChiPhiThucTe { get; set; }

        /// <summary>
        /// Khoản chờ duyệt (TrangThaiId = 0)
        /// </summary>
        public double ChiPhiChoDuyet { get; set; }

        /// <summary>
        /// Khối lượng kế hoạch từ các chi tiết có cách tính khối lượng (CachTinhId = 2) trong DUAN_KEHOACH_CHIPHI_CHITIET
        /// </summary>
        public double KhoiLuongKeHoach { get; set; }

        /// <summary>
        /// Khối lượng hoàn thành thực tế từ DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI (KhoiLuongDat)
        /// </summary>
        public double KhoiLuongHoanThanh { get; set; }

        public double TyLeKhoiLuong { get; set; }

        /// <summary>
        /// Chi phí phát sinh đã chi lấy từ DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI với NguonId = 2
        /// </summary>
        public double ChiPhiPhatSinh { get; set; }

        public double TyLePhatSinh { get; set; }

        /// <summary>
        /// Tỷ lệ sử dụng chi phí = ChiPhiThucTe / ChiPhiKeHoach * 100
        /// </summary>
        public double TyLeSuDungChiPhi { get; set; }

        /// <summary>
        /// Còn khả dụng = ChiPhiKeHoach - ChiPhiThucTe
        /// </summary>
        public double ConKhaDung { get; set; }

        /// <summary>
        /// Phân rã theo từng nhóm việc
        /// </summary>
        public List<ModelChiTietNhomViecDuAn> NhomViecs { get; set; } = new List<ModelChiTietNhomViecDuAn>();

        /// <summary>
        /// Danh sách các khoản chi phát sinh (NguonId = 2)
        /// </summary>
        public List<ModelKhoanChiPhatSinhDuAn> KhoanChiPhatSinhs { get; set; } = new List<ModelKhoanChiPhatSinhDuAn>();
    }

    public class ModelKhoanChiPhatSinhDuAn
    {
        public Guid Id { get; set; }
        public DateTime? NgayChi { get; set; }
        public string? NoiDungChi { get; set; }
        public double SoTien { get; set; }
        public string? GhiChu { get; set; }
    }

    public class ModelChiTietNhomViecDuAn
    {
        public Guid NhomViecId { get; set; }

        public string TenNhomViec { get; set; } = string.Empty;

        public double ChiPhiKeHoach { get; set; }

        public double ChiPhiThucTe { get; set; }

        public double ConLai { get; set; }

        public double? KhoiLuongKeHoach { get; set; }

        public double? KhoiLuongHoanThanh { get; set; }

        public double TyLeTienDo { get; set; }

        /// <summary>
        /// Tỷ lệ sử dụng chi phí = ChiPhiThucTe / ChiPhiKeHoach * 100
        /// </summary>
        public double TyLeSuDungChiPhi { get; set; }

        public bool IsDangThucHien { get; set; }

        public string TrangThai { get; set; } = "Chưa bắt đầu";
    }
}
