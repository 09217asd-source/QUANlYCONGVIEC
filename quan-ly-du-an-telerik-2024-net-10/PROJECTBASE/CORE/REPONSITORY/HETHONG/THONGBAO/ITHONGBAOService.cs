using MODELS;
using MODELS.BASE;
using MODELS.HETHONG.HETHONGTHONGBAO.Dtos;
using MODELS.HETHONG.HETHONGTHONGBAO.Requests;

namespace REPONSITORY.HETHONG.THONGBAO
{
    public interface ITHONGBAOService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELThongBao> GetById(GetByIdRequest request);
        BaseResponse<PostThongBaoRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELThongBao> Insert(PostThongBaoRequest request);
        BaseResponse<MODELThongBao> Update(PostThongBaoRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
        BaseResponse<int> SoLuongThongBaoNguoiDung();
        BaseResponse<MODELCanhBaoViec> CanhBaoViec(Func<string, bool> xem);
        BaseResponse<List<MODELNgayLe>> NgayLe();
        BaseResponse<MODELTongKetViec> TongKetViec(TongKetViecRequest request, Func<string, bool> xem);
        BaseResponse<List<MODELNhac>> NhacCuaToi(Func<string, bool> xem);
        /// <summary>Bảng tin gộp: số lượng thông báo + nhắc việc/tin nhắn trong một lời gọi (gọi lại các hàm sẵn có).</summary>
        BaseResponse<MODELBangTin> BangTin(Func<string, bool> xem);
        BaseResponse<MODELChat> Chat(ChatRequest request);
        BaseResponse<List<MODELGhiChu>> GhiChu();
        BaseResponse<MODELGhiChu> LuuGhiChu(MODELGhiChu request);
        BaseResponse<string> XoaGhiChu(Guid id);
        BaseResponse<MODELThuGhiChu> HenGhiChu(HenGhiChuRequest request);
        BaseResponse<MODELThuGhiChu> ThuGhiChu(Guid id);
        BaseResponse<string> GmailCuaToi();
        BaseResponse<MODELLichLamViec> LichLamViec(DateTime tu, DateTime den, Func<string, bool> xem);
        BaseResponse<string> KetNoiLich(string? url);
        string? LinkLich(Guid? cuaNguoi = null);
        BaseResponse<List<(MODELNguoiLich Nguoi, List<MODELLich> Muc)>> LichDuocChiaSe(DateTime tu, DateTime den, List<Guid> nguoi, Func<string, bool> xem);
        BaseResponse<MODELChiaSeLich> ChiaSeLich();
        BaseResponse<string> LuuChiaSeLich(ChiaSeLichRequest request);
        BaseResponse<List<MODELDrive>> DriveCuaToi();
        BaseResponse<string> LuuDrive(MODELDrive request);
        List<MODELLich> DocLichGoogle(string ics, DateTime tu, DateTime den);
        BaseResponse<MODELNhacLichSu> NhacLichSu(Func<string, bool> xem);
        BaseResponse<MODELDoiTuongNhan> DoiTuongNhan(string? loai, Guid id, Func<string, bool> xem);
        BaseResponse<List<string>> GuiTinNhan(GuiTinNhanRequest request, Func<string, bool> xem, Func<Guid, Func<string, bool>> quyenNguoi);
        BaseResponse<List<MODELCanXem>> CanXem(Func<string, bool> xem, MODELCanhBaoViec? canhBao = null);
        BaseResponse<MODELTruyCap> ThongKeTruyCap(string? ky, Func<string, bool> xem);
        BaseResponse<List<string>> GuiNhac(GuiNhacRequest request, bool choPhepTatCa, Func<string, bool> xem);
        BaseResponse<List<string>> XuLyNhac(XuLyNhacRequest request, Func<string, bool> xem);
        BaseResponse<int> NhacTaiChinh(List<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELNhanDinh> nguyCo);
    }
}
