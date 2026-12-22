using System;
using System.Collections.Generic;

namespace BE.DBContent;

public partial class DUAN_QUANLYDUAN
{
    public Guid Id { get; set; }

    public string? MaDuAn { get; set; }

    public string TenDuAn { get; set; } = null!;

    public string? ChuDauTu { get; set; }

    public Guid? GiaiDoanId { get; set; }

    public DateTime? ThoiGianBatDau { get; set; }

    public DateTime? ThoiGianKetThuc { get; set; }

    public double? TienDo { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public int? LoaiDuAn { get; set; }

    public double? ChiPhiHoSo { get; set; }

    public double? ChiPhiTrienKhai { get; set; }

    public double? ChiPhiCode { get; set; }

    public bool? IsCanhBaoHetHan { get; set; }

    public double? QuyThoiGianThucHien { get; set; }

    public Guid? NguoiChuTriId { get; set; }

    public string? CanCuPhapLy { get; set; }

    public string? SoHopDong { get; set; }

    public string? MucDichYeuCau { get; set; }

    public string? KienNghi { get; set; }

    public string? PhuLuc { get; set; }

    public Guid? DieuKienTrienKhai_DaiDienDonViGiamSat_DonVi { get; set; }

    public int? DieuKienTrienKhai_DaiDienDonViGiamSat_CachGoi { get; set; }

    public string? DieuKienTrienKhai_DaiDienDonViGiamSat_HoVaTen { get; set; }

    public Guid? DieuKienTrienKhai_DaiDienDonViGiamSat_ChucVu { get; set; }

    public Guid? DieuKienTrienKhai_DaiDienDonViNhaThau_DonVi { get; set; }

    public int? DieuKienTrienKhai_DaiDienDonViNhaThau_CachGoi { get; set; }

    public string? DieuKienTrienKhai_DaiDienDonViNhaThau_HoVaTen { get; set; }

    public Guid? DieuKienTrienKhai_DaiDienDonViNhaThau_ChucVu { get; set; }

    public DateTime? DieuKienTrienKhai_BatDau { get; set; }

    public DateTime? DieuKienTrienKhai_KetThuc { get; set; }

    public string? DieuKienTrienKhai_Tai { get; set; }

    public string? DieuKienTrienKhai_DiaChi { get; set; }

    public string? DieuKienTrienKhai_NoiDung { get; set; }

    public string? DieuKienTrienKhai_YKienKienNghi { get; set; }

    public Guid? NangLucNhaThau_DaiDienDonViGiamSat_DonVi { get; set; }

    public int? NangLucNhaThau_DaiDienDonViGiamSat_CachGoi { get; set; }

    public string? NangLucNhaThau_DaiDienDonViGiamSat_HoVaTen { get; set; }

    public Guid? NangLucNhaThau_DaiDienDonViGiamSat_ChucVu { get; set; }

    public Guid? NangLucNhaThau_DaiDienDonViNhaThau_DonVi { get; set; }

    public int? NangLucNhaThau_DaiDienDonViNhaThau_CachGoi { get; set; }

    public string? NangLucNhaThau_DaiDienDonViNhaThau_HoVaTen { get; set; }

    public Guid? NangLucNhaThau_DaiDienDonViNhaThau_ChucVu { get; set; }

    public DateTime? NangLucNhaThau_BatDau { get; set; }

    public DateTime? NangLucNhaThau_KetThuc { get; set; }

    public string? NangLucNhaThau_Tai { get; set; }

    public string? NangLucNhaThau_DiaChi { get; set; }

    public string? NangLucNhaThau_NoiDung { get; set; }

    public string? NangLucNhaThau_YKienKienNghi { get; set; }

    public string? TenPhanMem { get; set; }

    public string? PhienBan { get; set; }

    public string? PhanCongNhanSuThucHien { get; set; }

    public DateTime? NgayBatDau { get; set; }

    public DateTime? NgayBanGiao { get; set; }

    public string? HopDongSo { get; set; }

    public DateTime? KyNgay { get; set; }

    public Guid? GiaiDoanDuAnId { get; set; }

    public string? KhoKhanVuongMac { get; set; }

    public Guid? KeHoachMauId { get; set; }

    public Guid? ChuDauTuId { get; set; }

    public DateTime? BaoHanh_TuNgay { get; set; }

    public DateTime? BaoHanh_DenNgay { get; set; }

    public DateTime? HoanThanh_NgayNghiemThu { get; set; }

    public Guid? TinhThanhId { get; set; }

    public Guid? LoaiHopDongId { get; set; }

    public Guid? LoaiDuAnId { get; set; }

    public double? GiaTriHD { get; set; }

    public string? DonViKyHD { get; set; }

    public double? TongDuToan { get; set; }

    public int? TrangThaiDuAnId { get; set; }

    public virtual ICollection<DM_QUANLYDENGHITHANHTOAN> DM_QUANLYDENGHITHANHTOANs { get; set; } = new List<DM_QUANLYDENGHITHANHTOAN>();

    public virtual ICollection<DM_QUANLYTAMUNG> DM_QUANLYTAMUNGs { get; set; } = new List<DM_QUANLYTAMUNG>();

    public virtual ICollection<DM_QUANLYTHANHTOANTAMUNG> DM_QUANLYTHANHTOANTAMUNGs { get; set; } = new List<DM_QUANLYTHANHTOANTAMUNG>();

    public virtual ICollection<DUAN_CHIPHI_DINHKY> DUAN_CHIPHI_DINHKies { get; set; } = new List<DUAN_CHIPHI_DINHKY>();

    public virtual ICollection<DUAN_CHIPHI_TUCHI> DUAN_CHIPHI_TUCHIs { get; set; } = new List<DUAN_CHIPHI_TUCHI>();

    public virtual ICollection<DUAN_QUANLYCONGVIEC> DUAN_QUANLYCONGVIECs { get; set; } = new List<DUAN_QUANLYCONGVIEC>();

    public virtual ICollection<DUAN_QUANLYDUAN_DOTTHANHTOAN> DUAN_QUANLYDUAN_DOTTHANHTOANs { get; set; } = new List<DUAN_QUANLYDUAN_DOTTHANHTOAN>();

    public virtual ICollection<DUAN_QUANLYDUAN_GOITHAU> DUAN_QUANLYDUAN_GOITHAUs { get; set; } = new List<DUAN_QUANLYDUAN_GOITHAU>();

    public virtual ICollection<DUAN_QUANLYDUAN_HOPDONG> DUAN_QUANLYDUAN_HOPDONGs { get; set; } = new List<DUAN_QUANLYDUAN_HOPDONG>();

    public virtual ICollection<HR_DANHGIA_KY> HR_DANHGIA_Kies { get; set; } = new List<HR_DANHGIA_KY>();

    public virtual ICollection<HR_HOSO_CCCD> HR_HOSO_CCCDs { get; set; } = new List<HR_HOSO_CCCD>();

    public virtual ICollection<KT_BUTTOAN_CHITIET> KT_BUTTOAN_CHITIETs { get; set; } = new List<KT_BUTTOAN_CHITIET>();

    public virtual ICollection<KT_BUTTOAN> KT_BUTTOANs { get; set; } = new List<KT_BUTTOAN>();

    public virtual ICollection<KT_HOADON> KT_HOADONs { get; set; } = new List<KT_HOADON>();

    public virtual ICollection<KT_TSCD> KT_TSCDs { get; set; } = new List<KT_TSCD>();

    public virtual ICollection<TAIKHOAN> TAIKHOANs { get; set; } = new List<TAIKHOAN>();

    public virtual ICollection<THONGTINTAISAN_LICHSUSUDUNG> THONGTINTAISAN_LICHSUSUDUNGs { get; set; } = new List<THONGTINTAISAN_LICHSUSUDUNG>();
}
