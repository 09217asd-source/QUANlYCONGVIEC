using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests
{
    public class PostChamCongNhanSuDuAn_CongViecRequest: BaseRequest
    {
        public Guid Id { get; set; }
        public Guid? ChamCongId { get; set; }
        public Guid? CongViecId { get; set; }
        public string? CongViec { get; set; }
        public double? TGian { get; set; }
        public string? Loai { get; set; }
        [UIHint("TextArea")]
        public string? NoiDung { get; set; }
        [UIHint("Double")]
        public double? KLuong { get; set; }
        public double? OT_TGian { get; set; }
        public string? OT_Loai { get; set; }
        [UIHint("TextArea")]
        public string? OT_NoiDung { get; set; }
        [UIHint("Double")]
        public double? OT_KLuong { get; set; }

        public string? DinhMuc { get; set; }
        public double? DonVi { get; set; }
        public double? DonVi_GioCong { get; set; }
        [UIHint("Number")]
        public double? TienThuongThem { get; set; }
        public double? MucCong { get; set; }
    }
}
