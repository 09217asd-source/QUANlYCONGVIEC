namespace MODELS.THONGKE.HOME.Dtos
{
    public class MODELKPICard
    {
        public string Title { get; set; } = null!;
        public double Value { get; set; }
        public string DonVi { get; set; } = null!;
        // 0: Tăng hoặc bằng; 1: Giam
        public int TrangThai { get; set; }
        public double TyLe { get; set; } = 0;
    }
}
