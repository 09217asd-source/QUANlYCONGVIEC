namespace MODELS.QUANLYNHANSU.NGHIPHEP.Dtos
{
    public class MODELNghiPhepGetListPaging : MODELNghiPhep
    {
        public string NguoiLamDon { get; set; }
        public string TrangThaiDuyet { get; set; }
        public string LoaiPhep { get; set; }
        public string ThoiGian
        {
            get
            {
                return TuNgay == DenNgay
                        ? TuNgay.ToString("dd/MM/yyyy")
                        : TuNgay.ToString("dd/MM/yyyy") + " - " + DenNgay.ToString("dd/MM/yyyy");
            }
        }
    }
}
