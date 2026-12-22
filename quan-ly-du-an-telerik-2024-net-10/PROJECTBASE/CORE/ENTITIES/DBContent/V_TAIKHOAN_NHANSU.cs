using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class V_TAIKHOAN_NHANSU
{
    public Guid NhanSuId { get; set; }

    public Guid TaiKhoanId { get; set; }

    public string? MaNhanSu { get; set; }

    public string UserName { get; set; } = null!;

    public string? HoTen { get; set; }

    public string? HoLot { get; set; }

    public string Ten { get; set; } = null!;

    public DateTime? NgaySinh { get; set; }

    public int? GioiTinhId { get; set; }

    public Guid? DonViId { get; set; }

    public Guid? PhongBanId { get; set; }

    public Guid? ChucVuId { get; set; }

    public Guid VaiTroId { get; set; }

    public Guid? NguoiQuanLyId { get; set; }

    public Guid? LoaiTaiKhoanId { get; set; }

    public Guid? DuAnId { get; set; }

    public string? SoDienThoai { get; set; }

    public string? Email { get; set; }

    public string? AnhDaiDien { get; set; }

    public string? AnhChuKy { get; set; }

    public Guid? TinhId { get; set; }

    public Guid? HuyenId { get; set; }

    public Guid? XaId { get; set; }

    public string MatKhauSalt { get; set; } = null!;

    public int CountLoginFail { get; set; }

    public DateTime? TimeLoginFail { get; set; }

    public DateTime? TimeChangePassword { get; set; }

    public bool? IsFirstLogin { get; set; }

    public int Level { get; set; }

    public bool IsTaiKhoanKeToan { get; set; }

    public string? CCCD { get; set; }

    public DateTime? NgayCap { get; set; }

    public string? NoiCap { get; set; }

    public int? QuocTichId { get; set; }

    public Guid? DanTocId { get; set; }

    public Guid? TonGiaoId { get; set; }

    public string? MaSoThueCaNhan { get; set; }

    public string? ThuongTru { get; set; }

    public int? TrinhDoHocVanId { get; set; }

    public DateTime? NgayVaoCty { get; set; }

    public DateTime? NgayKyHopDong { get; set; }

    public double? MucLuong { get; set; }

    public double? BacLuong { get; set; }

    public int? LoaiHopDongId { get; set; }

    public DateTime? NgayKetThucHopDong { get; set; }

    public int? HinhThucTraLuong { get; set; }

    public string? SoTaiKhoan { get; set; }

    public string? NganHang { get; set; }

    public string? ChiNhanh { get; set; }

    public decimal? HeSoLuong { get; set; }

    public int? LoaiNhanVienId { get; set; }

    public Guid? NgachLuongId { get; set; }

    public Guid? BacLuongId { get; set; }

    public int? ThuTu { get; set; }

    public Guid? PhuCapId { get; set; }

    public bool? IsChamCong { get; set; }

    public string? TenGoiKhac { get; set; }

    public string? NoiSinh { get; set; }

    public string? NoiDangKyKhaiSinh { get; set; }

    public string? QueQuan { get; set; }

    public string? NguyenQuan { get; set; }

    public string? NoiTamTru { get; set; }

    public string? NoiOHienTai { get; set; }

    public int? TinhTrangHonNhan { get; set; }

    public string? ChuTaiKhoan { get; set; }

    public bool? IsDangVien { get; set; }

    public string? MaSoBHXH { get; set; }

    public DateTime? NgayCapSoBHXH { get; set; }

    public Guid? ChucDanhId { get; set; }

    public string? CongViecChinhDuocGiao { get; set; }

    public string? SoTruongCongTac { get; set; }

    public string? BacTho { get; set; }

    public int? TrinhDoChuyenMonId { get; set; }

    public string? TrinhDoChuyenMonKhac { get; set; }

    public string? ChuyenMonNghiepVu { get; set; }

    public string? LyLuanChinhTri { get; set; }

    public string? NgoaiNgu { get; set; }

    public string? TinHoc { get; set; }

    public int? QuanLyNhaNuocId { get; set; }

    public string? NgayThamGiaTCCTXH { get; set; }

    public DateTime? NgayNhapNgu { get; set; }

    public DateTime? NgayXuatNgu { get; set; }

    public string? ToChucXaHoiKhac { get; set; }

    public string? ThuongBinhLoai { get; set; }

    public string? GiaDinhLietSi { get; set; }

    public string? GiaDinhCoCong { get; set; }

    public string? TinhTrangSucKhoe { get; set; }

    public string? ChieuCao { get; set; }

    public double? CanNang { get; set; }

    public string? NhomMau { get; set; }
}
