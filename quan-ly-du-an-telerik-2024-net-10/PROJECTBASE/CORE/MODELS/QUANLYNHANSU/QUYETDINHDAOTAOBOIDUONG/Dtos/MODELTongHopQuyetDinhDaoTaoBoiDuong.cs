using MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Requests;

namespace MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Dtos
{
    public class MODELTongHopQuyetDinhDaoTaoBoiDuong
    {
        public bool? IsView { get; set; } = false;
        public POSTQuyetDinhDaoTaoBoiDuongRequest POST { get; set; } = new POSTQuyetDinhDaoTaoBoiDuongRequest();
        public MODELQuyetDinhDaoTaoBoiDuong MODEL { get; set; } = new MODELQuyetDinhDaoTaoBoiDuong();
    }
}
