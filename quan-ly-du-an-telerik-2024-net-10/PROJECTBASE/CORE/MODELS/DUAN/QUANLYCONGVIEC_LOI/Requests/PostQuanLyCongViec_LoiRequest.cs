using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
public class PostQuanLyCongViec_LoiRequest : BaseRequest
{
    public Guid Id { get; set; }
    [Required(ErrorMessage = "Công việc bắt buộc chọn")]
    public Guid? CongViecId { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Chi tiết công việc bắt buộc chọn")]
    public Guid? ChiTietCongViecId { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Tên lỗi bắt buộc nhập")]
    public string? TenGoi { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Mô tả lỗi chi tiết bắt buộc nhập")]
    public string? MoTa { get; set; }
    public string? TenCongViecCon { get; set; }
    public string? TenCongViec { get; set; }
    public DateTime? NgayFix { get; set; }
    public double SoGioFix { get; set; }
    public DateTime? NgayTest { get; set; }
    public double SoGioTest { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Vui lòng chọn mức độ lỗi")]
    public int? MucDoId { get; set; }
    public bool? IsCoLoi { get; set; }
    //TepDinhKem
    public string FolderUploadLoi { get; set; } = Guid.NewGuid().ToString();
    public string? FolderTemp { get; set; }
    public string? TepDinhKemLoiIDs { get; set; }
    public List<MODELTepDinhKem>? ListTepDinhKemLoi { get; set; }
    public bool IsTepDinhKemLoi { get; set; } = false;
    public bool IsOT { get; set; } = false;
    public string? LyDoOT { get; set; }
    public string? YeuCauTest { get; set; }
    public string? YeuCauFix { get; set; }
    public int? TrangThaiXuLyId { get; set; }
    public int? LoaiKetQuaId { get; set; }
    public Guid? NguoiKiemTraId { get; set; }
    public int? MucDoUuTienId { get; set; }
    public DateTime? NgayDuyet { get; set; }
    public string? GhiChu { get; set; }

    // Bổ sung trong lớp hiện có; bỏ thuộc tính trùng nếu dự án đã khai báo.
    // Không dùng TrangThaiXuLyId để quyết định workflow.
    public string? ThaoTac { get; set; } // LUU | DONG_Y | KIEM_TRA_LAI
    public Guid? ParentLoiId { get; set; }
    public int LanXuLy { get; set; } = 1;
    public bool? TrangThaiId { get; set; }
    public string? TapTinDinhKemJson { get; set; }
    public Guid? AssignTo { get; set; }
    public Guid? NguoiThucHienId { get; set; }
    public bool CanCreate { get; set; }
    public bool CanEditTest { get; set; }
    public bool CanFix { get; set; }
    public bool CanReview { get; set; }
    public bool CanAttach { get; set; }
    public bool IsLatest { get; set; }
    public string? LockReason { get; set; }
    public List<PostQuanLyCongViec_LoiRequest> LichSuXuLy { get; set; } = new();
    public string? TenNguoiTest { get; set; }
    public string? TenNguoiThucHien { get; set; }
    public string? TenNguoiDangNhap { get; set; }
    public bool IsNguoiTest { get; set; }
    public bool IsNguoiFix { get; set; }
}

public class PostQuanLyCongViec_LoiRequestValidator : AbstractValidator<PostQuanLyCongViec_LoiRequest>
{
    public PostQuanLyCongViec_LoiRequestValidator()
    {

        RuleFor(r => r.ChiTietCongViecId).NotEmpty().WithMessage("Vui lòng chọn chi tiết công việc");

        RuleFor(r => r.TenGoi).NotEmpty().WithMessage("Tên lỗi bắt buộc nhập");

        When(r => r.IsOT, () =>
        {
            RuleFor(r => r.LyDoOT)
                .NotEmpty().WithMessage("Lý do OT không được rỗng khi chọn OT.");
        });
    }
}
public class PostChuyenNguoiTestRequest
{
    public Guid? CongViecId { get; set; }
    public Guid? ChiTietCongViecId { get; set; }
    public int? TrangThaiId { get; set; }

    public string? TenCongViecCon { get; set; }
    public string? TenCongViec { get; set; }
    public Guid? NguoiKiemTraId { get; set; }
    public DateTime? NgayChuyenTest { get; set; }
    public string? YeuCauTest { get; set; }
    public string? TenGoi { get; set; }
    public string? MoTa { get; set; }
}
public class PostXacNhanTest
{
    public Guid? LoiId { get; set; }
    public Guid? Id { get; set; }
}
public class PostMoveStatus
{
    public Guid? Id { get; set; }
    public string? ItemType { get; set; }
    public int TrangThaiId { get; set; } = 1;
    public Guid? AssignTo { get; set; }
    public string? Mode { get; set; }
}

public class PostMoLaiCongViec
{
    public Guid? Id { get; set; }
    public string? ItemType { get; set; }
}
public class ModelXacNhan
{
    public bool Status { get; set; }
    public bool Success { get; set; } = false;
    public string Message { get; set; } = "";
    public Guid? LoiId { get; set; }
    public Guid? CongViecId { get; set; }
    public Guid? ChiTietCongViecId { get; set; }
}
public class TraLoiTestRequest
{
    public Guid LoiId { get; set; }

    public string? NoiDungLoi { get; set; }

    public double? SoGioTest { get; set; }
}
public class PassTestRequest
{
    public Guid? LoiId { get; set; }

    public Guid? CongViecId { get; set; }
    public Guid? ChiTietCongViecId { get; set; }

    public string? TenCongViec { get; set; }
    public string? TenCongViecCon { get; set; }

    public string? TenGoi { get; set; }
    public string? MoTa { get; set; }
    public string? YeuCauTest { get; set; }

    public DateTime? NgayTest { get; set; }
    public DateTime? NgayDuyet { get; set; } = DateTime.Now;

    public double? SoGioTest { get; set; }
    public string? GhiChu { get; set; }
}
public class PostBaoCaoTestLoiDto
{
    public Guid? Id { get; set; }
    public Guid CongViecId { get; set; }
    public Guid? ChiTietCongViecId { get; set; }

    public string TenGoi { get; set; } = string.Empty;
    public string? MoTa { get; set; }

    public string? YeuCauTest { get; set; }
    public string? YeuCauFix { get; set; }

    public DateTime? NgayTest { get; set; }
    public double? SoGioTest { get; set; }

    public int? TrangThaiXuLyId { get; set; }
    public int? LoaiKetQuaId { get; set; }

    public Guid? NguoiKiemTraId { get; set; }

    public bool IsCoLoi { get; set; }
    public bool IsOT { get; set; }
    public string? LyDoOT { get; set; }

    public int? MucDoId { get; set; }
    public int? MucDoUuTienId { get; set; }
}