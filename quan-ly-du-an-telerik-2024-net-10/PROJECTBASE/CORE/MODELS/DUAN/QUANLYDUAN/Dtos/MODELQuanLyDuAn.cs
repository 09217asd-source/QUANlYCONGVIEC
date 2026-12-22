using MODELS.BASE;
using MODELS.DANHMUC.GIAIDOANDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.DUAN.QUANLYDUAN_BAOCAOHOANTHANHHOPDONG.Dtos;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU.Dtos;
using MODELS.DUAN.QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD.Dtos;
using MODELS.DUAN.QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU.Dtos;
using MODELS.DUAN.QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM.Dtos;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM.Dtos;
using MODELS.DUAN.QUANLYDUAN_VATTUTHIETBIPHANMEM.Dtos;

namespace MODELS.DUAN.QUANLYDUAN.Dtos;

public class MODELQuanLyDuAn : MODELBase
{
    public Guid Id { get; set; }
    public int? TrangThaiDuAnId { get; set; }
    public Guid? KeHoachMauId { get; set; }
    public string? MaDuAn { get; set; }
    public string? TenDuAn { get; set; }
    public string? LoaiHD { get; set; }
    public string? Tinh { get; set; }
    public string? ChuDauTu { get; set; }
    public Guid GiaiDoanId { get; set; }
    public string? GiaiDoan { get; set; }
    public DateTime ThoiGianBatDau { get; set; }
    public DateTime ThoiGianKetThuc { get; set; }
    public double TienDo { get; set; }
    public string GhiChu { get; set; } = string.Empty;
    public int? LoaiDuAn { get; set; }
    public double? ChiPhiHoSo { get; set; }
    public double? TongCV { get; set; }
    public double? TongGioCongHoanThanh { get; set; }
    public double? TongGioCong { get; set; }
    public double? TyLeHoanThanh { get; set; }
    public double? ChiPhiTrienKhai { get; set; }
    public double? ChiPhiCode { get; set; }
    //them
    public string? QuyThoiGian { get; set; }
    public string? TinhThanh { get; set; }
    public bool IsCanhBaoHetHan { get; set; }
    public string? NguoiChuTri { get; set; }
    public Guid? NguoiChuTriId { get; set; }
    public string? CanCuPhapLy { get; set; }
    public string? SoHopDong { get; set; }
    public string? MucDichYeuCau { get; set; }
    public string? KienNghi { get; set; }
    public string? PhuLuc { get; set; }
    public string? TenPhanMem { get; set; }
    public string? PhienBan { get; set; }
    public List<MODELGiaiDoanDuAn> KeHoachXayDungView { get; set; } = new List<MODELGiaiDoanDuAn>();
    public List<Guid>? PhanCongNhanSu { get; set; } = new List<Guid>();
    public List<MODELCombobox> PhanCongNhanSuCombobox { get; set; } = new List<MODELCombobox>();

    public Guid? DieuKienTrienKhai_DaiDienDonViGiamSat_DonVi { get; set; }

    public string? DieuKienTrienKhai_DaiDienDonViGiamSat_DonViText { get; set; }

    public int? DieuKienTrienKhai_DaiDienDonViGiamSat_CachGoi { get; set; }

    public string? DieuKienTrienKhai_DaiDienDonViGiamSat_HoVaTen { get; set; }

    public Guid? DieuKienTrienKhai_DaiDienDonViGiamSat_ChucVu { get; set; }

    public string? DieuKienTrienKhai_DaiDienDonViGiamSat_ChucVuText { get; set; }

    public Guid? DieuKienTrienKhai_DaiDienDonViNhaThau_DonVi { get; set; }

    public string? DieuKienTrienKhai_DaiDienDonViNhaThau_DonViText { get; set; }

    public int? DieuKienTrienKhai_DaiDienDonViNhaThau_CachGoi { get; set; }

    public string? DieuKienTrienKhai_DaiDienDonViNhaThau_HoVaTen { get; set; }

    public Guid? DieuKienTrienKhai_DaiDienDonViNhaThau_ChucVu { get; set; }

    public string? DieuKienTrienKhai_DaiDienDonViNhaThau_ChucVuText { get; set; }

    public DateTime? DieuKienTrienKhai_BatDau { get; set; }

    public DateTime? DieuKienTrienKhai_KetThuc { get; set; }

    public string? DieuKienTrienKhai_Tai { get; set; }

    public string? DieuKienTrienKhai_DiaChi { get; set; }

    public string? DieuKienTrienKhai_NoiDung { get; set; }

    public string? DieuKienTrienKhai_YKienKienNghi { get; set; }

    public Guid? NangLucNhaThau_DaiDienDonViGiamSat_DonVi { get; set; }

    public string? NangLucNhaThau_DaiDienDonViGiamSat_DonViText { get; set; }

    public int? NangLucNhaThau_DaiDienDonViGiamSat_CachGoi { get; set; }

    public string? NangLucNhaThau_DaiDienDonViGiamSat_HoVaTen { get; set; }

    public Guid? NangLucNhaThau_DaiDienDonViGiamSat_ChucVu { get; set; }

    public string? NangLucNhaThau_DaiDienDonViGiamSat_ChucVuText { get; set; }

    public Guid? NangLucNhaThau_DaiDienDonViNhaThau_DonVi { get; set; }
    public string? NangLucNhaThau_DaiDienDonViNhaThau_DonViText { get; set; }

    public int? NangLucNhaThau_DaiDienDonViNhaThau_CachGoi { get; set; }

    public string? NangLucNhaThau_DaiDienDonViNhaThau_HoVaTen { get; set; }

    public Guid? NangLucNhaThau_DaiDienDonViNhaThau_ChucVu { get; set; }

    public string? NangLucNhaThau_DaiDienDonViNhaThau_ChucVuText { get; set; }

    public DateTime? NangLucNhaThau_BatDau { get; set; }

    public DateTime? NangLucNhaThau_KetThuc { get; set; }

    public string? NangLucNhaThau_Tai { get; set; }

    public string? NangLucNhaThau_DiaChi { get; set; }

    public string? NangLucNhaThau_NoiDung { get; set; }

    public string? NangLucNhaThau_YKienKienNghi { get; set; }

    public MODELVatTuThietBiPhanMem? VatTuThietBiPhanMem { get; set; } = new MODELVatTuThietBiPhanMem();

    // CV đề nghị triển khai kiểm thử
    public MODELCvDeNghiTrienKhaiKiemThu? CvDeNghiTrienKhaiKiemThu { get; set; }
    public MODELBBKiemPhanMemNoiBoTruocKhiCaiDat? BBKiemPhanMemNoiBo { get; set; }
    public MODELKeHoachVanHanhThuNghiem? KeHoachVanHanhThuNghiem { get; set; }
    public MODELKichBanVanHanhThuNghiem? KichBanVanHanhThuNghiem { get; set; }
    public MODELQuanLyDuAn_BaoCaoKiemThu? BaoCaoKiemThu { get; set; }
    public MODELQuanLyDuAn_BienBanNghiemThu? BienBanNghiemThu { get; set; }
    public MODELQuanLyDuAn_BienBanNghiemThuCaiDat? BienBanNghiemThuCaiDat { get; set; }
    public MODELQuanLyDuAn_KeHoachTrienKhaiTapHuan? KeHoachTrienKhaiTapHuan { get; set; }
    public MODELQuanLyDuAn_BienBanXacNhanHDSD? BienBanXacNhanHDSD { get; set; }
    public MODELQuanLyDuAn_BienBanBanGiaoMaNguon? BienBanBanGiaoMaNguon { get; set; }
    public MODELQuanLyDuAn_BaoCaoHoanThanhHopDong? BaoCaoHoanThanhHopDong { get; set; }
    public string? PhanCongNhanSuThucHien { get; set; }
    public DateTime? NgayBatDau { get; set; }
    public DateTime? NgayBanGiao { get; set; }
    public string? HopDongSo { get; set; }
    public DateTime? KyNgay { get; set; }
    public Guid? GiaiDoanDuAnId { get; set; }
    public string? KhoKhanVuongMac { get; set; }
    public string? ThoiGianConLai { get; set; }
    public double? QuyThoiGianThucHien { get; set; }
    public Guid? ChuDauTuId { get; set; }
    public DateTime? BaoHanh_TuNgay { get; set; }

    public DateTime? BaoHanh_DenNgay { get; set; }

    public DateTime? HoanThanh_NgayNghiemThu { get; set; }

    public Guid? LoaiDuAnId { get; set; }
    public Guid? TinhThanhId { get; set; }
    public Guid? LoaiHopDongId { get; set; }

    public List<MODELCombobox> LoaiCongViec { get; set; } = new List<MODELCombobox>();


    public string? LoaiDuAnString { get; set; }
    public double? GiaTriHD { get; set; }
    public double? SoTienThuChi { get; set; }
    public double? ConLaiThuChi { get; set; }

    public double? TongDuToan { get; set; }
    public DateTime? NgayThu { get; set; }
    public int? Quy { get; set; }

    public string? DonViKyHD { get; set; }
    /// <summary>
    /// Hoa đơn
    /// </summary>
    public double? VATHoaDon { get; set; }
    public double? DoanhThuHoaDon { get; set; }
    public DateTime? NgayHoaDon { get; set; }
    public string? SoHoaDon { get; set; }
    public int? QuyHoaDon { get; set; }
    public string? UserName { get; set; }
    public string? Avatar { get; set; }
    public int? IsKeHoach { get; set; }

    public List<PostChiPhiThucHienRequest> ListChiPhiThucHien { get; set; } = new List<PostChiPhiThucHienRequest>();
}
#region extion

#endregion

/// <summary>Quy trình của một dự án: giai đoạn tuỳ ý, mỗi giai đoạn nhiều đầu việc, đầu việc có việc con nhiều cấp</summary>
public class MODELQuyTrinhDuAn
{
    public Guid DuAnId { get; set; }
    public List<MODELQuyTrinhGiaiDoan> GiaiDoan { get; set; } = new();
    /// <summary>Đầu việc bỏ khỏi quy trình (chỉ khi lưu)</summary>
    public List<Guid> XoaIds { get; set; } = new();
    /// <summary>Đã đổi thứ tự hoặc cấp: ghi lại vị trí của mọi đầu việc (chỉ khi lưu)</summary>
    public bool SapXep { get; set; }
    /// <summary>Người có thể giao việc (chỉ khi đọc)</summary>
    public List<MODELQuyTrinhNguoi> Nguoi { get; set; } = new();
    /// <summary>Mẫu đã lưu (chỉ khi đọc)</summary>
    public List<MODELQuyTrinhNguoi> Mau { get; set; } = new();
    /// <summary>Dự án khác đã có quy trình để chép (chỉ khi đọc)</summary>
    public List<MODELQuyTrinhNguoi> DuAnCo { get; set; } = new();
    /// <summary>Quy trình chung theo loại hợp đồng (chỉ khi đọc)</summary>
    public List<MODELQuyTrinhLoai> Loai { get; set; } = new();
    /// <summary>Loại hợp đồng của dự án này (chỉ khi đọc)</summary>
    public string MaLoai { get; set; } = "CHUNG";
    /// <summary>Tên DM_LOAIHOPDONG và mẫu quy trình gắn với loại đó (chỉ khi đọc)</summary>
    public string? LoaiHopDong { get; set; }
    public Guid? MauId { get; set; }
    public string? MaDuAn { get; set; }
    public string? TenDuAn { get; set; }
    public DateTime? TuNgay { get; set; }
    public DateTime? DenNgay { get; set; }
}

public class MODELQuyTrinhNguoi
{
    public Guid Id { get; set; }
    public string Ten { get; set; } = "";
}

public class MODELQuyTrinhLoai
{
    public string Ma { get; set; } = "";
    public string Ten { get; set; } = "";
    public int SoGiaiDoan { get; set; }
    public int SoViec { get; set; }
}

/// <summary>Vị trí đã lưu của công việc, chi tiết công việc, chấm công</summary>
public class MODELViTri
{
    /// <summary>VIEC, CHITIET, VAO, RA, LICHSU</summary>
    public string Loai { get; set; } = "";
    public string Ten { get; set; } = "";
    public string? Thuoc { get; set; }
    public string? Nguoi { get; set; }
    public DateTime? Luc { get; set; }
    public decimal Lat { get; set; }
    public decimal Lon { get; set; }
    /// <summary>Công việc hoặc dòng chấm công để mở xem</summary>
    public Guid? MaId { get; set; }
    public string? DuAn { get; set; }
    public Guid? NguoiId { get; set; }
}

public class MODELViTriThongKe
{
    public List<MODELViTri> Diem { get; set; } = new();
    /// <summary>TATCA hoặc CAPDUOI: phạm vi người xem được</summary>
    public string PhamVi { get; set; } = "CAPDUOI";
    public bool CatBot { get; set; }
}

/// <summary>Chủ đầu tư trên bản đồ: vị trí, liên hệ, các dự án</summary>
public class MODELChuDauTuBanDo
{
    public Guid Khoa { get; set; }
    public string Ten { get; set; } = "";
    public string? DiaChi { get; set; }
    public string? Tinh { get; set; }
    public string? LienHe { get; set; }
    public string? DienThoai { get; set; }
    public string? Email { get; set; }
    public decimal? Lat { get; set; }
    public decimal? Lon { get; set; }
    /// <summary>GHIM: người dùng ghim; VIEC: gom từ vị trí làm việc của dự án; trống: chưa có tọa độ</summary>
    public string? Nguon { get; set; }
    public int SoViTri { get; set; }
    public string? NguoiGhim { get; set; }
    public List<MODELChuDauTuBanDo_DuAn> DuAn { get; set; } = new();
}

public class MODELChuDauTuBanDo_DuAn
{
    public Guid Id { get; set; }
    public string? Ma { get; set; }
    public string Ten { get; set; } = "";
    /// <summary>Địa điểm triển khai</summary>
    public string? DiaChi { get; set; }
    public string? ChuTri { get; set; }
    public DateTime? TuNgay { get; set; }
    public DateTime? DenNgay { get; set; }
    public DateTime? BaoHanhDen { get; set; }
    public double TienDo { get; set; }
    public bool DaNghiemThu { get; set; }
    public int SoViec { get; set; }
    public int Xong { get; set; }
    public int Tre { get; set; }
}

public class LuuToaDoChuDauTuRequest
{
    public double? DoChinhXac { get; set; }
    public Guid Khoa { get; set; }
    public decimal? Lat { get; set; }
    public decimal? Lon { get; set; }
    public bool Xoa { get; set; }
}

public class ViTriRequest
{
    /// <summary>VIEC, DUAN, CHAMCONG</summary>
    public string Loai { get; set; } = "";
    public Guid Id { get; set; }
    public DateTime? TuNgay { get; set; }
    public DateTime? DenNgay { get; set; }
    /// <summary>sb-bando-canhan: CHAMCONG chỉ lấy vị trí của chính người đăng nhập (bản đồ chấm công cá nhân)</summary>
    public bool CaNhan { get; set; }
}

/// <summary>Sơ đồ tư duy theo dõi một dự án: tiến độ, công việc, trễ hạn, người tham gia, lỗi, yêu cầu</summary>
public class MODELSoDoDuAn
{
    public Guid DuAnId { get; set; }
    public string? MaDuAn { get; set; }
    public string? TenDuAn { get; set; }
    public string? ChuDauTu { get; set; }
    public string? LoaiHopDong { get; set; }
    public string? SoHopDong { get; set; }
    public string? ChuTri { get; set; }
    public string? KhoKhan { get; set; }
    public DateTime? TuNgay { get; set; }
    public DateTime? DenNgay { get; set; }
    /// <summary>Trung bình các việc cuối nhánh, việc xong tính 100</summary>
    public double TienDo { get; set; }
    /// <summary>Phần thời gian đã qua của hợp đồng</summary>
    public double? ThoiGianQua { get; set; }
    public int? ConLai { get; set; }
    /// <summary>Ngày xong ước theo tốc độ hiện tại</summary>
    public DateTime? DuBaoXong { get; set; }
    /// <summary>XONG, QUAHAN, CHAM, DUNG, CHUA</summary>
    public string TinhTrang { get; set; } = "CHUA";
    public DateTime? CapNhat { get; set; }
    public List<MODELSoDoMoc> Moc { get; set; } = new();
    public List<MODELSoDoGiaiDoan> GiaiDoan { get; set; } = new();
    public List<MODELSoDoViec> Viec { get; set; } = new();
    public List<MODELSoDoNguoi> Nguoi { get; set; } = new();
    public List<MODELSoDoLoi> Loi { get; set; } = new();
    public List<MODELSoDoYeuCau> YeuCau { get; set; } = new();
}

public class MODELSoDoMoc
{
    public string Ten { get; set; } = "";
    public DateTime Ngay { get; set; }
}

public class MODELSoDoGiaiDoan
{
    public Guid? Id { get; set; }
    public string Ten { get; set; } = "";
}

public class MODELSoDoViec
{
    public Guid Id { get; set; }
    public Guid? ChaId { get; set; }
    public Guid? GiaiDoanId { get; set; }
    public string Ten { get; set; } = "";
    public int TrangThaiId { get; set; }
    public double TienDo { get; set; }
    public DateTime? TuNgay { get; set; }
    public DateTime? DenNgay { get; set; }
    public DateTime? NgayXong { get; set; }
    public DateTime? LanCuoi { get; set; }
    public Guid? NguoiId { get; set; }
    public Guid? KiemTraId { get; set; }
    public double Gio { get; set; }
    public double? GioDuKien { get; set; }
    public int LoiMo { get; set; }
    /// <summary>Có việc con thì không tính vào số đếm</summary>
    public bool LaCha { get; set; }
    /// <summary>Số ngày trễ: chưa xong tính đến hôm nay, đã xong tính đến ngày xong</summary>
    public int NgayTre { get; set; }
    /// <summary>XONG, XONGTRE, TRE, SAP (trong 3 ngày), DUNG, KHONGHAN</summary>
    public string Muc { get; set; } = "DUNG";
}

public class MODELSoDoNguoi
{
    public Guid Id { get; set; }
    public string Ten { get; set; } = "";
    public string? PhongBan { get; set; }
    public List<string> VaiTro { get; set; } = new();
    public int SoViec { get; set; }
    public int Xong { get; set; }
    public int Tre { get; set; }
    public double Gio { get; set; }
}

public class MODELSoDoLoi
{
    public Guid CongViecId { get; set; }
    public string Ten { get; set; } = "";
    public DateTime NgayTao { get; set; }
    public DateTime? Han { get; set; }
    public bool DaXong { get; set; }
}

public class MODELSoDoYeuCau
{
    public string PhanHe { get; set; } = "";
    public string NoiDung { get; set; } = "";
    public DateTime Ngay { get; set; }
    public DateTime? NgayXuLy { get; set; }
    public string? NguoiXuLy { get; set; }
}

public class MODELKeHoachDuLieu
{
    public Guid DuAnId { get; set; }
    public string? MaDuAn { get; set; }
    public string? TenDuAn { get; set; }
    public DateTime? TuNgay { get; set; }
    public DateTime? DenNgay { get; set; }
    public List<MODELKeHoachMuc> GiaiDoan { get; set; } = new();
    public List<MODELKeHoachNguoi> Nguoi { get; set; } = new();
    public List<string> TenViec { get; set; } = new();
    public List<string> NgayLe { get; set; } = new();
}

public class MODELKeHoachMuc
{
    public Guid Id { get; set; }
    public string? Ten { get; set; }
}

public class MODELKeHoachNguoi
{
    public Guid Id { get; set; }
    public string UserName { get; set; } = "";
    public string Ten { get; set; } = "";
    public string? PhongBan { get; set; }
    public bool ThanhVien { get; set; }
    public int SoViec { get; set; }
    public double Gio { get; set; }
}

public class MODELKeHoachViec
{
    public string? Nhom { get; set; }
    public string Ten { get; set; } = "";
    public string? MoTa { get; set; }
    public string? TacNhan { get; set; }
    public string? MucDo { get; set; }
    public List<string> Buoc { get; set; } = new();
    public double? Gio { get; set; }
    public Guid? NguoiThucHienId { get; set; }
    public Guid? NguoiKiemTraId { get; set; }
    public DateTime? TuNgay { get; set; }
    public DateTime? DenNgay { get; set; }
}

public class LuuKeHoachRequest
{
    public Guid DuAnId { get; set; }
    public Guid? GiaiDoanId { get; set; }
    /// <summary>Mỗi nhóm thành một việc cha</summary>
    public bool NhomLaCha { get; set; } = true;
    /// <summary>Mỗi bước trong mô tả thành một việc con</summary>
    public bool TachBuoc { get; set; }
    public bool BaoNguoiNhan { get; set; } = true;
    public List<MODELKeHoachViec>? Muc { get; set; }
}

public class MODELKeHoachKetQua
{
    public int Them { get; set; }
    public int SoNhom { get; set; }
    public int SoBuoc { get; set; }
    public List<string> BoQua { get; set; } = new();
    /// <summary>Số việc giao cho từng người</summary>
    public Dictionary<Guid, int> Giao { get; set; } = new();
}

/// <summary>Trang tính đọc từ tệp Excel người dùng tải lên</summary>
public class MODELKeHoachTrang
{
    public string Ten { get; set; } = "";
    public List<List<string?>> Dong { get; set; } = new();
    public bool CatBot { get; set; }
}

public class MODELQuyTrinhGiaiDoan
{
    public Guid? Id { get; set; }
    public string Ten { get; set; } = "";
    public List<MODELQuyTrinhViec> Viec { get; set; } = new();
}

public class MODELQuyTrinhViec
{
    public Guid? Id { get; set; }
    public string Ten { get; set; } = "";
    public string? MoTa { get; set; }
    public string? DauVao { get; set; }
    public string? DonVi { get; set; }
    public Guid? NguoiThucHienId { get; set; }
    public DateTime? TuNgay { get; set; }
    public DateTime? DenNgay { get; set; }
    public int TrangThaiId { get; set; }
    public double TienDo { get; set; }
    public DateTime? NgayHoanThanh { get; set; }
    public List<MODELQuyTrinhViec> Con { get; set; } = new();
}

public class LuuMauQuyTrinhRequest
{
    public Guid DuAnId { get; set; }
    public string Ten { get; set; } = "";
}

/// <summary>Nguồn lấy quy trình: loại hợp đồng, mẫu đã lưu hoặc chép từ dự án khác</summary>
public class LayMauQuyTrinhRequest
{
    public string? Loai { get; set; }
    public Guid? KeHoachMauId { get; set; }
    public Guid? DuAnId { get; set; }
}

public class ApDungQuyTrinhRequest
{
    public List<Guid> DuAnIds { get; set; } = new();
    /// <summary>Để trống thì mỗi dự án dùng quy trình theo loại của nó</summary>
    public string? Loai { get; set; }
    public Guid? KeHoachMauId { get; set; }
    /// <summary>Chia ngày theo thời gian của dự án</summary>
    public bool ChiaNgay { get; set; }
}

/// <summary>Tình trạng quy trình của mọi dự án</summary>
public class MODELQuyTrinhTongHop
{
    public List<MODELQuyTrinhLoai> Loai { get; set; } = new();
    public List<MODELQuyTrinhNguoi> Mau { get; set; } = new();
    public List<MODELQuyTrinhDong> DuAn { get; set; } = new();
}

public class MODELQuyTrinhDong
{
    public Guid DuAnId { get; set; }
    public string? MaDuAn { get; set; }
    public string? TenDuAn { get; set; }
    public string? ChuDauTu { get; set; }
    public string MaLoai { get; set; } = "CHUNG";
    public string Loai { get; set; } = "";
    public DateTime? TuNgay { get; set; }
    public DateTime? DenNgay { get; set; }
    public int SoViec { get; set; }
    public int Xong { get; set; }
    public int Tre { get; set; }
    public int ChuaGiao { get; set; }
    public double TienDo { get; set; }
    public string? DangO { get; set; }
    /// <summary>CHUA, DANG, TRE, XONG</summary>
    public string TrangThai { get; set; } = "CHUA";
    public List<MODELQuyTrinhDongGiaiDoan> GiaiDoan { get; set; } = new();
}

public class MODELQuyTrinhDongGiaiDoan
{
    public string Ten { get; set; } = "";
    public int SoViec { get; set; }
    public int Xong { get; set; }
    public int Tre { get; set; }
    public double TienDo { get; set; }
}
