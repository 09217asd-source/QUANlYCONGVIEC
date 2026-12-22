using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYTAISAN.THONGTINTAISAN.Dtos
{
    public class MODELGetListThongTinTaiSan
    {
        public Guid Id { get; set; }

        public Guid? DuAnId { get; set; }

        public string DuAn { get; set; } = string.Empty;

        public Guid? NguoiQuanLyId { get; set; }

        public string NguoiQuanLy { get; set; } = string.Empty;

        /// <summary>
        /// Đơn vị quản lý; trống thì lấy theo đơn vị của người quản lý
        /// </summary>
        public Guid? DonViQuanLyId { get; set; }

        /// <summary>
        /// Phòng ban quản lý; trống thì lấy theo phòng ban của người quản lý
        /// </summary>
        public Guid? PhongBanQuanLyId { get; set; }

        public string TenPhongBanQuanLy { get; set; } = string.Empty;

        public string ChungLoaiTaiSan { get; set; } = string.Empty;

        public string LoaiThietBi { get; set; } = string.Empty;

        public string Hang_CauHinh { get; set; } = string.Empty;

        public string SoSerial { get; set; } = string.Empty;

        /// <summary>
        /// Id theo bảng SYS_TRANGTHAITAISAN
        /// </summary>
        public int TrangThaiId { get; set; }

        public string TinhTrangThietBi { get; set; } = string.Empty;

        /// <summary>
        /// Người nhận đã xác nhận bàn giao
        /// </summary>
        public bool? IsXacNhan { get; set; }

        public DateTime? NgayGiao { get; set; }

        /// <summary>
        /// Máy Cty / Thuê
        /// </summary>
        public string CTY_Thue { get; set; } = string.Empty;

        public DateTime? NgayMuaMoi { get; set; }

        public string ThoiHan { get; set; } = string.Empty;

        public string GhiChu { get; set; } = string.Empty;
    }

    /// <summary>Giá trị, khấu hao đường thẳng và điểm cần chú ý của một tài sản</summary>
    public class MODELGiaTriTaiSan
    {
        public Guid Id { get; set; }
        public string? MaTaiSan { get; set; }
        public string? TenTaiSan { get; set; }
        public string? LoaiTaiSan { get; set; }
        public string? NguoiQuanLy { get; set; }
        public string? TrangThai { get; set; }
        public bool NgungDung { get; set; }
        public DateTime? NgayTinh { get; set; }
        public decimal NguyenGia { get; set; }
        /// <summary>% mỗi năm</summary>
        public double TyLe { get; set; }
        public int SoThang { get; set; }
        public int TongThang => TyLe > 0 ? (int)Math.Ceiling(1200 / TyLe) : 0;
        public DateTime? NgayHet => NgayTinh.HasValue && TongThang > 0 ? NgayTinh.Value.AddMonths(TongThang) : null;
        public decimal KhauHaoThang => TyLe > 0 ? Math.Round(NguyenGia * (decimal)TyLe / 1200) : 0;
        public decimal DaKhauHao => TongThang > 0 && SoThang >= TongThang ? NguyenGia : Math.Min(NguyenGia, KhauHaoThang * SoThang);
        public decimal ConLai => NguyenGia - DaKhauHao;
        public bool HetKhauHao => NguyenGia > 0 && TongThang > 0 && SoThang >= TongThang;
        public int SoLanXuLy { get; set; }
        /// <summary>NGUOINGHI, CHUAGIAO, CHUAXACNHAN, CHOXULY, HETKHAUHAO, THIEUGIATRI, CHUAVITRI</summary>
        public List<string> ChuY { get; set; } = new();
        public int SoNgayCho { get; set; }
    }

    public class MODELVongDoiTaiSan
    {
        public DateTime Ngay { get; set; }
        public string Loai { get; set; } = string.Empty;
        public string TieuDe { get; set; } = string.Empty;
        public string? MoTa { get; set; }
    }

    public class MODELHoSoVongDoi
    {
        public MODELGiaTriTaiSan? GiaTri { get; set; }
        public List<MODELVongDoiTaiSan> DongThoiGian { get; set; } = new();
    }

    /// <summary>Tài sản kèm vị trí đang để ở đâu (vị trí lưu ở sổ toạ độ chung HT_VITRI_MACDINH Loai TAISAN từ 17/12, lịch sử ở HT_VITRI_MACDINH_LS)</summary>
    public class MODELViTriTaiSan
    {
        public Guid Id { get; set; }
        public string? MaTaiSan { get; set; }
        public string? TenTaiSan { get; set; }
        public string? LoaiTaiSan { get; set; }
        public string? ChungLoai { get; set; }
        public string? PhongBan { get; set; }
        public Guid? NguoiQuanLyId { get; set; }
        public string? NguoiQuanLy { get; set; }
        public bool NguoiNghi { get; set; }
        public string? TrangThai { get; set; }
        public bool NgungDung { get; set; }
        public decimal NguyenGia { get; set; }
        public int SoLuong { get; set; }
        public decimal? Lat { get; set; }
        public decimal? Lon { get; set; }
        public string? DiaChi { get; set; }
        public string? GhiChuViTri { get; set; }
        public string? NguoiCapNhat { get; set; }
        public DateTime? NgayCapNhat { get; set; }
        /// <summary>Số ngày từ lần cập nhật vị trí gần nhất</summary>
        public int? SoNgayCapNhat { get; set; }
        /// <summary>Đang có lời nhắc cập nhật vị trí chưa xử lý</summary>
        public bool DangNhac { get; set; }
        public DateTime? NgayNhac { get; set; }
        /// <summary>Người đăng nhập đang giữ tài sản này</summary>
        public bool CuaToi { get; set; }
        public bool CoViTri => Lat.HasValue && Lon.HasValue || !string.IsNullOrWhiteSpace(DiaChi);
    }

    public class MODELLichSuViTriTaiSan
    {
        public DateTime Ngay { get; set; }
        public decimal? Lat { get; set; }
        public decimal? Lon { get; set; }
        public string? DiaChi { get; set; }
        public string? GhiChu { get; set; }
        public string? NguoiCapNhat { get; set; }
    }

    public class LuuViTriTaiSanRequest
    {
        public Guid Id { get; set; }
        public decimal? Lat { get; set; }
        public decimal? Lon { get; set; }
        public string? DiaChi { get; set; }
        public string? GhiChu { get; set; }
    }

    public class NhacViTriTaiSanRequest
    {
        /// <summary>Rỗng: nhắc mọi tài sản đang dùng mà chưa có vị trí</summary>
        public List<Guid>? Ids { get; set; }
        public string? LoiNhan { get; set; }
    }
}
