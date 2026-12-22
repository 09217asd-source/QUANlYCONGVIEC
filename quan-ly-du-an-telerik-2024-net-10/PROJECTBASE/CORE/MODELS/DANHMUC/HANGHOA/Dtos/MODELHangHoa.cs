namespace MODELS.DANHMUC.HANGHOA.Dtos
{
    public class MODELHangHoa : MODELBase
    {
        public Guid Id { get; set; }
        public string? Ma { get; set; }
        public string? TenGoi { get; set; }
        public string? DonViTinh { get; set; }
        public double? DonGiaBan { get; set; }

        public Guid? LoaiHangHoaId { get; set; }
        public Guid? NhaCungCapId { get; set; }
        public Guid? HangSanXuatId { get; set; }
        public int? NuocSanXuatId { get; set; }
        public Guid? DonViId { get; set; }
        public string? MaHangKhoa { get; set; }
        public string? CauHinh { get; set; }
        public string? DonVi { get; set; }
    }
}
