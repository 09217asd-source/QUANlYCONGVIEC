namespace MODELS.DANHMUC.TAIKHOANCHUYEN.Dtos
{
    public class MODELTAIKHOANCHUYEN : MODELBase
    {
        public Guid Id { get; set; }
        public Guid NganHangId { get; set; }
        public string SoTaiKhoan { get; set; }
		public string ChuTaiKhoan { get; set; }
		public string? TenChiNhanh { get; set; }
    }
}