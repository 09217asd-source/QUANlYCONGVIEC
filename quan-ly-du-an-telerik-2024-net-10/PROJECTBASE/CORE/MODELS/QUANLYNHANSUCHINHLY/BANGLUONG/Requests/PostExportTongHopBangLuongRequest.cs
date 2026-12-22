using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Requests
{
    public class PostExportTongHopBangLuongRequest
    {
        public PostBangLuongChinhLyRequest BangLuong { get; set; } = new PostBangLuongChinhLyRequest();
        public GetThongTinChamCongRequest BangCong { get; set; } = new GetThongTinChamCongRequest();
    }
}
