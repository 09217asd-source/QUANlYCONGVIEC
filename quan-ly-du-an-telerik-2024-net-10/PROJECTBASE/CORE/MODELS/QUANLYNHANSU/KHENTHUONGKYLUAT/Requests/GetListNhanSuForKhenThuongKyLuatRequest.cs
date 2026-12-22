using MODELS.BASE;
using System;

namespace MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Requests
{
    public class GetListNhanSuForKhenThuongKyLuatRequest : GetListPagingRequest
    {
        public Guid? QuyetDinhKhenThuongId { get; set; }
        public Guid? DonViId { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? ChucDanhId { get; set; }
    }
}
