using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.TAICHINH.QUANLYTHU.Requests
{
    public class QuanLyThuDuyetRequest
    {
        public Guid? Id { get; set; }
        public bool? IsTrangThai { get; set; }
        public Guid? NguoiNhanId { get; set; }
        public bool IsGui { get; set; } = false;
        public string? NguoiDeNghi { get; set; }
        public string? LyDoTraVe { get; set; } = "";
    }
}
