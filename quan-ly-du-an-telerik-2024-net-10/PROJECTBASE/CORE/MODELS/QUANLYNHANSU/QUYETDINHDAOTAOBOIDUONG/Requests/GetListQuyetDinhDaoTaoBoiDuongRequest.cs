using System;

namespace MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Requests
{
    public class GetListQuyetDinhDaoTaoBoiDuongRequest : GetListPagingRequest
    {
        public int? LoaiKhoaHocId { get; set; }
        public int? IsDangVien { get; set; }
    }
}
