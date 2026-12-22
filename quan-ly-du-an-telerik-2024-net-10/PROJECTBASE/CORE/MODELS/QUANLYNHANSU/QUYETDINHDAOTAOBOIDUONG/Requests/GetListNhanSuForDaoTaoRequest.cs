using System;

namespace MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Requests
{
    public class GetListNhanSuForDaoTaoRequest : GetListPagingRequest
    {
        public Guid? DonViId { get; set; }
        public Guid? ChucDanhId { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? QuyetDinhDaoTaoBoiDuongId { get; set; }
        public bool? IsThoiVu { get; set; }
        public bool? IsDangVien { get; set; }
    }
}
