namespace MODELS.DUAN.QUANLYDUAN_VATUTHIETBIPHANMEM_DOITUONGKIEMTRA.Requests
{
    public class POSTVatTuThietBiPhanMem_DoiTuongKiemTraRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public string DoiTuongKiemTra { get; set; } = null!;
    }
}
