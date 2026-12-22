namespace MODELS.DANHMUC.QUANLYTAMUNG.Dtos
{
    public class MODELGetAllTamUngForCombobox
    {
        public Guid Id { get; set; }
        public double SoTienConLai { get; set; }
        public string NguoiYeuCau { get; set; } = null!;
        public DateTime NgayTao { get; set; }
    }
}
