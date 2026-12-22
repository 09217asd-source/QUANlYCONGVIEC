using FluentValidation;
using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;

namespace MODELS.LIENTHONG.Requests
{
    public class PostDataTramCanRequest : BaseRequest
    {
        /// <summary>
        /// 1: Cân bì (đầu nguồn)
        /// 2: Cân tổng (đầu nguồn)
        /// 3: Cân tổng (cuối nguồn)
        /// 4: Cân bì (cuối nguồn)
        /// </summary>
        public int LienThong_TrangThaiId { get; set; } = 1;

        /// <summary>
        /// Thac tác ghép bì ở cuối nguồn
        /// </summary>
        public bool IsGhepBi { get; set; } = false;

        public Guid? PhieuId { get; set; }
        
        [JsonPropertyName("TruckPlateName")]
        public string? BienSoXe { get; set; }

        [JsonPropertyName("TruckCard")]
        public string? MaTheTu { get; set; }

        [JsonPropertyName("WeightStationName")]
        public string? MaTramCan { get; set; }

        /// <summary>
        /// Nhập khối lượng theo kg
        /// </summary>
        [JsonPropertyName("TareWeight")]
        public double? KhoiLuongBi { get; set; } = 0;

        /// <summary>
        /// Nhập khối lượng theo kg
        /// </summary>
        [JsonPropertyName("GrossWeight")]
        public double? KhoiLuongTong { get; set; } = 0;

        /// <summary>
        /// Nhập khối lượng theo kg
        /// </summary>
        [JsonPropertyName("NetWeight")]
        public double? KhoiLuongThan { get; set; } = 0;

        /// <summary>
        /// Mã điểm đổ tải
        /// </summary>
        [JsonPropertyName("ImportGoodsPlaceName")]
        public string? MaDiemDoTai { get; set; }

        /// <summary>
        /// Mã điểm giữa
        /// </summary>
        public string? MaDiemGiua { get; set; }

        /// <summary>
        /// Mã loại than
        /// </summary>
        [JsonPropertyName("GoodsTypeName")]
        public string? MaLoaiThan { get; set; }

        /// <summary>
        /// Chất lượng than
        /// </summary>
        public string? ChatLuongThan { get; set; }

        /// <summary>
        /// Số phiếu
        /// </summary>
        public string? SoPhieu { get; set; }

        /// <summary>
        /// Ngày lập phiếu
        /// </summary>
        public DateTime? NgayLapPhieu { get; set; } = DateTime.Now;

        /// <summary>
        /// Số thông báo giao than
        /// </summary>
        [JsonPropertyName("ImportBillWeighingNumber")]
        public string? ThongBaoGiaoThanSo { get; set; }

        /// <summary>
        /// Số lệnh xuất
        /// </summary>
        [JsonPropertyName("ExportBillWeighingNumber")]
        public string? SoLenhXuat { get; set; }

        /// <summary>
        /// Ngày ra thông báo giao than
        /// </summary>
        public DateTime? NgayRaThongBao { get; set; } = DateTime.Now;

        [JsonPropertyName("ExportCompanyName")]
        public string? MaNguonThan { get; set; }

        /// <summary>
        /// Số thẻ nhân sự lái xe
        /// </summary>
        public string? SoTheLaiXe { get; set; }

        /// <summary>
        /// Họ tên lái xe
        /// </summary>
        public string? HoTenLaiXe { get; set; }

        /// <summary>
        /// Ngày sinh của người lái
        /// </summary>
        public DateTime? NgaySinhLaiXe { get; set; }

        [JsonPropertyName("TransportOrganization")]
        public string? MaDonViVanTai { get; set; }

        /// <summary>
        /// Tên viết tắt của kho giao
        /// </summary>
        [JsonPropertyName("ExportDepotPlaceName")]
        public string? TenVietTatKhoGiao { get; set; }

        /// <summary>
        /// Tên viết tắt của kho nhận
        /// </summary>
        [JsonPropertyName("ImportDepotPlaceName")]
        public string? TenVietTatKhoNhan { get; set; }

        /// <summary>
        /// Mã điểm chất tải
        /// </summary>
        [JsonPropertyName("ExportGoodsPlaceName")]
        public string? MaChatTai { get; set; }

        /// <summary>
        /// Thời điểm qua cân
        /// </summary>
        [JsonPropertyName("WeightDt")]
        public DateTime? ThoiDiemQuaCan { get; set; } = DateTime.Now;

        ///// <summary>
        ///// Đầu nguồn
        ///// </summary>
        //public bool IsExport { get; set; } = true;

        #region BỔ SUNG ĐẦU VÀO LIÊN THÔNG
        public string PkidIndex { get; set; } = string.Empty;
        public int? TruckId { get; set; }
        public int? GoodsTypeId { get; set; }
        /// <summary>
        /// Thời gian cân bì
        /// </summary>
        public DateTime? TareWeightDt { get; set; }

        /// <summary>
        /// Thời gian cân tổng
        /// </summary>
        public DateTime? GrossWeightDt { get; set; }
        public int? ImportGoodsPlaceId { get; set; }
        public long? Pkid { get; set; }
        public int? OrganizationId { get; set; }
        public string OrganizationName { get; set; } = string.Empty;
        public int? WeighingTypeId { get; set; }
        /// <summary>
        /// Loại hình cân
        /// </summary>
        public string WeighingTypeName { get; set; } = string.Empty;
        public int? WeighingPurposeId { get; set; }
        /// <summary>
        /// Mục đích cân
        /// </summary>
        public string WeighingPurposeName { get; set; } = string.Empty;
        public int? ExportGoodsPlaceId { get; set; }
        public int? ExportDepotPlaceId { get; set; }
        public int? ExportOrganizationId { get; set; }
        /// <summary>
        /// Đơn vị giao
        /// </summary>
        public string ExportOrganizationName { get; set; } = string.Empty;
        public int? ExportCompanyId { get; set; }
        public int? ImportDepotPlaceId { get; set; }
        public int? ImportOrganizationId { get; set; }
        /// <summary>
        /// Đơn vị nhận
        /// </summary>
        public string ImportOrganizationName { get; set; } = string.Empty;
        public int? ImportCompanyId { get; set; }
        /// <summary>
        /// Công ty nhận
        /// </summary>
        public string ImportCompanyName { get; set; } = string.Empty;
        public int? GrossOperatorId { get; set; }
        /// <summary>
        /// Tên người vận hành cân tổng
        /// </summary>
        public string GrossOperatorName { get; set; } = string.Empty;
        public int? TareOperatorId { get; set; }
        /// <summary>
        /// Tên người vận hành cân bì
        /// </summary>
        public string TareOperatorName { get; set; } = string.Empty;
        public int? WeightStationId { get; set; }
        public int? VehicleId { get; set; }
        public string VehicleName { get; set; } = string.Empty;
        public int? BargeId { get; set; }
        /// <summary>
        /// tên Sà lan lệnh xuất
        /// </summary>
        public string BargeName { get; set; } = string.Empty;
        public int? ComsumptionId { get; set; }
        /// <summary>
        /// Tên hộ tiêu thụ
        /// </summary>
        public string ComsumptionName { get; set; } = string.Empty;
        /// <summary>
        /// Số duy nhất của phiếu cân
        /// </summary>
        public string BillWeighingIndex { get; set; } = string.Empty;
        public DateTime? WeightDay { get; set; }
        public int? ShiftId { get; set; }
        /// <summary>
        /// Tên ca
        /// </summary>
        public string ShiftName { get; set; } = string.Empty;
        public int? BillNumberId { get; set; }
        public string WeighingType { get; set; } = string.Empty;
        /// <summary>
        /// Khối lượng hao hụt
        /// </summary>
        public double? AmountOfLossWeight { get; set; }
        public double? RouteLength { get; set; }
        public string RouteLevelName { get; set; } = string.Empty;
        public string RouteTypeName { get; set; } = string.Empty;
        public double? TanPerKm { get; set; }
        public double? TanXKm { get; set; }
        public int? DefineRouteWayPkid { get; set; }
        /// <summary>
        /// Tên lệnh cân
        /// </summary>
        public string BillWeightNumber { get; set; } = string.Empty;
        public Guid? ItemCategoryId { get; set; }
        public string ItemCategoryName { get; set; } = string.Empty;
        public string RouteCode { get; set; } = string.Empty;
        public string RouteName { get; set; } = string.Empty;
        public Guid? RouteLevelId { get; set; }
        public Guid? RouteTypeId { get; set; }
        public Guid? RouteId { get; set; }
        #endregion
    }
    public class PostDataTramCanRequestValidator : AbstractValidator<PostDataTramCanRequest>
    {
        public PostDataTramCanRequestValidator()
        {
            RuleFor(r => r.BienSoXe).NotNull().WithMessage("Biển số xe không được rỗng");
            //RuleFor(r => r.MaTramCan).NotNull().WithMessage("Mã trạm cân không được rỗng");
        }
    }
}
