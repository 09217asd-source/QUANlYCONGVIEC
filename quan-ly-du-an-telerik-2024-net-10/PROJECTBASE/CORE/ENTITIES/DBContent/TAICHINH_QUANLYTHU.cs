using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class TAICHINH_QUANLYTHU
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public string? LyDo { get; set; }

    public decimal? TongThu { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public Guid? LyDoId { get; set; }

    public Guid? NguoiNopTienId { get; set; }

    public Guid? ChungTuId { get; set; }

    public Guid? PhanLoaiThuChiId { get; set; }

    public Guid? TaiKhoanChuyenId { get; set; }

    public Guid? NguoiDuyetId { get; set; }

    public string? NoiDungThu { get; set; }

    public string? MoTaChiTiet { get; set; }

    public string? SoTienBangChu { get; set; }

    public bool? IsHoaDonVAT { get; set; }

    public string? SoPhieu { get; set; }

    public DateTime? NgayChungTu { get; set; }

    public bool? IsDuyet { get; set; }

    public Guid? NguoiXacNhanId { get; set; }

    public int? PhuongThucThanhToan { get; set; }

    public string? NguoiNopTien { get; set; }

    public int? ChungTuGoc { get; set; }

    public bool? IsChuyenKhoan { get; set; }

    public bool? IsTienMat { get; set; }

    public double? SoTienChuyenKhoan { get; set; }

    public double? SoTienMat { get; set; }

    public Guid? LoaiHopDongId { get; set; }

    public string? SoHopDong { get; set; }

    public DateTime? NgayKy { get; set; }

    public Guid? DonViId { get; set; }

    public virtual ICollection<KT_HOPDONG_THUTRUOC> KT_HOPDONG_THUTRUOCs { get; set; } = new List<KT_HOPDONG_THUTRUOC>();

    public virtual ICollection<KT_SAOKE_GIAODICH> KT_SAOKE_GIAODICHes { get; set; } = new List<KT_SAOKE_GIAODICH>();
}
