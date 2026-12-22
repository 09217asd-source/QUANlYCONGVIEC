namespace MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU.Requests
{
    public class POSTBaoCaoKiemThu_PhamViKiemThuGetListPagingRequest : GetListPagingRequest
    {
        public Guid DuAnId { get; set; } = Guid.Empty;
    }
}
