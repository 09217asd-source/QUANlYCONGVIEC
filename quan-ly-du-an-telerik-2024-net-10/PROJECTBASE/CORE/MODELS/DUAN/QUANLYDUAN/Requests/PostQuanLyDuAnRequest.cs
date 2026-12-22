using FluentValidation;
using MODELS.BASE;
using MODELS.DANHMUC.GIAIDOANDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_BAOCAOHOANTHANHHOPDONG.Requests;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD.Requests;
using MODELS.DUAN.QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHXAYDUNG.Requests;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM.Requests;
using MODELS.DUAN.QUANLYDUAN_VATTUTHIETBIPHANMEM.Requests;
using System.ComponentModel.DataAnnotations;

namespace MODELS.DUAN.QUANLYDUAN.Requests;

public class PostQuanLyDuAnRequest : BaseRequest
{
    public Guid Id { get; set; }
    public Guid? KeHoachMauId { get; set; }
    public Guid? iDonViId { get; set; }
    public Guid? iPhongBanId { get; set; }

    [Required(AllowEmptyStrings = false, ErrorMessage = "Mã dự án bắt buộc nhập")]
    public string? MaDuAn { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Tên dự án bắt buộc nhập")]

    public string? TenDuAn { get; set; }
    //[Required(AllowEmptyStrings = false, ErrorMessage = "Tên chủ đầu tư bắt đầu bắt buộc nhập")]
    public string? ChuDauTu { get; set; }
    public Guid? GiaiDoanId { get; set; }
    [Required(AllowEmptyStrings = false, ErrorMessage = "Thời gian bắt đầu bắt buộc nhập")]
    public DateTime? ThoiGianBatDau { get; set; }
    public DateTime? ThoiGianKetThuc { get; set; }

    public double TienDo { get; set; }

    public string? GhiChu { get; set; } = string.Empty;
    public int? LoaiDuAn { get; set; }
    public double? ChiPhiHoSo { get; set; }

    public double? ChiPhiTrienKhai { get; set; }

    public double? ChiPhiCode { get; set; }
    public List<Guid>? UserIds { get; set; }
    public double? QuyThoiGianThucHien { get; set; }

    // Mặc định là CEO
    public Guid? NguoiChuTriId { get; set; } = Guid.Parse(MODELS.COMMON.CommonConst.UserCEOId);

    public bool IsCanhBaoHetHan { get; set; }
    public string? CanCuPhapLy { get; set; }
    public string? SoHopDong { get; set; }
    public string? MucDichYeuCau { get; set; } = "<p data-list=\"1\" data-level=\"1\" style=\"margin-left:0.0000pt;text-indent:28.3500pt;tab-stops:left blank 21.3000pt left blank 42.5500pt ; \"><span style=\"font-family:'Times New Roman';font-weight:bold;font-size:14.0000pt; \">1.&nbsp;</span><strong><span style=\"font-family: 'Times New Roman'; font-size: 14pt;\">Mục đích</span></strong><strong></strong></p><p data-list=\"0\" data-level=\"1\" style=\"margin-left:0.0000pt;text-indent:28.3500pt;tab-stops:left blank 21.3000pt ; \"><span style=\"font-family:'Times New Roman';font-size:14.0000pt; \">-&nbsp;</span><span style=\"font-family:'Times New Roman';font-size:14.0000pt; \">Triển khai xây dựng hiệu quả gói thầu số 05: Xây dựng Hệ thống thông tin ngành Văn hóa, Thể thao và Du lịch</span><span style=\"font-family:'Times New Roman'; font-size:14.0000pt;\">. Dự án Hệ thống thông tin ngành Văn hóa, Thể thao và Du lịch</span><span style=\"font-family:'Times New Roman';font-size:14.0000pt; \">, đảm bảo sự phối hợp chặt chẽ, nhịp nhàng giữa các bên liên quan trong suốt quá trình triển khai xây dựng và sử dụng phần mềm.</span></p><p data-list=\"1\" data-level=\"1\" style=\"margin-left:0.0000pt;text-indent:28.3500pt;tab-stops:left blank 21.3000pt left blank 42.5500pt ; \"><span style=\"font-family:'Times New Roman';font-weight:bold;font-size:14.0000pt; \">2.&nbsp;</span><strong><span style=\"font-family: 'Times New Roman'; font-size: 14pt;\">Yêu cầu</span></strong><strong></strong></p><p data-list=\"0\" data-level=\"1\" style=\"margin-left:0.0000pt;text-indent:28.3500pt;tab-stops:left blank 21.3000pt left blank 35.4500pt left blank 56.7000pt ; \"><span style=\"font-family:'Times New Roman';font-size:14.0000pt; \">-&nbsp;</span><span style=\"font-family:'Times New Roman';font-size:14.0000pt; \">Việc tổ chức triển khai phải bảo đảm các nội dung theo kế hoạch và đúng đối tượng triển khai.</span></p><p data-list=\"0\" data-level=\"1\" style=\"margin-left:0.0000pt;text-indent:28.3500pt;tab-stops:left blank 14.2000pt left blank 21.3000pt left blank 35.4500pt left blank 56.7000pt ; \"><span style=\"font-family:'Times New Roman';font-size:14.0000pt; \">-&nbsp;</span><span style=\"font-family:'Times New Roman';font-size:14.0000pt; \">Sau khi hoàn thành gói thầu phải được đưa vào sử dụng có hiệu quả, các cán bộ, chuyên viên được tập huấn, hướng dẫn sử dụng cách thức vận hành sử dụng, thao tác thuần thục các hạng mục của gói thầu. </span><em><span style=\"font-family: 'Times New Roman'; font-size: 14pt;\">(Đính kèm phụ lục: Danh mục chức năng phần mềm)﻿</span></em><em></em></p><p style=\"text-align:center;\"><em><a href=\"https://pixabay.com\" target=\"_blank\"> </a> </em> </p>\r\n";
    public string? KienNghi { get; set; } = "<p class=\"15\" style=\"margin-left:0.0000pt;text-indent:28.3500pt;tab-stops:left blank 56.7000pt ;\"><span style=\"font-family: &quot;Times New Roman&quot;; font-size: 14pt;\">Kiến nghị Chủ đầu tư thông báo đến các phòng, ban, đơn vị trực thuộc đơn vị để hỗ trợ, tạo điều kiện thuận lợi cho nhà thầu triển khai cài đặt, vận hành gói thầu theo đúng tiến độ hợp đồng, sớm đưa vào sử dụng phục vụ công tác của đơn vị.</span><span style=\"font-family: &quot;Times New Roman&quot;; font-size: 14pt;\"><o:p></o:p></span></p><p style=\"text-align:center;\"><em><a href=\"https://pixabay.com\" target=\"_blank\"> </a> </em> </p> <em><span style=\"font-family: 'Times New Roman'; font-size: 14pt;\"></span></em><em></em>";
    public string? PhuLuc { get; set; }
    public string? TenPhanMem { get; set; }
    public string? PhienBan { get; set; }
    // Kế hoạch xây dựng
    public List<POSTKeHoachXayDungRequest>? KeHoachXayDung { get; set; } = new List<POSTKeHoachXayDungRequest>();
    public string KeHoachXayDungJSON { get; set; } = string.Empty;
    public List<MODELGiaiDoanDuAn> KeHoachXayDungView { get; set; } = new List<MODELGiaiDoanDuAn>();
    public List<Guid>? PhanCongNhanSu { get; set; } = new List<Guid>();
    public List<MODELCombobox> PhanCongNhanSuCombobox { get; set; } = new List<MODELCombobox>();

    // Điều kiện triển khai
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

    // Năng lực nhà thầu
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

    // Vật tư thiết bị phần mềm
    public string? VatTuThietBiPhanMemJSON { get; set; } = string.Empty;
    public POSTVatTuThietBiPhanMemRequest? VatTuThietBiPhanMem { get; set; } = new POSTVatTuThietBiPhanMemRequest();

    // CV Đề nghị triển khai kiểm thử
    public string? CvDeNghiTrienKhaiKiemThuJSON { get; set; } = string.Empty;
    public POSTCvDeNghiTrienKhaiKiemThuRequest? CvDeNghiTrienKhaiKiemThu { get; set; }

    // BB Kiểm nội bộ trước khi cài đặt
    public string? BBKiemPhanMemNoiBoJSON { get; set; } = string.Empty;
    public POSTBBKiemPhanMemNoiBoTruocKhiCaiDatRequest? BBKiemPhanMemNoiBo { get; set; }

    // Kế hoạch vận hành thử nghiệm
    public string? KeHoachVanHanhThuNghiemJSON { get; set; } = string.Empty;
    public POSTKeHoachVanHanhThuNghiemRequest? KeHoachVanHanhThuNghiem { get; set; }

    // Kịch bản vận hành thử nghiệm
    public string? KichBanVanHanhThuNghiemJSON { get; set; } = string.Empty;
    public POSTKichBanVanHanhThuNghiemRequest? KichBanVanHanhThuNghiem { get; set; }

    // Báo cáo kiểm thử
    public string? BaoCaoKiemThuJSON { get; set; } = string.Empty;
    public POSTQuanLyDuAn_BaoCaoKiemThuRequest? BaoCaoKiemThu { get; set; }

    // Biên bản nghiệm thu
    public string? BienBanNghiemThuJSON { get; set; } = string.Empty;
    public POSTQuanLyDuAn_BienBanNghiemThuRequest? BienBanNghiemThu { get; set; }

    // Biên bản nghiệm thu cài đặt
    public string? BienBanNghiemThuCaiDatJSON { get; set; } = string.Empty;
    public POSTQuanLyDuAn_BienBanNghiemThuCaiDatRequest? BienBanNghiemThuCaiDat { get; set; }

    // Kế hoạch triển khai tập huấn
    public string? KeHoachTrienKhaiTapHuanJSON { get; set; } = string.Empty;
    public POSTQuanLyDuAn_KeHoachTrienKhaiTapHuanRequest? KeHoachTrienKhaiTapHuan { get; set; }

    // Biên bản xác nhận hướng dẫn sử dụng
    public string? BienBanXacNhanHDSDJSON { get; set; } = string.Empty;
    public POSTQuanLyDuAn_BienBanXacNhanHDSDRequest? BienBanXacNhanHDSD { get; set; }

    // Biên bản bàn giao mã nguồn
    public string? BienBanBanGiaoMaNguonJSON { get; set; } = string.Empty;
    public POSTQuanLyDuAn_BienBanBanGiaoMaNguonRequest? BienBanBanGiaoMaNguon { get; set; }

    // Báo cáo hoàn thành hợp đồng
    public string? BaoCaoHoanThanhHopDongJSON { get; set; } = string.Empty;
    public POSTQuanLyDuAn_BaoCaoHoanThanhHopDongRequest? BaoCaoHoanThanhHopDong { get; set; }

    public string? PhanCongNhanSuThucHien { get; set; }
    public DateTime? NgayBatDau { get; set; }
    public DateTime? NgayBanGiao { get; set; }
    public string? HopDongSo { get; set; }
    public DateTime? KyNgay { get; set; }
    public Guid? GiaiDoanDuAnId { get; set; }
    public string? KhoKhanVuongMac { get; set; }

    //[Required(AllowEmptyStrings = false, ErrorMessage = "Chủ đầu tư không được để trống")]
    public Guid? ChuDauTuId { get; set; }
    public DateTime? BaoHanh_TuNgay { get; set; }

    public DateTime? BaoHanh_DenNgay { get; set; }

    public DateTime? HoanThanh_NgayNghiemThu { get; set; }
    public Guid? TinhThanhId { get; set; } = Guid.Empty;
    [Required(AllowEmptyStrings = false, ErrorMessage = "Loại hợp đồng không được để trống")]
    public Guid? LoaiHopDongId { get; set; } = Guid.Empty;



    public Guid? LoaiDuAnId { get; set; }
    /// <summary>Thêm dự án kèm quy trình chung theo loại hợp đồng</summary>
    public bool ApDungQuyTrinh { get; set; }
    public double? GiaTriHD { get; set; }

    public string? DonViKyHD { get; set; }
    public double? TongDuToan { get; set; }

    /// <summary>Không gửi (null) thì giữ nguyên, danh sách rỗng là xóa hết</summary>
    public List<PostChiPhiThucHienRequest>? ListChiPhiThucHien { get; set; }
    /// <summary>Các ô form có gửi: chỉ những ô này được ghi, ô khác giữ giá trị cũ. Không gửi thì ghi mọi ô</summary>
    public List<string>? TruongGui { get; set; }

    public int? TrangThaiDuAnId { get; set; }
}
public class PostQuanLyDuAnRequestValidator : AbstractValidator<PostQuanLyDuAnRequest>
{
    public PostQuanLyDuAnRequestValidator()
    {
        RuleFor(r => r.MaDuAn).NotEmpty().WithMessage("Mã dự án không được rỗng");
        RuleFor(r => r.TenDuAn).NotEmpty().WithMessage("Tên dự án không được rỗng");

        RuleFor(r => r).Custom((x, context) =>
        {
            var hasName = !string.IsNullOrWhiteSpace(x.ChuDauTu);
            var hasId = x.ChuDauTuId != null && x.ChuDauTuId != Guid.Empty;

            if (!hasName && !hasId)
            {
                context.AddFailure("ChuDauTu", "Chủ đầu tư không được để trống");
            }
        });
        RuleFor(r => r.QuyThoiGianThucHien).NotEmpty().WithMessage(" Quỹ thời gian thực hiện không được rỗng");
        RuleFor(r => r.NguoiChuTriId).NotEmpty().WithMessage("Người chủ trì không được để trống");
        RuleFor(x => x.ThoiGianKetThuc)
            .GreaterThanOrEqualTo(x => x.ThoiGianBatDau)
            .WithMessage("Thời gian kết thúc phải lớn hơn thời gian bắt đầu");
        RuleFor(r => r.ThoiGianBatDau)
           .Must(BeValidDateFormat).WithMessage("Thời gian bắt đầu không đúng định dạng");

        // Hoàn tất
        When(r => r.GiaiDoanId == Guid.Parse("DCE06D7E-5DD7-4823-B8CE-37AAE3163762"), () =>
        {
            RuleFor(r => r.HoanThanh_NgayNghiemThu)
                .Must(BeValidDateFormat).WithMessage("Ngày nghiệm thu không đúng định dạng")
                .NotEmpty().WithMessage("Ngày nghiệm thu không được rỗng");
        });

        // Bảo trì
        When(r => r.GiaiDoanId == Guid.Parse("D049905D-87C9-4A2F-9A18-5F3D2073153C"), () =>
        {
            RuleFor(r => r.BaoHanh_TuNgay)
                .Must(BeValidDateFormat).WithMessage("Thời gian bảo hành từ ngày không đúng định dạng")
                .NotEmpty().WithMessage("Thời gian bảo hành từ ngày không được rỗng");

            RuleFor(r => r.BaoHanh_DenNgay)
                .Must(BeValidDateFormat).WithMessage("Thời gian bảo hành đến ngày không đúng định dạng")
                .NotEmpty().WithMessage("Thời gian bảo hành đến ngày không được rỗng")
                .GreaterThanOrEqualTo(x => x.BaoHanh_TuNgay).WithMessage("Thời gian bảo hành kết thúc phải lớn hơn thời gian bảo hành bắt đầu");
        });

        // 15/12/2026 chủ dự án «cho lưu, chỉ nhắc»: dự án cũ chưa có trạng thái vẫn cập nhật được; thêm mới vẫn bắt buộc, dự án đã có trạng thái không được xoá trống (QUANLYDUANService.Update)
        RuleFor(r => r.TrangThaiDuAnId).NotNull().When(r => !r.IsEdit).WithMessage("Trạng thái dự án không được để trống");
    }
    private bool BeAValidTime(DateTime? time)
    {
        return time.HasValue;
    }
    private bool BeValidDateFormat(DateTime? time)
    {
        if (!time.HasValue)
            return false;

        // Định dạng ngày cần kiểm tra, bạn có thể thay đổi định dạng tùy ý (ví dụ "yyyy-MM-dd")
        var format = "dd/MM/yyyy";

        // Kiểm tra định dạng ngày bằng cách chuyển đổi thời gian thành chuỗi và so khớp với định dạng mong muốn
        return DateTime.TryParseExact(time.Value.ToString("dd/MM/yyyy"), format, null, System.Globalization.DateTimeStyles.None, out _);
    }
}

#region Bo sung
public class ProjectExtraRowModel
{
    public Guid RowId { get; set; }

    public string NoiDung { get; set; }

    public decimal TongHanMuc { get; set; }

    public decimal DaChi { get; set; }

    public decimal ConLai { get; set; }

    public string GhiChu { get; set; }

    public List<ProjectExtraPaymentModel> CacLanChi { get; set; }
        = new List<ProjectExtraPaymentModel>();
}

public class ProjectExtraPaymentModel
{
    public Guid PaymentId { get; set; }

    public DateTime NgayChi { get; set; }

    public string NoiDungChi { get; set; }

    public decimal SoTien { get; set; }

    public string NguoiNhan { get; set; }

    public string GhiChu { get; set; }

    public DateTime? NgayTao { get; set; }

    public string NguoiTao { get; set; }
}


public class ProjectExtraSaveRequest
{
    public Guid DuAnId { get; set; }
    public string TieuDe { get; set; }
    public string Key { get; set; }

    public List<ProjectExtraRowModel> Rows { get; set; } = new();
}
public class StoreResultModel
{
    public bool Success { get; set; }
    public string? Message { get; set; }
    public Guid? Id { get; set; }
}
public class ProjectExtraOpenRequest
{
    public Guid DuAnId { get; set; }
    public string Key { get; set; }
}
public class ProjectExtraViewModel
{
    public Guid DuAnId { get; set; }
}
public class ProjectExtraVerifyRequest
{
    public string Key { get; set; }
}
#endregion

/// <summary>Lấy dự án để sửa; Gon bỏ qua các biên bản, báo cáo mà màn sửa không dùng</summary>
public class GetDuAnSuaRequest : GetByIdRequest
{
    public bool Gon { get; set; }
}

/// <summary>Dữ liệu đang gắn với dự án sắp xóa</summary>
public class MODELKiemTraXoaDuAn
{
    public Guid Id { get; set; }
    public string Ten { get; set; } = "";
    public int ViecChuaXong { get; set; }
    public int PhieuChi { get; set; }
    public int PhieuThu { get; set; }
    public int HoSo { get; set; }
}
