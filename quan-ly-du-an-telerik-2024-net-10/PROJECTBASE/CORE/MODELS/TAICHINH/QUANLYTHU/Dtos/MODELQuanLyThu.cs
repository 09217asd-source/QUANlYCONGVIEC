using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.TAICHINH.QUANLYTHU.Dtos;
public class MODELQuanLyThu : MODELBase
{
    public Guid Id { get; set; }
    public Guid DuAnId { get; set; }
    public string DuAn { get; set; } = string.Empty;
    public int? PhuongThucThanhToan { get; set; }
    public string? PhuongThucThanhToanText { get; set; }
    public string? SoPhieu { get; set; }
    public Guid? NguoiNopTienId { get; set; }
    public string? NguoiNopTienText { get; set; }
    public Guid? ChungTuId { get; set; }
    public string? ChungTuText { get; set; }
    public DateTime? NgayChungTu { get; set; }
    public decimal? TongThu { get; set; } = 0;
    public Guid? PhanLoaiThuChiId { get; set; }
    public string? PhanLoaiThuChiText { get; set; }
    public Guid? TaiKhoanChuyenId { get; set; }
    public string? TaiKhoanChuyenText { get; set; }
    public Guid? NguoiDuyetId { get; set; }
    public string? NguoiDuyetText { get; set; }
    public string? NoiDungThu { get; set; }
    public string? MoTaChiTiet { get; set; }
    public string? SoTienBangChu { get; set; }
    public bool? IsHoaDonVAT { get; set; }
    public bool IsDuyet { get; set; } = false;
    public string? FolderTemp { get; set; }
    public string? TepDinhKemIDs { get; set; }
    public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
    public bool IsTepDinhKem { get; set; } = false;

    #region LOGIC MỚI
    public bool? IsNguoiNhan { get; set; } = false;
    public bool? DaGui { get; set; } = false;
    public bool? ThongBaoGui { get; set; }
    public bool? ChuaDuyet { get; set; } = false;
    public Guid? NguoiXacNhanId { get; set; }
    public bool? IsGui { get; set; } = false;
    public string? LyDoTraVe { get; set; } = "";
    public string? LyDoTraVeText { get; set; } = "";
    #endregion

    /// <summary>NHAP, CHO, DUYET</summary>
    public string TrangThai { get; set; } = "NHAP";

    // Không dùng
    public decimal? ThanhToanTienMat { get; set; }
    public decimal? ThanhToanChuyenKhoan { get; set; }
    public string? LyDo { get; set; }
    public Guid? LyDoId { get; set; }
    public string? LyDo1 { get; set; }
    public string? NguoiNopTien { get; set; }
}