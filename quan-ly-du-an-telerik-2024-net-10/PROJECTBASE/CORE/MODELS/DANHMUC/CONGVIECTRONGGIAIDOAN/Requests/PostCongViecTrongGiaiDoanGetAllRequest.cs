namespace MODELS.DANHMUC.CONGVIECTRONGGIAIDOAN.Requests;
public class PostCongViecTrongGiaiDoanGetAllRequest : GetAllRequest
{
    public Guid? GiaiDoanId { get; set; }
    public Guid? DuAnId { get; set; }

    public bool? IsSoHoaChinhLy { get; set; }

}
