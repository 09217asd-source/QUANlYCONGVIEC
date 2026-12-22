using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.Requests
{
    public class PostListDataChinhLyRequest
    {
        public List<PostNhanSuDuAnRequest> ListDataNhanSuChinhLys { get; set; } = new List<PostNhanSuDuAnRequest>();
        public List<PostNhanSuDuAn_CongViecRequest> ListDataNhanSuChinhLy_CongViecs { get; set; } = new List<PostNhanSuDuAn_CongViecRequest>();
        public List<Guid> ListDataNoiLamViecId { get; set; } = new List<Guid>();
        public string ListDataNhanSuChinhLy_CongViecStr { get; set; } = string.Empty;
    }
}
