namespace MODELS.QUANLYBANHANG.XUATNHAPTONKHO.Dtos
{
    public class MODELXuatNhapTonKho
    {
        public int STT { get; set; }
        public string HangHoa_TenGoi { get; set; } = null!;
        public string HangHoa_MaHang { get; set; } = null!;
        public string HangHoa_DonViTinh { get; set; } = null!;
        public int TonDauKy_SL { get; set; }
        public double TonDauKy_DGT { get; set; }
        public int NhapTrongKy_SL { get; set; }
        public double NhapTrongKy_DGN { get; set; }
        public int XuatTrongKy_SL { get; set; }
        public double XuatTrongKy_DGX { get; set; }
        public int TonKho_SL { get; set; }
        public double TonKho_DGT { get; set; }
        public double ThanhTienTon { get; set; }
    }
}
