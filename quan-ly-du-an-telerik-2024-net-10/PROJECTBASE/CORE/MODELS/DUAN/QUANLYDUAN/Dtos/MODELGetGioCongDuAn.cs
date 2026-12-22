namespace MODELS.DUAN.QUANLYDUAN.Dtos;
/// <summary>
/// /Models để thống kê giờ công theo phân loại vị trí việc làm --hieuhh
/// </summary>
public class MODELGetGioCongDuAn
{
    public Guid? Id { get; set; }
    public Guid? LoaiCongViecId { get; set; }
    public Guid? NguoiChuTriId { get; set; }
    public double? SoGioCong { get; set; }
}
