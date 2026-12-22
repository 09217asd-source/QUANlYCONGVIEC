using MODELS.BASE;
using System;

namespace MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Requests
{
    public class GetListKhenThuongKyLuatRequest : GetListPagingRequest
    {
        public int? LoaiQuyetDinhId { get; set; }
        public Guid? NhanSuId { get; set; }
    }
}
