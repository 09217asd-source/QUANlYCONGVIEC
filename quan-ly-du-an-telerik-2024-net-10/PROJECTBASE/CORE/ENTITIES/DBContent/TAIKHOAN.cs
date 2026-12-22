using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class TAIKHOAN
{
    public Guid Id { get; set; }

    public string UserName { get; set; } = null!;

    public Guid? TinhId { get; set; }

    public Guid? HuyenId { get; set; }

    public Guid? XaId { get; set; }

    public Guid VaiTroId { get; set; }

    public Guid? DonViId { get; set; }

    public Guid? PhongBanId { get; set; }

    public Guid? NguoiQuanLyId { get; set; }

    public Guid? LoaiTaiKhoanId { get; set; }

    public string? SoDienThoai { get; set; }

    public string? Email { get; set; }

    public string? HoLot { get; set; }

    public string Ten { get; set; } = null!;

    public DateOnly? NgaySinh { get; set; }

    /// <summary>
    /// 0: nam, 1: nữ
    /// </summary>
    public int GioiTinh { get; set; }

    public string? AnhDaiDien { get; set; }

    public string MatKhau { get; set; } = null!;

    public string MatKhauSalt { get; set; } = null!;

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    /// <summary>
    /// Số lần đăng nhập sai
    /// </summary>
    public int CountLoginFail { get; set; }

    /// <summary>
    /// Thời gian đăng nhập sai gần nhất
    /// </summary>
    public DateTime? TimeLoginFail { get; set; }

    /// <summary>
    /// Thời gian đổi mật khẩu gần nhất
    /// </summary>
    public DateTime? TimeChangePassword { get; set; }

    /// <summary>
    /// Là đăng nhập lần đầu
    /// </summary>
    public bool? IsFirstLogin { get; set; }

    public Guid? ChucVuID { get; set; }

    public Guid? DuAnId { get; set; }

    public string? MaNV { get; set; }

    public string? AnhChuKy { get; set; }

    public int Level { get; set; }

    public bool IsTaiKhoanKeToan { get; set; }

    public Guid? NhanSuId { get; set; }

    public virtual ICollection<DANGKYLICHCONGTAC_THANHPHAN> DANGKYLICHCONGTAC_THANHPHANs { get; set; } = new List<DANGKYLICHCONGTAC_THANHPHAN>();

    public virtual ICollection<DUAN_QUANLYCONGVIEC_LOI> DUAN_QUANLYCONGVIEC_LOINguoiDuyets { get; set; } = new List<DUAN_QUANLYCONGVIEC_LOI>();

    public virtual ICollection<DUAN_QUANLYCONGVIEC_LOI> DUAN_QUANLYCONGVIEC_LOINguoiKiemTras { get; set; } = new List<DUAN_QUANLYCONGVIEC_LOI>();

    public virtual ICollection<DUAN_QUANLYCONGVIEC_LOI> DUAN_QUANLYCONGVIEC_LOINguoiXuLyLois { get; set; } = new List<DUAN_QUANLYCONGVIEC_LOI>();

    public virtual ICollection<TAIKHOAN_DONVI> TAIKHOAN_DONVIs { get; set; } = new List<TAIKHOAN_DONVI>();
}
