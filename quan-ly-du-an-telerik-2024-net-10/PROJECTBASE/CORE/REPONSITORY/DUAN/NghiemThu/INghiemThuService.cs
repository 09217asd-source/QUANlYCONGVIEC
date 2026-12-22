using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DUAN.NghiemThu.Requests;
using System.Collections.Generic;
using MODELS;
namespace REPONSITORY.DUAN.NghiemThu
{
    // QLDA Phase 3 - CRUD nghiệm thu khối lượng (+chi tiết). Mọi thực thể gắn DuAnId.
    public interface INghiemThuService
    {
        BaseResponse<List<DUAN_QUANLYDUAN_NGHIEMTHU_KL>> GetListNghiemThu(GetNghiemThuByParentRequest request);
        BaseResponse<DUAN_QUANLYDUAN_NGHIEMTHU_KL> SaveNghiemThu(NghiemThuRequest request);
        BaseResponse<string> DeleteNghiemThu(DeleteNghiemThuRequest request);

        BaseResponse<List<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET>> GetListChiTiet(GetNghiemThuByParentRequest request);
        BaseResponse<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET> SaveChiTiet(NghiemThuChiTietRequest request);
        BaseResponse<string> DeleteChiTiet(DeleteNghiemThuRequest request);
    }
}
