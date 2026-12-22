using MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Requests;

namespace MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Dtos
{
    public class MODELTongHopKhenThuongKyLuat
    {
        public PostKhenThuongKyLuatRequest POST { get; set; } = new PostKhenThuongKyLuatRequest();
        public bool IsView { get; set; } = false;
    }
}
