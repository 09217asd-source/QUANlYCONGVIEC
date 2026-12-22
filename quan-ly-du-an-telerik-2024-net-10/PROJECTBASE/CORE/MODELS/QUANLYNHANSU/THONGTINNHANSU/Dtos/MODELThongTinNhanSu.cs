namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Dtos
{
    public class MODELThongTinNhanSu : MODELBase
    {
        public Guid Id { get; set; }

        public string? MaNhanSu { get; set; }

        public string? PhuCap { get; set; }

        public string? HoTen { get; set; }

        public DateTime? NgaySinh { get; set; }

        public int? GioiTinhId { get; set; }

        public string? GioiTinh { get; set; }

        public Guid? DonViId { get; set; }

        public Guid? PhongBanId { get; set; }

        public Guid? ChucVuId { get; set; }
        public Guid? PhuCapId { get; set; }
        public string? CCCD { get; set; }
        public string? VTVL { get; set; }

        public DateTime? NgayCap { get; set; }

        public string? NoiCap { get; set; }

        public string? TenLoaiNhanVien { get; set; }
        public string? TenTrangThaiLamViec { get; set; }


        public int? QuocTichId { get; set; }

        public Guid? DanTocId { get; set; }

        public Guid? TonGiaoId { get; set; }

        public string? MaSoThueCaNhan { get; set; }

        public string? ThuongTru { get; set; }

        public string? NoiOHienTai { get; set; }

        public string? SoDienThoai { get; set; }

        public string? Email { get; set; }

        /// <summary>
        /// 1: Đại học 2: Cao đẳng 3: Trung cấp
        /// </summary>
        public int? TrinhDoHocVanId { get; set; }

        // Trình độ chuyên môn (để thống kê): Id và tên hiển thị.
        // sp_THONGTINNHANSU_GetListPaging cần SELECT thêm 2 cột này (join SYS_NHANSU_TRINHDOCHUYENMON) thì production mới có dữ liệu.
        public int? TrinhDoChuyenMonId { get; set; }
        public string? TrinhDoChuyenMon { get; set; }

        public DateTime? NgayVaoCty { get; set; }

        public DateTime? NgayKyHopDong { get; set; }

        public double? MucLuong { get; set; }

        public double? BacLuong { get; set; }
        public int? ThuTu { get; set; } = 9999;

        /// <summary>
        /// 1: Thử việc 2: Xác định thời hạn 3: Không xác định thời hạn
        /// </summary>
        public int? LoaiHopDongId { get; set; }
        public int? LoaiNhanVienId { get; set; }
        public string? LoaiHopDong { get; set; }
        public DateTime? NgayKetThucHopDong { get; set; }

        /// <summary>
        /// 1: Chuyển khoản 2: Tiền mặt
        /// </summary>
        public int? HinhThucTraLuong { get; set; }

        public string? SoTaiKhoan { get; set; }

        public string? NganHang { get; set; }

        public string? ChiNhanh { get; set; }
        public string? HinhAnh { get; set; }
        public bool IsView { get; set; } = false;

        //Dùng cho màn hình nhân sự chỉnh lý
        public string? CongViecDuocPhan { get; set; }
    }
}
