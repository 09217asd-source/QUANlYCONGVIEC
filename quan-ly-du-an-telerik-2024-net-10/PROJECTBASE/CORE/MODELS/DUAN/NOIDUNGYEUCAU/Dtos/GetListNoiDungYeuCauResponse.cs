using MODELS.BASE;

namespace MODELS.DUAN.NOIDUNGYEUCAU.Dtos
{
    public class GetListNoiDungYeuCauResponse : GetListPagingResponse
    {
        public int? Tong { get; set; }

        public int? HoanThanh { get; set; }

        public int? DaPulish { get; set; }

        public int? DaXuLy { get; set; }

        public int? DangThucHien { get; set; }

        public int? Loi { get; set; }
    }
}
