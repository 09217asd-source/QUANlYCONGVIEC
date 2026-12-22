using MODELS;
using MODELS.DUAN.HOSOKYTHUAT.Dtos;
using MODELS.DUAN.QUANLYDUAN.Dtos;

namespace REPONSITORY.DUAN.HOSOKYTHUAT
{
    public interface IHOSOKYTHUATService
    {
        BaseResponse<MODELExport1_KHTK> Export1_KHTK(MODELQuanLyDuAn modelQuanLyDuAn);
        BaseResponse<MODELExport2_DieuKienTrienKhai> Export2_BIEN_BAN_KIEM_TRA_DIEU_KIEN_TRIEN_KHAI(MODELQuanLyDuAn modelQuanLyDuAn);
        BaseResponse<MODELExport3_NangLucNhaThau> Export3_NANG_LUC_NHA_THAU(MODELQuanLyDuAn modelQuanLyDuAn);
        BaseResponse<MODELExport4_VatTuThietBiPhanMem> Export4_VATTU_THIETBI_PHANMEM(MODELQuanLyDuAn modelQuanLyDuAn);
        BaseResponse<MODELExport7_BBKiemPhanMem> Export7_BB_KIEM_PHAN_MEM(MODELQuanLyDuAn modelQuanLyDuAn);
        BaseResponse<MODELExport8_1_VanHanhThuNghiem> Export8_1_VAN_HANH_THU_NGHIEM(MODELQuanLyDuAn modelQuanLyDuAn);
        BaseResponse<MODELExport8_2_KichBanVanHanhThuNghiem> Export8_2_KICH_BAN_VAN_HANH_THU_NGHIEM(MODELQuanLyDuAn modelQuanLyDuAn);
        BaseResponse<MODELExport8_3_BaoCaoKiemThu> Export8_3_BAO_CAO_KIEM_THU(MODELQuanLyDuAn modelQuanLyDuAn);
        BaseResponse<MODELExport9_BienBanNghiemThu> Export9_BIEN_BAN_NGHIEM_THU(MODELQuanLyDuAn modelQuanLyDuAn);
        BaseResponse<MODELExport10_BienBanNghiemThuCaiDat> Export10_BIEN_BAN_NGHIEM_THU_CAI_DAT(MODELQuanLyDuAn modelQuanLyDuAn);
        BaseResponse<MODELExport12_BienBanXacNhanHDSD> Export12_BIEN_BAN_XAC_NHAN_HDSD(MODELQuanLyDuAn modelQuanLyDuAn);
        BaseResponse<MODELExport13_BienBanBanGiaoMaNguon> Export13_BIEN_BAN_BAN_GIAO_MA_NGUON(MODELQuanLyDuAn modelQuanLyDuAn);
    }
}
