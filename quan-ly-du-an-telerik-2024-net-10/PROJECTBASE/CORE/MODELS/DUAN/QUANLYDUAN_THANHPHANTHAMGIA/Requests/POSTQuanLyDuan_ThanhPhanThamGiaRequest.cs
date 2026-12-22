namespace MODELS.DUAN.QUANLYDUAN_THANHPHANTHAMGIA.Requests
{
    public class POSTQuanLyDuan_ThanhPhanThamGiaRequest : BaseRequest
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public int DaiDienDonViId { get; set; }

        public string TenDonVi { get; set; } = null!;

        /// <summary>
        /// 0: Ông, 1: Bà
        /// </summary>
        public int CachGoi { get; set; }

        public string HoVaTen { get; set; } = null!;

        public string ChucVu { get; set; } = null!;

        public int SapXep { get; set; }
    }
}
