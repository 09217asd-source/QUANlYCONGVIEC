namespace MODELS.DUAN.QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA.Requests
{
    public class POSTNangLucNhaThau_DoiTuongKiemTraRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public string DoiTuongKiemTra { get; set; } = null!;
    }
}
