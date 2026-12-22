using MODELS;
using MODELS.BASE;
using MODELS.TAICHINH.QUANLYTHU.Dtos;
using MODELS.TAICHINH.QUANLYTHU.Requests;

namespace REPONSITORY.TAICHINH.QUANLYTHU;

public interface IQUANLYTHUService
{
    BaseResponse<MODELQuanLyThuGetListPagingResponse> GetList(PostQuanLyThuGetListPaging request);
    BaseResponse<MODELQuanLyThu> GetById(GetByIdRequest request);
    BaseResponse<PostQuanLyThuRequest> GetByPost(GetByIdRequest request);
    BaseResponse<MODELQuanLyThu> Insert(PostQuanLyThuRequest request);
    BaseResponse<MODELQuanLyThu> Update(PostQuanLyThuRequest request);
    BaseResponse<string> Delete(DeleteRequest request);
    BaseResponse<string> DeleteList(DeleteListRequest request);
    BaseResponse<string> GuiThongTin(QuanLyThuDuyetRequest request);
    BaseResponse<string> Duyet(DeleteListRequest request);
    BaseResponse<string> BoDuyet(DeleteListRequest request);
    BaseResponse<string> GuiDuyet(DeleteListRequest request);
    BaseResponse<List<MODELHopDongThu>> TimHopDong(string? tuKhoa);
    BaseResponse<MODELSoDuTaiKhoan> SoDuTaiKhoan(SoDuTaiKhoanRequest request);
    BaseResponse<MODELThongKeThuDuAn> GetThongKeThuDuAn(GetThongKeThuDuAnRequest request);

    BaseResponse<GetListPagingResponse> GetListChiTiet(PostQuanLyThuChiTietGetListRequest request);
    BaseResponse<MODELQuanLyThuChiTiet> InsertChiTiet(PostQuanLyThuChiTietRequest request);
    BaseResponse<MODELQuanLyThuChiTiet> UpdateChiTiet(PostQuanLyThuChiTietRequest request);
    BaseResponse<string> DeleteListChiTiet(DeleteListRequest request);
}