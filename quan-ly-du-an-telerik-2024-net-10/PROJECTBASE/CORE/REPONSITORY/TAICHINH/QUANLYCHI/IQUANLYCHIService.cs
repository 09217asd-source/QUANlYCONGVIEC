using MODELS;
using MODELS.BASE;
using MODELS.TAICHINH.QUANLYCHI.Dtos;
using MODELS.TAICHINH.QUANLYCHI.Requests;

namespace REPONSITORY.TAICHINH.QUANLYCHI
{
    public interface IQUANLYCHIService
    {
        BaseResponse<MODELQuanLyChiGetListPagingResponse> GetList(PostQuanLyChiGetListPaging request);
        BaseResponse<MODELQuanLyChi> GetById(GetByIdRequest request);
        BaseResponse<PostQuanLyChiRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELQuanLyChi> Insert(PostQuanLyChiRequest request);
        BaseResponse<MODELQuanLyChi> Update(PostQuanLyChiRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
        BaseResponse<string> GuiThongTin(QuanLyChiDuyetRequest request);
        BaseResponse<string> Duyet(DeleteListRequest request);

        BaseResponse<GetListPagingResponse> GetListChiTiet(PostQuanLyChiChiTietGetListRequest request);
        BaseResponse<MODELQuanLyChiChiTiet> InsertChiTiet(PostQuanLyChiChiTietRequest request);
        BaseResponse<MODELQuanLyChiChiTiet> UpdateChiTiet(PostQuanLyChiChiTietRequest request);
        BaseResponse<string> DeleteListChiTiet(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllComboboxNguonChi(GetAllRequest request);
        BaseResponse<List<MODELCanhBaoTheoDoi>> GetCanhBaoTheoDoi(Func<string, bool> duocXem);
        BaseResponse<MODELBaoCaoLoiNhuan> BaoCaoLoiNhuan(BaoCaoLoiNhuanRequest request);
        BaseResponse<MODELNganSachDuAn> NganSachDuAn(GetByIdRequest request);
        BaseResponse<MODELBaoCaoThongMinh> BaoCaoThongMinh(Func<string, bool> duocXem, bool xemLoiNhuan);
        BaseResponse<MODELSoKeToan> SoKeToan(BaoCaoLoiNhuanRequest request, IReadOnlyList<MODELS.QUANLYNHANSU.PAYROLL.Dtos.KeToanLuongModel>? luong = null);
        BaseResponse<List<MODELKhachHang>> KhachHang(bool xemLoiNhuan);
        BaseResponse<MODELPhuongAnTongHop> PhuongAnHopDong(Guid? duAnId, bool xemThucTe);
        BaseResponse<MODELChiPhiTongHop> ChiPhiCacDuAn();
        BaseResponse<List<MODELChiPhiCongKhai>> ChiPhiCongKhai(Guid? duAnId);
        BaseResponse<MODELChiPhiDuAn> ChiPhiDuAn(Guid duAnId, bool xemLuong);
        BaseResponse<MODELCauHinhHopDong> CauHinhHopDong(Guid? duAnId);
        BaseResponse<string> LuuCauHinh(LuuCauHinhRequest request);
        BaseResponse<List<MODELTrangSo>> SoTheoDoi(DateTime? tuNgay, DateTime? denNgay, Func<string, bool> duocXem, bool xemLoiNhuan, bool xemLuong);
        BaseResponse<MODELSucKhoe> SucKhoe(Func<string, bool> duocXem, bool xemLoiNhuan, IReadOnlyList<MODELS.QUANLYNHANSU.PAYROLL.Dtos.DanhGiaHieuSuatModel>? hieuSuat);
        void BoNhoLoiNhuan();
    }
}
