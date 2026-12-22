using System;

namespace MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Requests
{
    public class POSTQuyetDinhDaoTaoBoiDuong_NhanSuRequest : BaseRequest
    {
        public Guid Id { get; set; }
        public Guid QuyetDinhId { get; set; }
        public Guid NhanSuId { get; set; }
    }
}
