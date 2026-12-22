namespace MODELS.DUAN.QUANLYDUAN.Requests;

public class PostGioCongDuAnRequest : BaseRequest
{
    public Guid? Id { get; set; }

    public Guid? iDonViId { get; set; }
    public Guid? iPhongBanId { get; set; }

    public DateTime? ThoiGianBatDau { get; set; }
    public DateTime? ThoiGianKetThuc { get; set; }


}
