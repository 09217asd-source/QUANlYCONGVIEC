using MODELS;
using MODELS.BASE;
using MODELS.QUANLYTAISAN.CHUYENGIAOTAISAN.Dtos;
using MODELS.QUANLYTAISAN.CHUYENGIAOTAISAN.Requests;
using MODELS.QUANLYTAISAN.THONGTINTAISAN.Dtos;
using MODELS.QUANLYTAISAN.THONGTINTAISAN.Requests;

namespace REPONSITORY.QUANLYTAISAN
{
    public interface IThongTinTaiSanService
    {
        BaseResponse<GetListPagingResponse> GetList(PostThongTinTaiSanGetListPagingRequest request);
        BaseResponse<MODELThongTinTaiSan> GetById(GetByIdRequest request);
        BaseResponse<PostThongTinTaiSanRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELThongTinTaiSan> Insert(PostThongTinTaiSanRequest request);
        BaseResponse<MODELThongTinTaiSan> Update(PostThongTinTaiSanRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
        BaseResponse<string> UpdateAllBarcode();

        // GIÁ TRỊ, KHẤU HAO, VÒNG ĐỜI
        BaseResponse<List<MODELGiaTriTaiSan>> GiaTri();
        BaseResponse<MODELHoSoVongDoi> VongDoi(GetByIdRequest request);

        // VỊ TRÍ TÀI SẢN: bản đồ, sơ đồ tư duy, nhắc người quản lý cập nhật
        BaseResponse<List<MODELViTriTaiSan>> ViTri(bool chiCuaToi);
        BaseResponse<List<MODELLichSuViTriTaiSan>> LichSuViTri(GetByIdRequest request);
        BaseResponse<string> LuuViTri(LuuViTriTaiSanRequest request, bool chiCuaToi);
        BaseResponse<int> NhacViTri(NhacViTriTaiSanRequest request);

        // TÀI SẢN ĐANG QUẢN LÝ
        BaseResponse<string> XacNhanTaiSan(POSTXacNhanThongTinTaiSanRequest request);
        BaseResponse<GetListPagingResponse> GetListTaiSanDangQuanLy(PostThongTinTaiSanGetListPagingRequest request);
        BaseResponse<List<MODELCombobox>> GetAllTaiSanDangQuanLyForCombobox();

        // CHUYỂN GIAO TÀI SẢN
        BaseResponse<string> ChuyenGiaoTaiSan(POSTChuyenGiaoTaiSanRequest request);
        BaseResponse<GetListPagingResponse> GetListChuyenGiao(POSTChuyenGiaoTaiSanGetListPagingRequest request);
        BaseResponse<MODELChuyenGiaoTaiSan> UpdateChuyenGiao(POSTUpdateChuyenGiaoTaiSanRequest request);
    }
}
