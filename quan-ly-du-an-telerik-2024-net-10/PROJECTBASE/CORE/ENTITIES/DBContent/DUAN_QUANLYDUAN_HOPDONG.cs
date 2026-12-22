using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYDUAN_HOPDONG
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public Guid? GoiThauId { get; set; }

    public string? SoHopDong { get; set; }

    public string? TenHopDong { get; set; }

    public Guid? LoaiHopDongId { get; set; }

    public string? NhaThau { get; set; }

    public Guid? NhaThauId { get; set; }

    public double? GiaTriHopDong { get; set; }

    public DateTime? NgayKy { get; set; }

    public DateTime? HieuLuc_TuNgay { get; set; }

    public DateTime? HieuLuc_DenNgay { get; set; }

    public DateTime? BaoHanh_TuNgay { get; set; }

    public DateTime? BaoHanh_DenNgay { get; set; }

    public int? TrangThai { get; set; }

    public string? GhiChu { get; set; }

    public DateTime NgayTao { get; set; }

    public string? NguoiTao { get; set; }

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public string? MaTienTe { get; set; }

    public double? TyGia { get; set; }

    public int? ChuKyThueBaoThang { get; set; }

    public double? GiaTriMoiKy { get; set; }

    public DateOnly? NgayXuatHDKeTiep { get; set; }

    public byte? LoaiTinhPhi { get; set; }

    public decimal? DonGiaGio { get; set; }

    // Gói giờ hỗ trợ trả trước (phase 11): giờ timesheet của công việc sinh từ yêu cầu hỗ trợ trừ dần
    public double? SoGioGoi { get; set; }

    public virtual ICollection<DUAN_QUANLYDUAN_DOTTHANHTOAN> DUAN_QUANLYDUAN_DOTTHANHTOANs { get; set; } = new List<DUAN_QUANLYDUAN_DOTTHANHTOAN>();

    public virtual ICollection<DUAN_QUANLYDUAN_PHULUCHD> DUAN_QUANLYDUAN_PHULUCHDs { get; set; } = new List<DUAN_QUANLYDUAN_PHULUCHD>();

    public virtual ICollection<KT_HOPDONG_THUTRUOC> KT_HOPDONG_THUTRUOCs { get; set; } = new List<KT_HOPDONG_THUTRUOC>();

    public virtual ICollection<KT_SAOKE_GIAODICH> KT_SAOKE_GIAODICHes { get; set; } = new List<KT_SAOKE_GIAODICH>();

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;

    public virtual DUAN_QUANLYDUAN_GOITHAU? GoiThau { get; set; }
}
