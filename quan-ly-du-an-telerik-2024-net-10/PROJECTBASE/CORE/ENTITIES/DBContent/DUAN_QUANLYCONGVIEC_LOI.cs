using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class DUAN_QUANLYCONGVIEC_LOI
{
    public Guid Id { get; set; }

    public Guid CongViecId { get; set; }

    public string TenGoi { get; set; } = null!;

    public string MoTa { get; set; } = null!;

    public DateTime? NgayFix { get; set; }

    public double? SoGioFix { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoiXoa { get; set; }

    public bool IsDeleted { get; set; }

    public bool? IsThuyetTrinh { get; set; }

    public bool? TrangThaiId { get; set; }

    public Guid? ChiTietCongViecId { get; set; }

    public DateTime? NgayTest { get; set; }

    public double? SoGioTest { get; set; }

    public int? MucDoId { get; set; }

    public bool IsCoLoi { get; set; }

    public bool IsOT { get; set; }

    public string? LyDoOT { get; set; }

    public string? YeuCauTest { get; set; }

    public string? YeuCauFix { get; set; }

    public DateTime? NgayChuyenTest { get; set; }

    public DateTime? NgayChuyenLoi { get; set; }

    public int? TrangThaiXuLyId { get; set; }

    public int? LoaiKetQuaId { get; set; }

    public Guid? NguoiKiemTraId { get; set; }

    public Guid? NguoiXuLyLoiId { get; set; }

    public Guid? NguoiDuyetId { get; set; }

    public DateTime? NgayDuyet { get; set; }

    public int LanXuLy { get; set; }

    public Guid? ParentLoiId { get; set; }

    public DateTime? HanXuLy { get; set; }

    public DateTime? NgayHoanTat { get; set; }

    public string? KetQuaDanhGia { get; set; }

    public string? GhiChuNoiBo { get; set; }

    public string? TapTinDinhKemJson { get; set; }

    public string? AnhChupManHinhJson { get; set; }

    public int? MucDoUuTienId { get; set; }

    public virtual ICollection<DUAN_QUANLYCONGVIEC_LOI> InverseParentLoi { get; set; } = new List<DUAN_QUANLYCONGVIEC_LOI>();

    public virtual TAIKHOAN? NguoiDuyet { get; set; }

    public virtual TAIKHOAN? NguoiKiemTra { get; set; }

    public virtual TAIKHOAN? NguoiXuLyLoi { get; set; }

    public virtual DUAN_QUANLYCONGVIEC_LOI? ParentLoi { get; set; }
}
