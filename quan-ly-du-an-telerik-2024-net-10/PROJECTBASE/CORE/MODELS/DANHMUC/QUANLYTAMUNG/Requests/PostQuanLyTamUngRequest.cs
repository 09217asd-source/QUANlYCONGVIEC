using FluentValidation;
using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DANHMUC.QUANLYTAMUNG.Requests
{
    public class PostQuanLyTamUngRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public string? LyDo { get; set; }
        public Double? SoTienTamUng { get; set; }
        public string? SoTienTamUng_Chu { get; set; }
        public List<Guid>? ThanhPhanDiCongTacIds { get; set; }
        public List<PostTamUngChiTietRequests>? listTamUngChiTiet { get; set; }
        //them IsDuyet
        public bool IsDuyet { get; set; } = false;
        public string? SoTamUng { get; set; } = DateTime.Now.ToString("HHmmssddMMyyyy");
        public DateTime? NgayTamUng { get; set; }
        public string? GhiChu { get; set; }
        public Guid? TongGiamDocId { get; set; }
        public Guid? TruongPhongId { get; set; }
        public Guid? NguoiDuyetId { get; set; }
        public string? BoPhan { get; set; }
        public string? NguoiYeuCau { get; set; }
        public int? ChucVuNguoiDuyet { get; set; }
        public bool DaDuyet { get; set; } = false;
        public Guid? KeToanId { get; set; }
        public bool IsTaiKhoanKeToan { get; set; } = false;
        public int TrangThaiChiId { get; set; } = 0;
        public bool? XacNhanNguoiTao { get; set; } = false;
        public string? FolderTemp { get; set; }
        public string? TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }

        public bool IsTepDinhKem { get; set; } = false;
        public Guid? NguoiXacNhanId { get; set; }
        public bool? IsTrangThai { get; set; } = false;
        #region LOGIC MỚI
        public bool? IsNguoiNhan { get; set; } = false;
        public bool? DaGui { get; set; } = false;
        public string? NguoiXacNhan { get; set; }
        public bool? ThongBaoGui { get; set; }
        public string? nguoinhantext { get; set; }
        public string? LyDoTraVe { get; set; } = "";
        public string? LyDoTraVeText { get; set; } = "";

        public bool? ChuaDuyet { get; set; } = false;
        public bool? IsGui { get; set; } = false;
        public string? Message { get; set; } = "";
        #endregion

        // Lấy ra người gửi cho mình
        public Guid? NguoiGuiId { get; set; }

        // Trưởng phòng, Kế toán và CEO
        public bool IsNguoiDuyet { get; set; } = false;

        /// <summary>
        /// Trưởng phòng, Kế toán và CEO gửi đơn về cho 1 người đã có trong lịch sử thì được xem là trả về
        /// </summary>
        public bool IsTraVe { get; set; } = false;
        [Required(AllowEmptyStrings = false, ErrorMessage = "Dự án không được để trống")]
        public Guid DuAnId { get; set; }
        public Guid? NguoiYeuCauId { get; set; }
        public bool IsView { get; set; } = false;
        public int Level { get; set; }
        public bool IsQuyTrinhTuDong { get; set; } = false;

        public bool? IsTruongPhongDuyet { get; set; } = false;

        public bool? IsCEODuyet { get; set; } = false;

        public bool? IsKeToanDuyet { get; set; } = false;

        public bool IsTamUngLuong { get; set; } = false;
    }
    public class PostQuanLyTamUngRequestValidator : AbstractValidator<PostQuanLyTamUngRequest>
    {
        public PostQuanLyTamUngRequestValidator()
        {

            RuleFor(r => r.LyDo).NotEmpty().WithMessage("Vui lòng nhập lý do");

            When(r => !r.IsTamUngLuong, () =>
            {
                RuleFor(r => r.ThanhPhanDiCongTacIds).NotEmpty().WithMessage("Vui lòng chọn thành phần đi công tác");
            });

            When(r => r.IsTraVe, () =>
            {
                RuleFor(r => r.LyDoTraVe).NotEmpty().WithMessage("Vui lòng nhập lý do trả về");
            });
            RuleFor(r => r.DuAnId).NotEmpty().WithMessage("Dự án không được để trống");
        }
    }
}
