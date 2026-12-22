using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU.Dtos;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU
{
    public interface IBAOCAOKIEMTHU_PHAMVIKIEMTHUService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTBaoCaoKiemThu_PhamViKiemThuGetListPagingRequest request);
        BaseResponse<MODELBaoCaoKiemThu_PhamViKiemThu> Insert(POSTBaoCaoKiemThu_PhamViKiemThuRequest request);
        BaseResponse<MODELBaoCaoKiemThu_PhamViKiemThu> Update(POSTBaoCaoKiemThu_PhamViKiemThuRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
