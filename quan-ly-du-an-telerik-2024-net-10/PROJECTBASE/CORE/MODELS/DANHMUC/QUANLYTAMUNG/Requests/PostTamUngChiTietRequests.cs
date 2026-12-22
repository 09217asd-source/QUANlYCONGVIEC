using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYTAMUNG.Requests
{
    public class PostTamUngChiTietRequests:BaseRequest
    {
        public Guid Id { get; set; }
        public Guid? QuanLyTamUngId { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn vị tính bắt buộc nhập")]
        public string? DonViTinh {  get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Số lượng bắt buộc nhập")]
        public int? SoLuong { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Đơn giá bắt buộc nhập")]
        public double? DonGia { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Thành tiền bắt buộc nhập")]
        public double? ThanhTien {  get; set; }
        public string? GhiChu { get; set; }
        [Required(AllowEmptyStrings = false, ErrorMessage = "Nội dung bắt buộc nhập")]
        public string?NoiDung { get; set; }

    }
}
