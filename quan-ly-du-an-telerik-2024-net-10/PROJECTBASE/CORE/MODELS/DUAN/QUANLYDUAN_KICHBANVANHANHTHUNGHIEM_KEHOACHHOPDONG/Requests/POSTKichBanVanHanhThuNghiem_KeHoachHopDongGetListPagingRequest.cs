namespace MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG.Requests
{
    public class POSTKichBanVanHanhThuNghiem_KeHoachHopDongGetListPagingRequest : GetListPagingRequest
    {
        public Guid DuAnId { get; set; } = Guid.Empty;
    }
}
