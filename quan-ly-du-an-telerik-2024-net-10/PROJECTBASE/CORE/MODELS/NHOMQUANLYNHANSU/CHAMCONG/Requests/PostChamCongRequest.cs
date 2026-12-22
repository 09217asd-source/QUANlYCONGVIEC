using FluentValidation;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Requests;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests
{
    public class PostChamCongRequest : BaseRequest
    {
        public Guid Id { get; set; }

        /// <summary>
        /// Id nhân viên chấm công
        /// </summary>
        [Required(AllowEmptyStrings = false, ErrorMessage = "Nhân viên không được để trống")]
        public Guid NhanVienId { get; set; }

        /// <summary>
        /// Ngày chấm công
        /// </summary>
        [Required(AllowEmptyStrings = false, ErrorMessage = "Ngày tháng không được để trống")]
        public DateTime NgayThang { get; set; } = DateTime.Now;

        /// <summary>
        /// Id Ca làm việc
        /// </summary>
        [Required(AllowEmptyStrings = false, ErrorMessage = "Ca làm việc không được để trống")]
        public Guid CaLamViecId { get; set; }

        /// <summary>
        /// Giờ chấm công vào
        /// </summary>
        [Required(AllowEmptyStrings = false, ErrorMessage = "Giờ vào không được để trống")]
        public DateTime? GioVao { get; set; } = DateTime.Now;

        /// <summary>
        /// Giờ chấm công ra
        /// </summary>
        public DateTime? GioRa { get; set; }

        /// <summary>
        /// Vị trí chấm công: Vĩ độ (Latitude) (Sử dụng trong trường hợp checkin vị trí làm việc bằng điện thoại thông minh)
        /// </summary>
        public decimal? LAT { get; set; }

        /// <summary>
        /// Vị trí chấm công: Vĩ độ (Longitude) (Sử dụng trong trường hợp checkin vị trí làm việc bằng điện thoại thông minh)
        /// </summary>
        public decimal? LON { get; set; }

        /// <summary>
        /// Vị trí chấm công ra: Vĩ độ (Latitude)
        /// </summary>
        public decimal? LAT_RA { get; set; }

        /// <summary>
        /// Vị trí chấm công ra: Kinh độ (Longitude)
        /// </summary>
        public decimal? LON_RA { get; set; }

        /// <summary>
        /// Thông tin thêm
        /// </summary>
        public string? GhiChu { get; set; }

        #region ĐÍNH KÈM
        public string? TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem> ListTepDinhKem { get; set; } = new List<MODELTepDinhKem>();
        #endregion

        #region THÔNG TIN BỔ XUNG CHO QUẢN LÝ CHẤM CÔNG
        public string? MaNV { get; set; }
        public string? TenNhanVien { get; set; }
        public bool? NguoiTaoThongTin { get; set; } = false;
        #endregion
    }
    public class PostChamCongRequestValidator : AbstractValidator<PostChamCongRequest>
    {
        public PostChamCongRequestValidator()
        {

          
        }
    }
}
