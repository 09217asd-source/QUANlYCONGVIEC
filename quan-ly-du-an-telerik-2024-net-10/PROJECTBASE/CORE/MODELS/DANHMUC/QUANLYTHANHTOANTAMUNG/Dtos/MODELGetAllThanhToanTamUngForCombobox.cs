namespace MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Dtos
{
    public class MODELGetAllThanhToanTamUngForCombobox
    {
        public Guid Id { get; set; }
        public double SoTienConLai { get; set; }
        public string NguoiYeuCau { get; set; } = null!;
        public DateTime NgayTao { get; set; }
    }
}
