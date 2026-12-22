using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class THONGTINNHANSU
{
    public Guid Id { get; set; }

    public string? MaNhanSu { get; set; }

    public string? HoTen { get; set; }

    public DateTime? NgaySinh { get; set; }

    public int? GioiTinhId { get; set; }

    public Guid? DonViId { get; set; }

    public Guid? PhongBanId { get; set; }

    public string? CCCD { get; set; }

    public DateTime? NgayCap { get; set; }

    public string? NoiCap { get; set; }

    public int? QuocTichId { get; set; }

    public Guid? DanTocId { get; set; }

    public Guid? TonGiaoId { get; set; }

    public string? MaSoThueCaNhan { get; set; }

    public string? ThuongTru { get; set; }

    public string? SoDienThoai { get; set; }

    public string? Email { get; set; }

    /// <summary>
    /// 1: Tiến sĩ 2: Thạc sĩ 3: Đại học 4: Cao đẳng 5: Trung cấp
    /// </summary>
    public int? TrinhDoHocVanId { get; set; }

    public DateTime? NgayVaoCty { get; set; }

    public DateTime? NgayKyHopDong { get; set; }

    public double? MucLuong { get; set; }

    public double? BacLuong { get; set; }

    /// <summary>
    /// 1: Thử việc 2: Xác định thời hạn 3: Không xác định thời hạn
    /// </summary>
    public int? LoaiHopDongId { get; set; }

    public DateTime? NgayKetThucHopDong { get; set; }

    public Guid? ChucVuId { get; set; }

    /// <summary>
    /// 1: Chuyển khoản 2: Tiền mặt
    /// </summary>
    public int? HinhThucTraLuong { get; set; }

    public string? SoTaiKhoan { get; set; }

    public string? NganHang { get; set; }

    public string? ChiNhanh { get; set; }

    public string? HinhAnh { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public decimal? HeSoLuong { get; set; }

    /// <summary>
    /// 1: Nhân viên chính thức; 2: Nhân viên khoán
    /// </summary>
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

    public virtual DM_CHUCVU? ChucVu { get; set; }

    public virtual DM_DONVI? DonVi { get; set; }

    public virtual ICollection<HR_BANGCHAMCONG_THANG> HR_BANGCHAMCONG_THANGs { get; set; } = new List<HR_BANGCHAMCONG_THANG>();

    public virtual ICollection<HR_BANGLUONG_THANG> HR_BANGLUONG_THANGs { get; set; } = new List<HR_BANGLUONG_THANG>();

    public virtual ICollection<HR_CHITAMUNG_NHANSU> HR_CHITAMUNG_NHANSUs { get; set; } = new List<HR_CHITAMUNG_NHANSU>();

    public virtual ICollection<HR_DANHGIA_KETQUA> HR_DANHGIA_KETQUAs { get; set; } = new List<HR_DANHGIA_KETQUA>();

    public virtual ICollection<HR_KHAUTRU_GIACANH> HR_KHAUTRU_GIACANHs { get; set; } = new List<HR_KHAUTRU_GIACANH>();

    public virtual ICollection<HR_KHOAN_NGAYNGHI_TANGTHEM_THANG> HR_KHOAN_NGAYNGHI_TANGTHEM_THANGs { get; set; } = new List<HR_KHOAN_NGAYNGHI_TANGTHEM_THANG>();

    public virtual ICollection<HR_LUONGKHOAN_THANG> HR_LUONGKHOAN_THANGs { get; set; } = new List<HR_LUONGKHOAN_THANG>();

    public virtual ICollection<HR_LUONG_DIEUCHINH> HR_LUONG_DIEUCHINHs { get; set; } = new List<HR_LUONG_DIEUCHINH>();

    public virtual ICollection<HR_LUONG_NGUOIKY> HR_LUONG_NGUOIKies { get; set; } = new List<HR_LUONG_NGUOIKY>();

    public virtual ICollection<HR_NHANSU_NGAYLAMVIEC_THANG> HR_NHANSU_NGAYLAMVIEC_THANGs { get; set; } = new List<HR_NHANSU_NGAYLAMVIEC_THANG>();

    public virtual ICollection<HR_PHUCAP_KY> HR_PHUCAP_Kies { get; set; } = new List<HR_PHUCAP_KY>();

    public virtual ICollection<HR_QUATRINH_BACLUONG> HR_QUATRINH_BACLUONGs { get; set; } = new List<HR_QUATRINH_BACLUONG>();

    public virtual ICollection<HR_TANGCA_THANG> HR_TANGCA_THANGs { get; set; } = new List<HR_TANGCA_THANG>();

    public virtual ICollection<NHANSU_KYNANG> NHANSU_KYNANGs { get; set; } = new List<NHANSU_KYNANG>();

    public virtual DM_PHONGBAN? PhongBan { get; set; }

    public virtual TAIKHOAN? TAIKHOAN { get; set; }

    public virtual ICollection<THONGTINTAISAN_CHUYENGIAO> THONGTINTAISAN_CHUYENGIAOs { get; set; } = new List<THONGTINTAISAN_CHUYENGIAO>();

    public virtual ICollection<THONGTINTAISAN> THONGTINTAISANs { get; set; } = new List<THONGTINTAISAN>();
}
