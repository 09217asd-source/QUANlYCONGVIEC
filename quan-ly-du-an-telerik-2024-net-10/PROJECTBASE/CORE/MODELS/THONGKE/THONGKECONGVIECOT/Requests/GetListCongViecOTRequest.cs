using System;

namespace MODELS.THONGKE.THONGKECONGVIECOT.Requests
{
    public class GetListCongViecOTRequest : GetListPagingRequest
    {
        public Guid? DonViId { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? NhanSuId { get; set; }
        public Guid? DuAnId { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
    }
}
