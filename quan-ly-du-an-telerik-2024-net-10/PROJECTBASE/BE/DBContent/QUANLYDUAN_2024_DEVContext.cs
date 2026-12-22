using System;
using System.Collections.Generic;
using Microsoft.EntityFrameworkCore;

namespace BE.DBContent;

public partial class QUANLYDUAN_2024_DEVContext : DbContext
{
    public QUANLYDUAN_2024_DEVContext(DbContextOptions<QUANLYDUAN_2024_DEVContext> options)
        : base(options)
    {
    }

    public virtual DbSet<CHAMCONG> CHAMCONGs { get; set; }

    public virtual DbSet<CHAMCONG_DINHKEM> CHAMCONG_DINHKEMs { get; set; }

    public virtual DbSet<CHAMCONG_LICHSU> CHAMCONG_LICHSUs { get; set; }

    public virtual DbSet<CHUYENTRANGTHAI> CHUYENTRANGTHAIs { get; set; }

    public virtual DbSet<DANGKYLICHCONGTAC> DANGKYLICHCONGTACs { get; set; }

    public virtual DbSet<DANGKYLICHCONGTAC_THANHPHAN> DANGKYLICHCONGTAC_THANHPHANs { get; set; }

    public virtual DbSet<DM_BACLUONG> DM_BACLUONGs { get; set; }

    public virtual DbSet<DM_BAOCAOCONGTAC> DM_BAOCAOCONGTACs { get; set; }

    public virtual DbSet<DM_BAOCAOCONGTAC_TEPDINHKEM> DM_BAOCAOCONGTAC_TEPDINHKEMs { get; set; }

    public virtual DbSet<DM_CALAMVIEC> DM_CALAMVIECs { get; set; }

    public virtual DbSet<DM_CHUCDANH_LUONG> DM_CHUCDANH_LUONGs { get; set; }

    public virtual DbSet<DM_CHUCVU> DM_CHUCVUs { get; set; }

    public virtual DbSet<DM_CHUDAUTU> DM_CHUDAUTUs { get; set; }

    public virtual DbSet<DM_CHUNGLOAITAISAN> DM_CHUNGLOAITAISANs { get; set; }

    public virtual DbSet<DM_CONGVIECTRONGGIAIDOAN> DM_CONGVIECTRONGGIAIDOANs { get; set; }

    public virtual DbSet<DM_DANTOC> DM_DANTOCs { get; set; }

    public virtual DbSet<DM_DONVI> DM_DONVIs { get; set; }

    public virtual DbSet<DM_DONVITINH> DM_DONVITINHs { get; set; }

    public virtual DbSet<DM_GIAIDOANDUAN> DM_GIAIDOANDUANs { get; set; }

    public virtual DbSet<DM_HANGHOA> DM_HANGHOAs { get; set; }

    public virtual DbSet<DM_HANGSANXUAT> DM_HANGSANXUATs { get; set; }

    public virtual DbSet<DM_KEHOACHMAU> DM_KEHOACHMAUs { get; set; }

    public virtual DbSet<DM_KEHOACHMAU_CHITIET> DM_KEHOACHMAU_CHITIETs { get; set; }

    public virtual DbSet<DM_LOAICHIPHI> DM_LOAICHIPHIs { get; set; }

    public virtual DbSet<DM_LOAICONGVIEC> DM_LOAICONGVIECs { get; set; }

    public virtual DbSet<DM_LOAIDUAN> DM_LOAIDUANs { get; set; }

    public virtual DbSet<DM_LOAIHANGHOA> DM_LOAIHANGHOAs { get; set; }

    public virtual DbSet<DM_LOAIHOPDONG> DM_LOAIHOPDONGs { get; set; }

    public virtual DbSet<DM_LOAIHOSO> DM_LOAIHOSOs { get; set; }

    public virtual DbSet<DM_LOAIPHEP> DM_LOAIPHEPs { get; set; }

    public virtual DbSet<DM_LOAITAICHINH> DM_LOAITAICHINHs { get; set; }

    public virtual DbSet<DM_LOAITAIKHOAN> DM_LOAITAIKHOANs { get; set; }

    public virtual DbSet<DM_LOAITAISAN> DM_LOAITAISANs { get; set; }

    public virtual DbSet<DM_LOAIVANBAN> DM_LOAIVANBANs { get; set; }

    public virtual DbSet<DM_LOAIXULY> DM_LOAIXULies { get; set; }

    public virtual DbSet<DM_LYDO> DM_LYDOs { get; set; }

    public virtual DbSet<DM_NGACHLUONG> DM_NGACHLUONGs { get; set; }

    public virtual DbSet<DM_NGANHANG> DM_NGANHANGs { get; set; }

    public virtual DbSet<DM_NHACUNGCAP> DM_NHACUNGCAPs { get; set; }

    public virtual DbSet<DM_PHANLOAITHUCHI> DM_PHANLOAITHUCHIs { get; set; }

    public virtual DbSet<DM_PHONGBAN> DM_PHONGBANs { get; set; }

    public virtual DbSet<DM_QUANLYCHUNGTU> DM_QUANLYCHUNGTUs { get; set; }

    public virtual DbSet<DM_QUANLYCHUNGTU_LOAICHUNGTU> DM_QUANLYCHUNGTU_LOAICHUNGTUs { get; set; }

    public virtual DbSet<DM_QUANLYCHUNGTU_TEPDINHKEM> DM_QUANLYCHUNGTU_TEPDINHKEMs { get; set; }

    public virtual DbSet<DM_QUANLYCONGVIEC_CHUNGTU> DM_QUANLYCONGVIEC_CHUNGTUs { get; set; }

    public virtual DbSet<DM_QUANLYCONGVIEC_CHUNGTU_NEW> DM_QUANLYCONGVIEC_CHUNGTU_NEWs { get; set; }

    public virtual DbSet<DM_QUANLYDENGHITHANHTOAN> DM_QUANLYDENGHITHANHTOANs { get; set; }

    public virtual DbSet<DM_QUANLYDENGHITHANHTOAN_CHITIET> DM_QUANLYDENGHITHANHTOAN_CHITIETs { get; set; }

    public virtual DbSet<DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM> DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEMs { get; set; }

    public virtual DbSet<DM_QUANLYDENGHITHANHTOAN_LICHSU> DM_QUANLYDENGHITHANHTOAN_LICHSUs { get; set; }

    public virtual DbSet<DM_QUANLYTAMUNG> DM_QUANLYTAMUNGs { get; set; }

    public virtual DbSet<DM_QUANLYTAMUNG_CHITIET> DM_QUANLYTAMUNG_CHITIETs { get; set; }

    public virtual DbSet<DM_QUANLYTAMUNG_LICHSU> DM_QUANLYTAMUNG_LICHSUs { get; set; }

    public virtual DbSet<DM_QUANLYTAMUNG_THANHPHANCONGTAC> DM_QUANLYTAMUNG_THANHPHANCONGTACs { get; set; }

    public virtual DbSet<DM_QUANLYTHANHTOANTAMUNG> DM_QUANLYTHANHTOANTAMUNGs { get; set; }

    public virtual DbSet<DM_QUANLYTHANHTOANTAMUNG_CHITIET> DM_QUANLYTHANHTOANTAMUNG_CHITIETs { get; set; }

    public virtual DbSet<DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM> DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEMs { get; set; }

    public virtual DbSet<DM_QUANLYTHANHTOANTAMUNG_CHUNGTU> DM_QUANLYTHANHTOANTAMUNG_CHUNGTUs { get; set; }

    public virtual DbSet<DM_QUANLYTHANHTOANTAMUNG_LICHSU> DM_QUANLYTHANHTOANTAMUNG_LICHSUs { get; set; }

    public virtual DbSet<DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC> DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTACs { get; set; }

    public virtual DbSet<DM_QUANLYXE> DM_QUANLYXEs { get; set; }

    public virtual DbSet<DM_QUOCTICH> DM_QUOCTICHes { get; set; }

    public virtual DbSet<DM_QUYTRINHDUAN> DM_QUYTRINHDUANs { get; set; }

    public virtual DbSet<DM_QUYTRINHDUAN_CHITIET> DM_QUYTRINHDUAN_CHITIETs { get; set; }

    public virtual DbSet<DM_TAIKHOANCHUYEN> DM_TAIKHOANCHUYENs { get; set; }

    public virtual DbSet<DM_TONGIAO> DM_TONGIAOs { get; set; }

    public virtual DbSet<DM_TRANGTHAI> DM_TRANGTHAIs { get; set; }

    public virtual DbSet<DUAN_CAYDUAN_CHIPHI> DUAN_CAYDUAN_CHIPHIs { get; set; }

    public virtual DbSet<DUAN_CAYDUAN_CHIPHI_DINHKEM> DUAN_CAYDUAN_CHIPHI_DINHKEMs { get; set; }

    public virtual DbSet<DUAN_DANHSACHNGUOITHUCHIEN> DUAN_DANHSACHNGUOITHUCHIENs { get; set; }

    public virtual DbSet<DUAN_HOSODUAN> DUAN_HOSODUANs { get; set; }

    public virtual DbSet<DUAN_HOSODUAN_TEPDINHKEM> DUAN_HOSODUAN_TEPDINHKEMs { get; set; }

    public virtual DbSet<DUAN_LICHSUGIAOVIEC> DUAN_LICHSUGIAOVIECs { get; set; }

    public virtual DbSet<DUAN_NHACVIEC_GHIM> DUAN_NHACVIEC_GHIMs { get; set; }

    public virtual DbSet<DUAN_NHACVIEC_HOAN> DUAN_NHACVIEC_HOANs { get; set; }

    public virtual DbSet<DUAN_NOIDUNGYEUCAU> DUAN_NOIDUNGYEUCAUs { get; set; }

    public virtual DbSet<DUAN_NOIDUNGYEUCAU_TEPDINHKEM> DUAN_NOIDUNGYEUCAU_TEPDINHKEMs { get; set; }

    public virtual DbSet<DUAN_QUANLYCONGVIEC> DUAN_QUANLYCONGVIECs { get; set; }

    public virtual DbSet<DUAN_QUANLYCONGVIEC_CHITIET> DUAN_QUANLYCONGVIEC_CHITIETs { get; set; }

    public virtual DbSet<DUAN_QUANLYCONGVIEC_LICHSU> DUAN_QUANLYCONGVIEC_LICHSUs { get; set; }

    public virtual DbSet<DUAN_QUANLYCONGVIEC_LOAICONGVIEC> DUAN_QUANLYCONGVIEC_LOAICONGVIECs { get; set; }

    public virtual DbSet<DUAN_QUANLYCONGVIEC_LOI> DUAN_QUANLYCONGVIEC_LOIs { get; set; }

    public virtual DbSet<DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM> DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEMs { get; set; }

    public virtual DbSet<DUAN_QUANLYCONGVIEC_PHANHOI> DUAN_QUANLYCONGVIEC_PHANHOIs { get; set; }

    public virtual DbSet<DUAN_QUANLYCONGVIEC_TEPDINHKEM> DUAN_QUANLYCONGVIEC_TEPDINHKEMs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN> DUAN_QUANLYDUANs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BAOCAOHOANTHANHHOPDONG> DUAN_QUANLYDUAN_BAOCAOHOANTHANHHOPDONGs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BAOCAOKIEMTHU> DUAN_QUANLYDUAN_BAOCAOKIEMTHUs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU> DUAN_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHUs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT> DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDATs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA> DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRAs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUON> DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUONs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUON_THANHPHANTHAMGIum> DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUON_THANHPHANTHAMGIAs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BIENBANNGHIEMTHU> DUAN_QUANLYDUAN_BIENBANNGHIEMTHUs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT> DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDATs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIum> DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIAs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIum> DUAN_QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIAs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BIENBANXACNHANHDSD> DUAN_QUANLYDUAN_BIENBANXACNHANHDSDs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_BIENBANXACNHANHDSD_THANHPHANTHAMGIum> DUAN_QUANLYDUAN_BIENBANXACNHANHDSD_THANHPHANTHAMGIAs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMAT> DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMATs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMAT_MOITRUONG> DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMAT_MOITRUONGs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU> DUAN_QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHUs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_DIEUKIENTRIENKHAI> DUAN_QUANLYDUAN_DIEUKIENTRIENKHAIs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_EXT> DUAN_QUANLYDUAN_EXTs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN> DUAN_QUANLYDUAN_KEHOACHTRIENKHAITAPHUANs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM> DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEMs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH> DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINHs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KEHOACHXAYDUNG> DUAN_QUANLYDUAN_KEHOACHXAYDUNGs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM> DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEMs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG> DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONGs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum> DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIAs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA> DUAN_QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRAs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_PHANCONGNHANSU> DUAN_QUANLYDUAN_PHANCONGNHANSUs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_THANHPHANTHAMGIA_DAIDIENDONVI> DUAN_QUANLYDUAN_THANHPHANTHAMGIA_DAIDIENDONVIs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_THANHPHANTHAMGIum> DUAN_QUANLYDUAN_THANHPHANTHAMGIAs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM> DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEMs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM_DOITUONGKIEMTRA> DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM_DOITUONGKIEMTRAs { get; set; }

    public virtual DbSet<DUAN_QUANLYVANBAN> DUAN_QUANLYVANBANs { get; set; }

    public virtual DbSet<DUAN_QUANLYVANBAN_TEPDINHKEM> DUAN_QUANLYVANBAN_TEPDINHKEMs { get; set; }

    public virtual DbSet<DUAN_THONGBAO_NHACVIEC> DUAN_THONGBAO_NHACVIECs { get; set; }

    public virtual DbSet<HETHONG_THONGBAO> HETHONG_THONGBAOs { get; set; }

    public virtual DbSet<HETHONG_THONGBAO_TEPDINHKEM> HETHONG_THONGBAO_TEPDINHKEMs { get; set; }

    public virtual DbSet<HR_BANGCHAMCONG_THANG> HR_BANGCHAMCONG_THANGs { get; set; }

    public virtual DbSet<HR_BANGLUONG_CHITIET> HR_BANGLUONG_CHITIETs { get; set; }

    public virtual DbSet<HR_BANGLUONG_THANG> HR_BANGLUONG_THANGs { get; set; }

    public virtual DbSet<HR_CAUHINH_BAOHIEM> HR_CAUHINH_BAOHIEMs { get; set; }

    public virtual DbSet<HR_CAUHINH_LUONG> HR_CAUHINH_LUONGs { get; set; }

    public virtual DbSet<HR_CAUHINH_LUONG_HESO> HR_CAUHINH_LUONG_HESOs { get; set; }

    public virtual DbSet<HR_CAUHINH_THANGCONG> HR_CAUHINH_THANGCONGs { get; set; }

    public virtual DbSet<HR_CHITAMUNG_NHANSU> HR_CHITAMUNG_NHANSUs { get; set; }

    public virtual DbSet<HR_CONGTHUC_LUONG> HR_CONGTHUC_LUONGs { get; set; }

    public virtual DbSet<HR_DM_CHINHSACH_NGAYCONG> HR_DM_CHINHSACH_NGAYCONGs { get; set; }

    public virtual DbSet<HR_DM_MUCLUONG_COSO> HR_DM_MUCLUONG_COSOs { get; set; }

    public virtual DbSet<HR_DM_NGAYNGHI_LE> HR_DM_NGAYNGHI_LEs { get; set; }

    public virtual DbSet<HR_DM_PHUCAP> HR_DM_PHUCAPs { get; set; }

    public virtual DbSet<HR_DM_PHUCAP_DINHMUC> HR_DM_PHUCAP_DINHMUCs { get; set; }

    public virtual DbSet<HR_DM_THANGBANG_LUONG_BAC> HR_DM_THANGBANG_LUONG_BACs { get; set; }

    public virtual DbSet<HR_DM_THANGBANG_LUONG_VTVL> HR_DM_THANGBANG_LUONG_VTVLs { get; set; }

    public virtual DbSet<HR_KHAUTRU_GIACANH> HR_KHAUTRU_GIACANHs { get; set; }

    public virtual DbSet<HR_KHOAN_NGAYNGHI_TANGTHEM_THANG> HR_KHOAN_NGAYNGHI_TANGTHEM_THANGs { get; set; }

    public virtual DbSet<HR_LUONGCOBAN> HR_LUONGCOBANs { get; set; }

    public virtual DbSet<HR_LUONGKHOAN_THANG> HR_LUONGKHOAN_THANGs { get; set; }

    public virtual DbSet<HR_NHANSU_NGAYLAMVIEC_THANG> HR_NHANSU_NGAYLAMVIEC_THANGs { get; set; }

    public virtual DbSet<HR_QUATRINH_BACLUONG> HR_QUATRINH_BACLUONGs { get; set; }

    public virtual DbSet<HR_TANGCA_THANG> HR_TANGCA_THANGs { get; set; }

    public virtual DbSet<Log> Logs { get; set; }

    public virtual DbSet<NGHIEPVU_HOSOMAU> NGHIEPVU_HOSOMAUs { get; set; }

    public virtual DbSet<NGHIEPVU_HOSOMAU_BIEUMAU> NGHIEPVU_HOSOMAU_BIEUMAUs { get; set; }

    public virtual DbSet<NS_LAMVIECTAINHA> NS_LAMVIECTAINHAs { get; set; }

    public virtual DbSet<NS_NGHIPHEP> NS_NGHIPHEPs { get; set; }

    public virtual DbSet<PHANQUYEN> PHANQUYENs { get; set; }

    public virtual DbSet<PHANQUYEN_NHOMQUYEN> PHANQUYEN_NHOMQUYENs { get; set; }

    public virtual DbSet<QLBH_BANHANG> QLBH_BANHANGs { get; set; }

    public virtual DbSet<QLBH_BANHANG_CHITIET> QLBH_BANHANG_CHITIETs { get; set; }

    public virtual DbSet<QLBH_BANHANG_CHITIET_SOLUONG> QLBH_BANHANG_CHITIET_SOLUONGs { get; set; }

    public virtual DbSet<QLBH_PHIEUNHAP> QLBH_PHIEUNHAPs { get; set; }

    public virtual DbSet<QLBH_PHIEUNHAP_CHITIET> QLBH_PHIEUNHAP_CHITIETs { get; set; }

    public virtual DbSet<QUANLYDENGHITHANHTOAN_DINHKEM> QUANLYDENGHITHANHTOAN_DINHKEMs { get; set; }

    public virtual DbSet<QUANLYDUAN_NGUOIDUNG> QUANLYDUAN_NGUOIDUNGs { get; set; }

    public virtual DbSet<QUANLYTAMUNG_DINHKEM> QUANLYTAMUNG_DINHKEMs { get; set; }

    public virtual DbSet<QUANLYTHANHTOANTAMUNG_DINHKEM> QUANLYTHANHTOANTAMUNG_DINHKEMs { get; set; }

    public virtual DbSet<SYS_BLOCKIP> SYS_BLOCKIPs { get; set; }

    public virtual DbSet<SYS_CONFIG> SYS_CONFIGs { get; set; }

    public virtual DbSet<SYS_DOUUTIENNOIDUNGYEUCAU> SYS_DOUUTIENNOIDUNGYEUCAUs { get; set; }

    public virtual DbSet<SYS_EMAIL> SYS_EMAILs { get; set; }

    public virtual DbSet<SYS_LOAIPHIEUTAICHINH> SYS_LOAIPHIEUTAICHINHs { get; set; }

    public virtual DbSet<SYS_MENU> SYS_MENUs { get; set; }

    public virtual DbSet<SYS_PHUONGXA> SYS_PHUONGXAs { get; set; }

    public virtual DbSet<SYS_QUANHUYEN> SYS_QUANHUYENs { get; set; }

    public virtual DbSet<SYS_SERCURITYCONFIG> SYS_SERCURITYCONFIGs { get; set; }

    public virtual DbSet<SYS_TINHTHANH> SYS_TINHTHANHs { get; set; }

    public virtual DbSet<SYS_TINHTRANGNOIDUNGYEUCAU> SYS_TINHTRANGNOIDUNGYEUCAUs { get; set; }

    public virtual DbSet<SYS_TRANGTHAICONGVIEC> SYS_TRANGTHAICONGVIECs { get; set; }

    public virtual DbSet<SYS_VAITROTHANHPHANTHAMGIAPHIEUTAICHINH> SYS_VAITROTHANHPHANTHAMGIAPHIEUTAICHINHs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYCHI> TAICHINH_QUANLYCHIs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYCHI_CHITIET> TAICHINH_QUANLYCHI_CHITIETs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYCHI_DINHKEM> TAICHINH_QUANLYCHI_DINHKEMs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYCHI_LICHSU> TAICHINH_QUANLYCHI_LICHSUs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYTHU> TAICHINH_QUANLYTHUs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYTHU_CHITIET> TAICHINH_QUANLYTHU_CHITIETs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYTHU_DINHKEM> TAICHINH_QUANLYTHU_DINHKEMs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYTHU_LICHSU> TAICHINH_QUANLYTHU_LICHSUs { get; set; }

    public virtual DbSet<TAICHINH_QUYTRINHXULYPHIEUTAICHINH> TAICHINH_QUYTRINHXULYPHIEUTAICHINHs { get; set; }

    public virtual DbSet<TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum> TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIAs { get; set; }

    public virtual DbSet<TAIKHOAN> TAIKHOANs { get; set; }

    public virtual DbSet<TAIKHOAN_LOAICONGVIEC> TAIKHOAN_LOAICONGVIECs { get; set; }

    public virtual DbSet<TAIKHOAN_NGUOIQUANLY> TAIKHOAN_NGUOIQUANLies { get; set; }

    public virtual DbSet<TAISAN_TAISANCANXULY> TAISAN_TAISANCANXULies { get; set; }

    public virtual DbSet<TAISAN_TAISANCANXULY_TEPDINHKEM> TAISAN_TAISANCANXULY_TEPDINHKEMs { get; set; }

    public virtual DbSet<THONGBAO_NGUOIDUNG> THONGBAO_NGUOIDUNGs { get; set; }

    public virtual DbSet<THONGTINNHANSU> THONGTINNHANSUs { get; set; }

    public virtual DbSet<THONGTINNHANSU_PHUCAP> THONGTINNHANSU_PHUCAPs { get; set; }

    public virtual DbSet<THONGTINTAISAN> THONGTINTAISANs { get; set; }

    public virtual DbSet<THONGTINTAISAN_CHUYENGIAO> THONGTINTAISAN_CHUYENGIAOs { get; set; }

    public virtual DbSet<THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM> THONGTINTAISAN_CHUYENGIAO_TEPDINHKEMs { get; set; }

    public virtual DbSet<THONGTINTAISAN_TEPDINHKEM> THONGTINTAISAN_TEPDINHKEMs { get; set; }

    public virtual DbSet<VAITRO> VAITROs { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<CHAMCONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__CHAMCONG__3214EC0709FA357A");

            entity.ToTable("CHAMCONG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.GioRa).HasColumnType("datetime");
            entity.Property(e => e.GioVao).HasColumnType("datetime");
            entity.Property(e => e.LAT).HasColumnType("decimal(10, 8)");
            entity.Property(e => e.LON).HasColumnType("decimal(10, 8)");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayThang).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<CHAMCONG_DINHKEM>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__CHAMCONG__3214EC074B878ECC");

            entity.ToTable("CHAMCONG_DINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.MoRong).HasMaxLength(250);
            entity.Property(e => e.TenTapTin).HasMaxLength(500);
        });

        modelBuilder.Entity<CHAMCONG_LICHSU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__CHAMCONG__3214EC071716276E");

            entity.ToTable("CHAMCONG_LICHSU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.GioRa).HasColumnType("datetime");
            entity.Property(e => e.GioVao).HasColumnType("datetime");
            entity.Property(e => e.LAT).HasColumnType("decimal(10, 8)");
            entity.Property(e => e.LON).HasColumnType("decimal(10, 8)");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayThang).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<CHUYENTRANGTHAI>(entity =>
        {
            entity
                .HasNoKey()
                .ToTable("CHUYENTRANGTHAI");

            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenChuyenTrangThai).HasMaxLength(256);
        });

        modelBuilder.Entity<DANGKYLICHCONGTAC>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DANGKYLI__3214EC07B5AD4E69");

            entity.ToTable("DANGKYLICHCONGTAC");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DiaDiem).HasMaxLength(255);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(255);
            entity.Property(e => e.NguoiXoa).HasMaxLength(255);
            entity.Property(e => e.NoiDung).HasMaxLength(255);
            entity.Property(e => e.ThoiGianDi).HasColumnType("datetime");
            entity.Property(e => e.ThoiGianVe).HasColumnType("datetime");
        });

        modelBuilder.Entity<DANGKYLICHCONGTAC_THANHPHAN>(entity =>
        {
            entity.ToTable("DANGKYLICHCONGTAC_THANHPHAN");

            entity.Property(e => e.Id).ValueGeneratedNever();

            entity.HasOne(d => d.LienKet).WithMany(p => p.DANGKYLICHCONGTAC_THANHPHANs)
                .HasForeignKey(d => d.LienKetID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_DANGKYLICHCONGTAC_THANHPHAN_LienKet");

            entity.HasOne(d => d.ThanhPhan).WithMany(p => p.DANGKYLICHCONGTAC_THANHPHANs)
                .HasForeignKey(d => d.ThanhPhanId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_DANGKYLICHCONGTAC_THANHPHAN_NguoiTao");
        });

        modelBuilder.Entity<DM_BACLUONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_BACLU__3214EC07079DFC18");

            entity.ToTable("DM_BACLUONG");

            entity.HasIndex(e => new { e.ChucVuId, e.BacLuong }, "IX_DM_BACLUONG_CHUCVU_BAC_ACTIVE");

            entity.HasIndex(e => new { e.ChucVuId, e.NgachLuongId, e.BacLuong, e.HeSoLuong, e.TuNgay }, "IX_DM_BACLUONG_KHOA_HOC");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.HeSoLuong).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MaBacLuong).HasMaxLength(100);
            entity.Property(e => e.MucLuong).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .HasDefaultValue("system");
            entity.Property(e => e.SoThangXetNang).HasDefaultValue(36);
            entity.Property(e => e.TenBacLuong).HasMaxLength(255);
            entity.Property(e => e.TenGoi).HasMaxLength(250);
        });

        modelBuilder.Entity<DM_BAOCAOCONGTAC>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_BAOCA__3214EC07C3AE0D0E");

            entity.ToTable("DM_BAOCAOCONGTAC");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.GhiChu).HasMaxLength(256);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.NoiDung).HasMaxLength(256);
            entity.Property(e => e.ThoiGian).HasColumnType("datetime");
        });

        modelBuilder.Entity<DM_BAOCAOCONGTAC_TEPDINHKEM>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DM_QUANLYXE_TEPDINHKEM");

            entity.ToTable("DM_BAOCAOCONGTAC_TEPDINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<DM_CALAMVIEC>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_CALAM__3214EC07F44D7853");

            entity.ToTable("DM_CALAMVIEC");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.KyHieu).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DM_CHUCDANH_LUONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_CHUCD__3214EC07BC621584");

            entity.ToTable("DM_CHUCDANH_LUONG");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.FuelAllowance).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.KpiMax).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.KpiMin).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.MaChucDanh).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.PhoneAllowance).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.StationeryAllowance).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TenChucDanh).HasMaxLength(255);
            entity.Property(e => e.TravelAllowance).HasColumnType("decimal(18, 2)");
        });

        modelBuilder.Entity<DM_CHUCVU>(entity =>
        {
            entity.ToTable("DM_CHUCVU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.CapDo).HasDefaultValue(1);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.IsLeader).HasDefaultValue(false);
            entity.Property(e => e.MaChucVu).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenChucVu).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_CHUDAUTU>(entity =>
        {
            entity.ToTable("DM_CHUDAUTU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Email).HasMaxLength(200);
            entity.Property(e => e.MaSoThue).HasMaxLength(30);
            entity.Property(e => e.MaToChuc).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiLienHe).HasMaxLength(256);
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoLienHe).HasMaxLength(256);
            entity.Property(e => e.SoTaiKhoan).HasMaxLength(256);
        });

        modelBuilder.Entity<DM_CHUNGLOAITAISAN>(entity =>
        {
            entity.ToTable("DM_CHUNGLOAITAISAN");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.TenGoi).HasMaxLength(512);
        });

        modelBuilder.Entity<DM_CONGVIECTRONGGIAIDOAN>(entity =>
        {
            entity.ToTable("DM_CONGVIECTRONGGIAIDOAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Ma).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DM_DANTOC>(entity =>
        {
            entity.ToTable("DM_DANTOC");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.MoTa).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasDefaultValueSql("(((((0)-(0))-(0))-(0))-(0.0))");
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_DONVI>(entity =>
        {
            entity.ToTable("DM_DONVI");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DiaChi).HasMaxLength(1000);
            entity.Property(e => e.DienThoai)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.Email)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MaSoThue).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiLienHe).HasMaxLength(500);
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
            entity.Property(e => e.Website)
                .HasMaxLength(100)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DM_DONVITINH>(entity =>
        {
            entity.ToTable("DM_DONVITINH");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.TenGoi).HasMaxLength(512);
        });

        modelBuilder.Entity<DM_GIAIDOANDUAN>(entity =>
        {
            entity.ToTable("DM_GIAIDOANDUAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Ma).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_HANGHOA>(entity =>
        {
            entity.ToTable("DM_HANGHOA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViTinh).HasMaxLength(256);
            entity.Property(e => e.GhiChu).HasMaxLength(350);
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_HANGSANXUAT>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DM_HANGSANXUAT_1");

            entity.ToTable("DM_HANGSANXUAT");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DM_KEHOACHMAU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_KEHOA__3214EC0781EE1118");

            entity.ToTable("DM_KEHOACHMAU");

            entity.Property(e => e.Id).HasDefaultValueSql("(newsequentialid())");
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_KEHOACHMAU_CHITIET>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_KEHOA__3214EC07BEA18ADC");

            entity.ToTable("DM_KEHOACHMAU_CHITIET");

            entity.Property(e => e.Id).HasDefaultValueSql("(newsequentialid())");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
        });

        modelBuilder.Entity<DM_LOAICHIPHI>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DM_LoaiChiPhi");

            entity.ToTable("DM_LOAICHIPHI");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.MaChiPhi).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DM_LOAICONGVIEC>(entity =>
        {
            entity.ToTable("DM_LOAICONGVIEC");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.Ma).HasMaxLength(50);
            entity.Property(e => e.MoTa).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasDefaultValueSql("(((((0)-(0))-(0))-(0))-(0.0))");
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_LOAIDUAN>(entity =>
        {
            entity.ToTable("DM_LOAIDUAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Ma).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_LOAIHANGHOA>(entity =>
        {
            entity.ToTable("DM_LOAIHANGHOA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DM_LOAIHOPDONG>(entity =>
        {
            entity.ToTable("DM_LOAIHOPDONG");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.Ma).HasMaxLength(50);
            entity.Property(e => e.MoTa).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasDefaultValueSql("(((((0)-(0))-(0))-(0))-(0.0))");
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_LOAIHOSO>(entity =>
        {
            entity.ToTable("DM_LOAIHOSO");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.MaLoaiHoSo).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.TenGoi).HasMaxLength(512);
        });

        modelBuilder.Entity<DM_LOAIPHEP>(entity =>
        {
            entity.ToTable("DM_LOAIPHEP");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(256);
        });

        modelBuilder.Entity<DM_LOAITAICHINH>(entity =>
        {
            entity.ToTable("DM_LOAITAICHINH");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_LOAITAIKHOAN>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DM_LoaiTaiKhoan");

            entity.ToTable("DM_LOAITAIKHOAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Ma).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_LOAITAISAN>(entity =>
        {
            entity.ToTable("DM_LOAITAISAN");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.TenGoi).HasMaxLength(512);
        });

        modelBuilder.Entity<DM_LOAIVANBAN>(entity =>
        {
            entity.ToTable("DM_LOAIVANBAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.MaLoaiVanBan).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.TenGoi).HasMaxLength(512);
        });

        modelBuilder.Entity<DM_LOAIXULY>(entity =>
        {
            entity.ToTable("DM_LOAIXULY");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DM_LYDO>(entity =>
        {
            entity.ToTable("DM_LYDO");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_NGACHLUONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_NGACH__3214EC076B0A5035");

            entity.ToTable("DM_NGACHLUONG");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MaNgach).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .HasDefaultValue("system");
            entity.Property(e => e.TenNgach).HasMaxLength(250);
        });

        modelBuilder.Entity<DM_NGANHANG>(entity =>
        {
            entity.ToTable("DM_NGANHANG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Ma).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DM_NHACUNGCAP>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DM_HANGSANXUAT");

            entity.ToTable("DM_NHACUNGCAP");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.MaSoThue).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoDienThoai).HasMaxLength(256);
            entity.Property(e => e.TenGoi).HasMaxLength(256);
        });

        modelBuilder.Entity<DM_PHANLOAITHUCHI>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_PHANL__3214EC0700069691");

            entity.ToTable("DM_PHANLOAITHUCHI");

            entity.Property(e => e.Id).HasDefaultValueSql("(newsequentialid())");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_PHONGBAN>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_PHONGBAN");

            entity.ToTable("DM_PHONGBAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.Ma).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasDefaultValueSql("(((((0)-(0))-(0))-(0))-(0.0))");
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_QUANLYCHUNGTU>(entity =>
        {
            entity.ToTable("DM_QUANLYCHUNGTU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViTinh)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.LyDo).HasMaxLength(400);
            entity.Property(e => e.NgayChungTu).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.NoiDung).HasMaxLength(500);
            entity.Property(e => e.TenNguoiMuaBan).HasMaxLength(2000);
            entity.Property(e => e.TenTaiSan).HasMaxLength(700);
            entity.Property(e => e.ThongTinNguoiGiaoDich).HasMaxLength(2000);
        });

        modelBuilder.Entity<DM_QUANLYCHUNGTU_LOAICHUNGTU>(entity =>
        {
            entity
                .HasNoKey()
                .ToTable("DM_QUANLYCHUNGTU_LOAICHUNGTU");

            entity.Property(e => e.LoaiChungTu).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_QUANLYCHUNGTU_TEPDINHKEM>(entity =>
        {
            entity.ToTable("DM_QUANLYCHUNGTU_TEPDINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<DM_QUANLYCONGVIEC_CHUNGTU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DM_QUANLYCONGVIEC_CHUNGTU_Id");

            entity.ToTable("DM_QUANLYCONGVIEC_CHUNGTU");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<DM_QUANLYCONGVIEC_CHUNGTU_NEW>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_QUANL__3214EC07DAA93952");

            entity.ToTable("DM_QUANLYCONGVIEC_CHUNGTU_NEW");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<DM_QUANLYDENGHITHANHTOAN>(entity =>
        {
            entity.ToTable("DM_QUANLYDENGHITHANHTOAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BoPhan).HasMaxLength(500);
            entity.Property(e => e.ChungTu).HasMaxLength(500);
            entity.Property(e => e.DuAnId).HasDefaultValue(new Guid("bb3f63b5-5c6f-4b3d-883c-13c8475cd589"));
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.NgayDeNghi).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
        });

        modelBuilder.Entity<DM_QUANLYDENGHITHANHTOAN_CHITIET>(entity =>
        {
            entity.ToTable("DM_QUANLYDENGHITHANHTOAN_CHITIET");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViTinh).HasMaxLength(255);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(255);
            entity.Property(e => e.NguoiTao).HasMaxLength(255);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM>(entity =>
        {
            entity.ToTable("DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<DM_QUANLYDENGHITHANHTOAN_LICHSU>(entity =>
        {
            entity.ToTable("DM_QUANLYDENGHITHANHTOAN_LICHSU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Action).HasMaxLength(50);
            entity.Property(e => e.LyDoTraVe).HasMaxLength(500);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
        });

        modelBuilder.Entity<DM_QUANLYTAMUNG>(entity =>
        {
            entity.ToTable("DM_QUANLYTAMUNG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BoPhan).HasMaxLength(500);
            entity.Property(e => e.DuAnId).HasDefaultValue(new Guid("bb3f63b5-5c6f-4b3d-883c-13c8475cd589"));
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTamUng).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.SoTamUng).HasMaxLength(50);
            entity.Property(e => e.TrangThaiChiId).HasDefaultValue(0);
        });

        modelBuilder.Entity<DM_QUANLYTAMUNG_CHITIET>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DM_QUANLYTAMUNG_CHITIET_Id");

            entity.ToTable("DM_QUANLYTAMUNG_CHITIET");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.DonViTinh).HasMaxLength(255);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(255);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(255)
                .HasDefaultValue("");
        });

        modelBuilder.Entity<DM_QUANLYTAMUNG_LICHSU>(entity =>
        {
            entity.ToTable("DM_QUANLYTAMUNG_LICHSU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Action).HasMaxLength(50);
            entity.Property(e => e.LyDoTraVe).HasMaxLength(500);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
        });

        modelBuilder.Entity<DM_QUANLYTAMUNG_THANHPHANCONGTAC>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_QUANL__3214EC07972C03C2");

            entity.ToTable("DM_QUANLYTAMUNG_THANHPHANCONGTAC");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
        });

        modelBuilder.Entity<DM_QUANLYTHANHTOANTAMUNG>(entity =>
        {
            entity.ToTable("DM_QUANLYTHANHTOANTAMUNG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BoPhan).HasMaxLength(500);
            entity.Property(e => e.ChungTu).HasMaxLength(500);
            entity.Property(e => e.DuAnId).HasDefaultValue(new Guid("bb3f63b5-5c6f-4b3d-883c-13c8475cd589"));
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayThanhToanTamUng).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.NoiDung).HasMaxLength(500);
            entity.Property(e => e.SoThanhToanTamUng).HasMaxLength(50);
            entity.Property(e => e.TrangThaiThuHoiId).HasDefaultValue(0);
        });

        modelBuilder.Entity<DM_QUANLYTHANHTOANTAMUNG_CHITIET>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DM_QUANLYTHANHTOANTAMUNG_CHITIET_Id");

            entity.ToTable("DM_QUANLYTHANHTOANTAMUNG_CHITIET");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.DonViTinh).HasMaxLength(255);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasDefaultValue("");
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM>(entity =>
        {
            entity.ToTable("DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<DM_QUANLYTHANHTOANTAMUNG_CHUNGTU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DM_QUANLYTHANHTOANTAMUNG_CHUNGTU_Id");

            entity.ToTable("DM_QUANLYTHANHTOANTAMUNG_CHUNGTU");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<DM_QUANLYTHANHTOANTAMUNG_LICHSU>(entity =>
        {
            entity.ToTable("DM_QUANLYTHANHTOANTAMUNG_LICHSU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Action).HasMaxLength(50);
            entity.Property(e => e.LyDoTraVe).HasMaxLength(500);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
        });

        modelBuilder.Entity<DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_QUANL__3214EC07A3CAAF21");

            entity.ToTable("DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
        });

        modelBuilder.Entity<DM_QUANLYXE>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_QUANL__3214EC07F91F5C5F");

            entity.ToTable("DM_QUANLYXE");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BienSoXe).HasMaxLength(50);
            entity.Property(e => e.HanBaoDuong).HasColumnType("datetime");
            entity.Property(e => e.HanDangKiem).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(100);
            entity.Property(e => e.NguoiTao).HasMaxLength(100);
            entity.Property(e => e.NguoiXoa).HasMaxLength(100);
            entity.Property(e => e.ThoiGianDi).HasColumnType("datetime");
            entity.Property(e => e.ThoiGianVe).HasColumnType("datetime");
            entity.Property(e => e.ThongTinXe).HasMaxLength(255);
        });

        modelBuilder.Entity<DM_QUOCTICH>(entity =>
        {
            entity.ToTable("DM_QUOCTICH");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.KhuVuc).HasMaxLength(256);
            entity.Property(e => e.MoTa).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
            entity.Property(e => e.TenNuoc_TiengAnh).HasMaxLength(500);
            entity.Property(e => e.TenNuoc_TiengViet).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_QUYTRINHDUAN>(entity =>
        {
            entity.ToTable("DM_QUYTRINHDUAN");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.MaQuyTrinh).HasMaxLength(1000);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(250);
            entity.Property(e => e.NguoiTao).HasMaxLength(250);
            entity.Property(e => e.NguoiXoa).HasMaxLength(250);
            entity.Property(e => e.TenQuyTrinh).HasMaxLength(1000);
        });

        modelBuilder.Entity<DM_QUYTRINHDUAN_CHITIET>(entity =>
        {
            entity.ToTable("DM_QUYTRINHDUAN_CHITIET");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
        });

        modelBuilder.Entity<DM_TAIKHOANCHUYEN>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_TAIKH__3214EC0747B89309");

            entity.ToTable("DM_TAIKHOANCHUYEN");

            entity.Property(e => e.Id).HasDefaultValueSql("(newsequentialid())");
            entity.Property(e => e.ChuTaiKhoan).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.SoTaiKhoan).HasMaxLength(256);
            entity.Property(e => e.TenChiNhanh).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_TONGIAO>(entity =>
        {
            entity.ToTable("DM_TONGIAO");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.MoTa).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasDefaultValueSql("(((((0)-(0))-(0))-(0))-(0.0))");
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_TRANGTHAI>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_TRANG__3214EC07BA6888D2");

            entity.ToTable("DM_TRANGTHAI");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActive).HasDefaultValue(true);
            entity.Property(e => e.MaMau).HasMaxLength(50);
            entity.Property(e => e.TenTrangThai).HasMaxLength(200);
        });

        modelBuilder.Entity<DUAN_CAYDUAN_CHIPHI>(entity =>
        {
            entity.ToTable("DUAN_CAYDUAN_CHIPHI");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_CAYDUAN_CHIPHI_DINHKEM>(entity =>
        {
            entity.ToTable("DUAN_CAYDUAN_CHIPHI_DINHKEM");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<DUAN_DANHSACHNGUOITHUCHIEN>(entity =>
        {
            entity
                .HasNoKey()
                .ToTable("DUAN_DANHSACHNGUOITHUCHIEN");
        });

        modelBuilder.Entity<DUAN_HOSODUAN>(entity =>
        {
            entity.ToTable("DUAN_HOSODUAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_HOSODUAN_TEPDINHKEM>(entity =>
        {
            entity.ToTable("DUAN_HOSODUAN_TEPDINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<DUAN_LICHSUGIAOVIEC>(entity =>
        {
            entity.ToTable("DUAN_LICHSUGIAOVIEC");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayBatDau).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
        });

        modelBuilder.Entity<DUAN_NHACVIEC_GHIM>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_NHA__3214EC07014A677B");

            entity.ToTable("DUAN_NHACVIEC_GHIM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_NHACVIEC_HOAN>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_NHA__3214EC07075E48AA");

            entity.ToTable("DUAN_NHACVIEC_HOAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.LoaiNhac).HasMaxLength(50);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NhacLaiLuc).HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_NOIDUNGYEUCAU>(entity =>
        {
            entity.ToTable("DUAN_NOIDUNGYEUCAU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NgayXuLy).HasColumnType("datetime");
            entity.Property(e => e.NgayYeuCau).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_NOIDUNGYEUCAU_TEPDINHKEM>(entity =>
        {
            entity.ToTable("DUAN_NOIDUNGYEUCAU_TEPDINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<DUAN_QUANLYCONGVIEC>(entity =>
        {
            entity.ToTable("DUAN_QUANLYCONGVIEC");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DuKienDenNgay).HasColumnType("datetime");
            entity.Property(e => e.DuKienTuNgay).HasColumnType("datetime");
            entity.Property(e => e.GioCongDuKien).HasComment("Tính theo giờ");
            entity.Property(e => e.NgayHoanThanh).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenCongViec).HasMaxLength(500);
            entity.Property(e => e.ThoiGianTest).HasComment("Tính theo giờ");
            entity.Property(e => e.ThucTeDenNgay).HasColumnType("datetime");
            entity.Property(e => e.ThucTeTuNgay).HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_QUANLYCONGVIEC_CHITIET>(entity =>
        {
            entity.ToTable("DUAN_QUANLYCONGVIEC_CHITIET");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BlockedFlag).HasDefaultValue(false);
            entity.Property(e => e.NgayHoanThanh).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.Priority).HasDefaultValue(1);
            entity.Property(e => e.ReturnCount).HasDefaultValue(0);
            entity.Property(e => e.Weight).HasDefaultValue(1.0);
        });

        modelBuilder.Entity<DUAN_QUANLYCONGVIEC_LICHSU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC071CD993FE");

            entity.ToTable("DUAN_QUANLYCONGVIEC_LICHSU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.CreatedDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_QUANLYCONGVIEC_LOAICONGVIEC>(entity =>
        {
            entity.ToTable("DUAN_QUANLYCONGVIEC_LOAICONGVIEC");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<DUAN_QUANLYCONGVIEC_LOI>(entity =>
        {
            entity.ToTable("DUAN_QUANLYCONGVIEC_LOI");

            entity.HasIndex(e => e.ChiTietCongViecId, "IX_DUAN_QUANLYCONGVIEC_LOI_ChiTietCongViecId");

            entity.HasIndex(e => e.CongViecId, "IX_DUAN_QUANLYCONGVIEC_LOI_CongViecId");

            entity.HasIndex(e => new { e.NguoiKiemTraId, e.TrangThaiXuLyId, e.IsDeleted }, "IX_DUAN_QUANLYCONGVIEC_LOI_NguoiKiemTraId");

            entity.HasIndex(e => new { e.NguoiXuLyLoiId, e.TrangThaiXuLyId, e.IsDeleted }, "IX_DUAN_QUANLYCONGVIEC_LOI_NguoiXuLyLoiId");

            entity.HasIndex(e => e.ParentLoiId, "IX_DUAN_QUANLYCONGVIEC_LOI_ParentLoiId");

            entity.HasIndex(e => new { e.TrangThaiXuLyId, e.LoaiKetQuaId, e.IsDeleted }, "IX_DUAN_QUANLYCONGVIEC_LOI_TrangThaiXuLyId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.HanXuLy).HasColumnType("datetime");
            entity.Property(e => e.KetQuaDanhGia).HasMaxLength(1000);
            entity.Property(e => e.LanXuLy).HasDefaultValue(1);
            entity.Property(e => e.LoaiKetQuaId).HasDefaultValue(1);
            entity.Property(e => e.NgayChuyenLoi).HasColumnType("datetime");
            entity.Property(e => e.NgayChuyenTest).HasColumnType("datetime");
            entity.Property(e => e.NgayDuyet).HasColumnType("datetime");
            entity.Property(e => e.NgayFix).HasColumnType("datetime");
            entity.Property(e => e.NgayHoanTat).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayTest).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
            entity.Property(e => e.TrangThaiXuLyId).HasDefaultValue(1);
            entity.Property(e => e.YeuCauFix).HasMaxLength(500);
            entity.Property(e => e.YeuCauTest).HasMaxLength(500);

            entity.HasOne(d => d.NguoiDuyet).WithMany(p => p.DUAN_QUANLYCONGVIEC_LOINguoiDuyets)
                .HasForeignKey(d => d.NguoiDuyetId)
                .HasConstraintName("FK_DUAN_QUANLYCONGVIEC_LOI_NguoiDuyetId");

            entity.HasOne(d => d.NguoiKiemTra).WithMany(p => p.DUAN_QUANLYCONGVIEC_LOINguoiKiemTras)
                .HasForeignKey(d => d.NguoiKiemTraId)
                .HasConstraintName("FK_DUAN_QUANLYCONGVIEC_LOI_NguoiKiemTraId");

            entity.HasOne(d => d.NguoiXuLyLoi).WithMany(p => p.DUAN_QUANLYCONGVIEC_LOINguoiXuLyLois)
                .HasForeignKey(d => d.NguoiXuLyLoiId)
                .HasConstraintName("FK_DUAN_QUANLYCONGVIEC_LOI_NguoiXuLyLoiId");

            entity.HasOne(d => d.ParentLoi).WithMany(p => p.InverseParentLoi)
                .HasForeignKey(d => d.ParentLoiId)
                .HasConstraintName("FK_DUAN_QUANLYCONGVIEC_LOI_ParentLoiId");
        });

        modelBuilder.Entity<DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_QUANLYCONGVIEC_LOI_TEPDINHkEM");

            entity.ToTable("DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<DUAN_QUANLYCONGVIEC_PHANHOI>(entity =>
        {
            entity.ToTable("DUAN_QUANLYCONGVIEC_PHANHOI");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayGui).HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_QUANLYCONGVIEC_TEPDINHKEM>(entity =>
        {
            entity.ToTable("DUAN_QUANLYCONGVIEC_TEPDINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN");

            entity.HasIndex(e => new { e.GiaiDoanDuAnId, e.IsDeleted }, "IX_DUAN_QUANLYDUAN_Dashboard");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BaoHanh_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.BaoHanh_TuNgay).HasColumnType("datetime");
            entity.Property(e => e.ChuDauTu).HasMaxLength(500);
            entity.Property(e => e.DieuKienTrienKhai_BatDau).HasColumnType("datetime");
            entity.Property(e => e.DieuKienTrienKhai_DaiDienDonViGiamSat_HoVaTen).HasMaxLength(256);
            entity.Property(e => e.DieuKienTrienKhai_DaiDienDonViNhaThau_HoVaTen).HasMaxLength(256);
            entity.Property(e => e.DieuKienTrienKhai_KetThuc).HasColumnType("datetime");
            entity.Property(e => e.GiaTriHD).HasDefaultValue(0.0);
            entity.Property(e => e.HoanThanh_NgayNghiemThu).HasColumnType("datetime");
            entity.Property(e => e.KyNgay).HasColumnType("datetime");
            entity.Property(e => e.MaDuAn).HasMaxLength(50);
            entity.Property(e => e.NangLucNhaThau_BatDau).HasColumnType("datetime");
            entity.Property(e => e.NangLucNhaThau_DaiDienDonViGiamSat_HoVaTen).HasMaxLength(256);
            entity.Property(e => e.NangLucNhaThau_DaiDienDonViNhaThau_HoVaTen).HasMaxLength(256);
            entity.Property(e => e.NangLucNhaThau_KetThuc).HasColumnType("datetime");
            entity.Property(e => e.NgayBanGiao).HasColumnType("datetime");
            entity.Property(e => e.NgayBatDau).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.PhienBan).HasMaxLength(256);
            entity.Property(e => e.SoHopDong).HasMaxLength(255);
            entity.Property(e => e.TenDuAn).HasMaxLength(500);
            entity.Property(e => e.TenPhanMem).HasMaxLength(256);
            entity.Property(e => e.ThoiGianBatDau).HasColumnType("datetime");
            entity.Property(e => e.ThoiGianKetThuc).HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BAOCAOHOANTHANHHOPDONG>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_BAOCAOHOANTHANHHOPDONG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoHopDong).HasMaxLength(256);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BAOCAOKIEMTHU>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_BAOCAOKIEMTHU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoHopDong).HasMaxLength(256);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViGiamSat_HoVaTen).HasMaxLength(256);
            entity.Property(e => e.DonViNhaThau_HoVaTen).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.ThoiGianBatDau).HasColumnType("datetime");
            entity.Property(e => e.ThoiGianKetThuc).HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUON>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DUAN_QUANLYDUAN_BIENBIENBANGIAOMANGUON");

            entity.ToTable("DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUON");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.ThoiGian).HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUON_THANHPHANTHAMGIum>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DUAN_QUANLYDUAN_BIENBIENBANGIAOMANGUON_THANHPHANTHAMGIA");

            entity.ToTable("DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.HoVaTen).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SapXep).HasDefaultValue(0);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BIENBANNGHIEMTHU>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_BIENBANNGHIEMTHU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.ThoiGianKiemThu_BatDau).HasColumnType("datetime");
            entity.Property(e => e.ThoiGianKiemThu_KetThuc).HasColumnType("datetime");
            entity.Property(e => e.ThoiGianNghiemThu_BatDau).HasColumnType("datetime");
            entity.Property(e => e.ThoiGianNghiemThu_KetThuc).HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.ThoiGianBatDau).HasColumnType("datetime");
            entity.Property(e => e.ThoiGianKetThuc).HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIum>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.HoVaTen).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SapXep).HasDefaultValue(0);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIum>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.HoVaTen).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SapXep).HasDefaultValue(0);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BIENBANXACNHANHDSD>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_BIENBANXACNHANHDSD");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.ThoiGian).HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_BIENBANXACNHANHDSD_THANHPHANTHAMGIum>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_BIENBANXACNHANHDSD_THANHPHANTHAMGIA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.HoVaTen).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SapXep).HasDefaultValue(0);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMAT>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMAT");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BaoCao).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.PhienBan)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.TenPhanMem).HasMaxLength(256);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMAT_MOITRUONG>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMAT_MOITRUONG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DiaChiIP)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenMayChu).HasMaxLength(256);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoHopDong).HasMaxLength(256);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_DIEUKIENTRIENKHAI>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_DIEUKIENTRIENKHAI");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_EXT>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC079288379B");

            entity.ToTable("DUAN_QUANLYDUAN_EXT");

            entity.HasIndex(e => e.DuAnId, "IX_DUAN_QUANLYDUAN_EXT_DuAnId");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Ext2).HasMaxLength(32);
            entity.Property(e => e.Ext3).HasMaxLength(12);
            entity.Property(e => e.Ext4).HasMaxLength(16);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.TieuDe).HasMaxLength(255);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoHopDong).HasMaxLength(256);
            entity.Property(e => e.ThoiGianBatDau).HasColumnType("datetime");
            entity.Property(e => e.ThoiGianKetThuc).HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoHopDong).HasMaxLength(256);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_KEHOACHXAYDUNG>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_KEHOACHXAYDUNG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.STT)
                .HasMaxLength(10)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoHopDong).HasMaxLength(256);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.CachGoi).HasComment("0: Ông, 1: Bà");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_PHANCONGNHANSU>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_PHANCONGNHANSU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_THANHPHANTHAMGIA_DAIDIENDONVI>(entity =>
        {
            entity
                .HasNoKey()
                .ToTable("DUAN_QUANLYDUAN_THANHPHANTHAMGIA_DAIDIENDONVI");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_THANHPHANTHAMGIum>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_THANHPHANTHAMGIA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.CachGoi).HasComment("0: Ông, 1: Bà");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DUAN_QUANLYDUAN_VATTUTHITBIPHANMEM");

            entity.ToTable("DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViGiamSat_HoVaTen).HasMaxLength(256);
            entity.Property(e => e.DonViNhaThau_HoVaTen).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.ThoiGianBatDau).HasColumnType("datetime");
            entity.Property(e => e.ThoiGianKetThuc).HasColumnType("datetime");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM_DOITUONGKIEMTRA>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM_DOITUONGKIEMTRA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYVANBAN>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DM_QUANLYVANBAN");

            entity.ToTable("DUAN_QUANLYVANBAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayNhan).HasColumnType("datetime");
            entity.Property(e => e.NgayPhatHanh).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.SoVanBan)
                .HasMaxLength(500)
                .IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYVANBAN_TEPDINHKEM>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_DM_QUANLYVANBAN_TEPDINHKEM");

            entity.ToTable("DUAN_QUANLYVANBAN_TEPDINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<DUAN_THONGBAO_NHACVIEC>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_THO__3214EC07AE1A7AD3");

            entity.ToTable("DUAN_THONGBAO_NHACVIEC");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.LoaiNhac).HasMaxLength(50);
            entity.Property(e => e.MucDo).HasMaxLength(20);
            entity.Property(e => e.NgayDoc).HasColumnType("datetime");
            entity.Property(e => e.NgayNhac)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.TieuDe).HasMaxLength(500);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<HETHONG_THONGBAO>(entity =>
        {
            entity.ToTable("HETHONG_THONGBAO");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TieuDe).HasMaxLength(500);
        });

        modelBuilder.Entity<HETHONG_THONGBAO_TEPDINHKEM>(entity =>
        {
            entity.ToTable("HETHONG_THONGBAO_TEPDINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<HR_BANGCHAMCONG_THANG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_BANGC__3214EC076026A8BF");

            entity.ToTable("HR_BANGCHAMCONG_THANG");

            entity.HasIndex(e => new { e.Nam, e.Thang, e.NhanSuId }, "IX_HR_BANGCHAMCONG_THANG_NAM_THANG_NHANSU")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.NhanSuId, e.Nam, e.Thang }, "UQ_HR_BANGCHAMCONG_THANG").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.SoGioOtLe).HasColumnType("decimal(10, 2)");
            entity.Property(e => e.SoGioOtNghi).HasColumnType("decimal(10, 2)");
            entity.Property(e => e.SoGioOtThuong).HasColumnType("decimal(10, 2)");
            entity.Property(e => e.SoNgayCongChuan)
                .HasDefaultValue(23m)
                .HasColumnType("decimal(10, 2)");
            entity.Property(e => e.SoNgayCongThucTe).HasColumnType("decimal(10, 2)");
            entity.Property(e => e.SoNgayNghiLe).HasColumnType("decimal(10, 2)");
            entity.Property(e => e.SoNgayPhepKhongLuong).HasColumnType("decimal(10, 2)");
            entity.Property(e => e.SoNgayPhepNam).HasColumnType("decimal(10, 2)");
        });

        modelBuilder.Entity<HR_BANGLUONG_CHITIET>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_BANGL__3214EC0729F6340A");

            entity.ToTable("HR_BANGLUONG_CHITIET");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.DonGia).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.Loai).HasMaxLength(50);
            entity.Property(e => e.MaKhoan).HasMaxLength(100);
            entity.Property(e => e.SoLuong).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.SoTien).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TenKhoan).HasMaxLength(255);
        });

        modelBuilder.Entity<HR_BANGLUONG_THANG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_BANGL__3214EC07EB404E1C");

            entity.ToTable("HR_BANGLUONG_THANG");

            entity.HasIndex(e => new { e.Nam, e.Thang, e.NhanSuId }, "IX_HR_BANGLUONG_THANG_NAM_THANG_NHANSU")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.NhanSuId, e.Nam, e.Thang }, "UQ_HR_BANGLUONG_THANG").IsUnique();

            entity.HasIndex(e => new { e.NhanSuId, e.Nam, e.Thang }, "UX_HR_BANGLUONG_THANG_NhanSu_Nam_Thang")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.BhtnNlD).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.BhxhNlD).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.BhytNlD).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.CongDoanNlD).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.KhauTruKhac).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.KpiAmount).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.KpiBaseAmount).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.KpiFactor).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.LuongHopDong).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.LuongTheoNgayCong).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.LuongTinhLuong).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.NgayChotLuong).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiChotLuong).HasMaxLength(256);
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.OvertimeAmount).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.PhuCapAnTrua).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.PhuCapChuyenCan).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.PhuCapCongTacPhiThuongXuyen).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.PhuCapDienThoai).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.PhuCapDocHai).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.PhuCapKhac).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.PhuCapVanPhongPham).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.PhuCapXangXe).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.SoNgayCongChuan)
                .HasDefaultValue(23m)
                .HasColumnType("decimal(10, 2)");
            entity.Property(e => e.SoNgayCongThucTe).HasColumnType("decimal(10, 2)");
            entity.Property(e => e.TamUng).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.ThuNhapChiuThue).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.ThuNhapTinhThue).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.ThucLinh).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.ThueTncn).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.ThuongKhac).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TongBaoHiemNlD).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TongThuNhap).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TrangThaiDuyet).HasDefaultValue(1);
        });

        modelBuilder.Entity<HR_CAUHINH_BAOHIEM>(entity =>
        {
            entity.ToTable("HR_CAUHINH_BAOHIEM");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .HasDefaultValue("system");
            entity.Property(e => e.TyLeBhKhauTru)
                .HasDefaultValue(10.50m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhtnDv)
                .HasDefaultValue(1.0000m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhtnNld)
                .HasDefaultValue(1.0000m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhxhDv)
                .HasDefaultValue(17.5000m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhxhNld)
                .HasDefaultValue(8.0000m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhytDv)
                .HasDefaultValue(3.0000m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhytNld)
                .HasDefaultValue(1.5000m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeKpcdDv)
                .HasDefaultValue(2.0000m)
                .HasColumnType("decimal(18, 4)");
        });

        modelBuilder.Entity<HR_CAUHINH_LUONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_CAUHI__3214EC0780ECDBE9");

            entity.ToTable("HR_CAUHINH_LUONG", tb => tb.HasTrigger("trg_NK_HR_CAUHINH_LUONG"));   // [01/12] nhật ký thay đổi tham số lương

            entity.HasIndex(e => new { e.Nam, e.Thang }, "IX_HR_CAUHINH_LUONG_NAM_THANG")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.Nam, e.Thang }, "UQ_HR_CAUHINH_LUONG_NAM_THANG")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.ChuyenCanMacDinh).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.GiamTruBanThan).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.GiamTruNguoiPhuThuoc).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.HeSoOtNgayLe).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.HeSoOtNgayNghi).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.HeSoOtNgayThuong).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.LuongCoSo).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.LuongToiThieuVung).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .HasDefaultValue("system");
            entity.Property(e => e.SoNgayCongChuan).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TyLeBhtnDv).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhtnNld).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhxhDv).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhxhNld).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhytDv).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhytNld).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeKpcdDv).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeThuViec).HasColumnType("decimal(18, 4)");
        });

        modelBuilder.Entity<HR_CAUHINH_LUONG_HESO>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_CAUHI__3214EC07A3210000");

            entity.ToTable("HR_CAUHINH_LUONG_HESO");

            entity.HasIndex(e => new { e.CauHinhLuongId, e.ChucVuId, e.NhomHeSo }, "IX_HR_CAUHINH_LUONG_HESO_CFG_CHUCVU_NHOM");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.GiaTri).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.MaHeSo).HasMaxLength(100);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NhomHeSo).HasMaxLength(100);
            entity.Property(e => e.TenHeSo).HasMaxLength(255);
        });

        modelBuilder.Entity<HR_CAUHINH_THANGCONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_CAUHI__3214EC07FB8FCAF6");

            entity.ToTable("HR_CAUHINH_THANGCONG");

            entity.HasIndex(e => new { e.Nam, e.Thang, e.ChinhSachNgayCongId }, "UX_HR_CAUHINH_THANGCONG")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.MaChinhSach).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.SoCongTheoLich).HasColumnType("decimal(10, 2)");
            entity.Property(e => e.SoNgayCongChuan).HasColumnType("decimal(10, 2)");
            entity.Property(e => e.SoNgayLamBu).HasColumnType("decimal(10, 2)");
            entity.Property(e => e.SoNgayNghiBu).HasColumnType("decimal(10, 2)");
            entity.Property(e => e.SoNgayNghiLe).HasColumnType("decimal(10, 2)");
            entity.Property(e => e.TenChinhSach).HasMaxLength(255);
        });

        modelBuilder.Entity<HR_CHITAMUNG_NHANSU>(entity =>
        {
            entity.ToTable("HR_CHITAMUNG_NHANSU");

            entity.HasIndex(e => new { e.Nam, e.Thang, e.IsDeleted }, "IX_HR_CHITAMUNG_NHANSU_NamThang");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.ChiTietThanhToan).HasMaxLength(1000);
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NganHangThuHuong).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.SoTaiKhoan).HasMaxLength(50);
            entity.Property(e => e.SoTien).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TenDonViThuHuong).HasMaxLength(500);
        });

        modelBuilder.Entity<HR_CONGTHUC_LUONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_CONGT__3214EC073A16B81E");

            entity.ToTable("HR_CONGTHUC_LUONG");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MaCongThuc).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .HasDefaultValue("system");
            entity.Property(e => e.TenCongThuc).HasMaxLength(250);
        });

        modelBuilder.Entity<HR_DM_CHINHSACH_NGAYCONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_DM_CH__3214EC0719295667");

            entity.ToTable("HR_DM_CHINHSACH_NGAYCONG");

            entity.HasIndex(e => e.MaChinhSach, "UX_HR_DM_CHINHSACH_NGAYCONG_Ma")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.ChuNhat).HasColumnType("decimal(4, 2)");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MaChinhSach).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.TenChinhSach).HasMaxLength(255);
            entity.Property(e => e.Thu2)
                .HasDefaultValue(1m)
                .HasColumnType("decimal(4, 2)");
            entity.Property(e => e.Thu3)
                .HasDefaultValue(1m)
                .HasColumnType("decimal(4, 2)");
            entity.Property(e => e.Thu4)
                .HasDefaultValue(1m)
                .HasColumnType("decimal(4, 2)");
            entity.Property(e => e.Thu5)
                .HasDefaultValue(1m)
                .HasColumnType("decimal(4, 2)");
            entity.Property(e => e.Thu6)
                .HasDefaultValue(1m)
                .HasColumnType("decimal(4, 2)");
            entity.Property(e => e.Thu7).HasColumnType("decimal(4, 2)");
        });

        modelBuilder.Entity<HR_DM_MUCLUONG_COSO>(entity =>
        {
            entity.ToTable("HR_DM_MUCLUONG_COSO", tb => tb.HasTrigger("trg_NK_HR_DM_MUCLUONG_COSO"));   // [01/12] nhật ký thay đổi tham số lương

            entity.HasIndex(e => e.TuNgay, "UX_HR_DM_MUCLUONG_COSO_TuNgay")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CanCuPhapLy).HasMaxLength(255);
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MucLuongCoSo).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .HasDefaultValue("system");
        });

        modelBuilder.Entity<HR_DM_NGAYNGHI_LE>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_DM_NG__3214EC07C955E8AE");

            entity.ToTable("HR_DM_NGAYNGHI_LE");

            entity.HasIndex(e => new { e.Ngay, e.LoaiNgay }, "UX_HR_DM_NGAYNGHI_LE")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.TenNgay).HasMaxLength(255);
        });

        modelBuilder.Entity<HR_DM_PHUCAP>(entity =>
        {
            entity.ToTable("HR_DM_PHUCAP");

            entity.HasIndex(e => e.MaPhuCap, "UQ_HR_DM_PHUCAP_MaPhuCap").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MaPhuCap).HasMaxLength(50);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .HasDefaultValue("system");
            entity.Property(e => e.TenPhuCap).HasMaxLength(255);
        });

        modelBuilder.Entity<HR_DM_PHUCAP_DINHMUC>(entity =>
        {
            entity.ToTable("HR_DM_PHUCAP_DINHMUC");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.DonViTinh).HasDefaultValue(1);
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.IsTinhTheoNgayCong).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .HasDefaultValue("system");
            entity.Property(e => e.SoTien).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TenGoi).HasMaxLength(255);
            entity.Property(e => e.TyLe).HasColumnType("decimal(18, 4)");

            entity.HasOne(d => d.PhuCap).WithMany(p => p.HR_DM_PHUCAP_DINHMUCs)
                .HasForeignKey(d => d.PhuCapId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_HR_DM_PHUCAP_DINHMUC_PHUCAP");
        });

        modelBuilder.Entity<HR_DM_THANGBANG_LUONG_BAC>(entity =>
        {
            entity.ToTable("HR_DM_THANGBANG_LUONG_BAC");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.GiaTriBac).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .HasDefaultValue("system");
            entity.Property(e => e.TenBac).HasMaxLength(100);

            entity.HasOne(d => d.VTVL).WithMany(p => p.HR_DM_THANGBANG_LUONG_BACs)
                .HasForeignKey(d => d.VTVLId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_HR_DM_THANGBANG_LUONG_BAC_VTVL");
        });

        modelBuilder.Entity<HR_DM_THANGBANG_LUONG_VTVL>(entity =>
        {
            entity.ToTable("HR_DM_THANGBANG_LUONG_VTVL");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Bac1).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MaVTVL).HasMaxLength(100);
            entity.Property(e => e.MucTangMoiBac).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .HasDefaultValue("system");
            entity.Property(e => e.SoBacLuong).HasDefaultValue(7);
            entity.Property(e => e.SoNamXetNangBac).HasDefaultValue(3);
            entity.Property(e => e.TenVTVL).HasMaxLength(500);
        });

        modelBuilder.Entity<HR_KHAUTRU_GIACANH>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_KHAUT__3214EC0751224554");

            entity.ToTable("HR_KHAUTRU_GIACANH");

            entity.HasIndex(e => new { e.Nam, e.Thang, e.NhanSuId }, "IX_HR_KHAUTRU_GIACANH_NAM_THANG_NHANSU")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.NhanSuId, e.Nam, e.Thang }, "UQ_HR_KHAUTRU_GIACANH").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GiamTruBanThan)
                .HasDefaultValue(11000000m)
                .HasColumnType("decimal(18, 2)");
            entity.Property(e => e.GiamTruKhac).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.GiamTruNguoiPhuThuoc)
                .HasDefaultValue(4400000m)
                .HasColumnType("decimal(18, 2)");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
        });

        modelBuilder.Entity<HR_KHOAN_NGAYNGHI_TANGTHEM_THANG>(entity =>
        {
            entity.ToTable("HR_KHOAN_NGAYNGHI_TANGTHEM_THANG");

            entity.HasIndex(e => new { e.NhanSuId, e.Nam, e.Thang }, "UQ_HR_KHOAN_NGAYNGHI_TANGTHEM_THANG").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.SoTien).HasColumnType("decimal(18, 2)");
        });

        modelBuilder.Entity<HR_LUONGCOBAN>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_LUONG__3214EC0729187B86");

            entity.ToTable("HR_LUONGCOBAN");

            entity.HasIndex(e => new { e.TuNgay, e.DenNgay }, "IX_HR_LUONGCOBAN_THOIGIAN").IsDescending(true, false);

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MucLuongCoBan).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .HasDefaultValue("system");
        });

        modelBuilder.Entity<HR_LUONGKHOAN_THANG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_LUONG__3214EC0701B7E942");

            entity.ToTable("HR_LUONGKHOAN_THANG", tb => tb.HasTrigger("trg_NK_HR_LUONGKHOAN_THANG"));   // [01/12] nhật ký thay đổi tham số lương

            entity.HasIndex(e => new { e.NhanSuId, e.Nam, e.Thang }, "IX_HR_LUONGKHOAN_THANG_UNIQUE")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MucTienCongKhoan).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.NgayNghiTangThem).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayTinhLuong).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiTinhLuong).HasMaxLength(256);
            entity.Property(e => e.SoNgayCong).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.SoNgayLamViec).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.SoNgayLamViecQuyDinh).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.ThanhTien).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TongThucLanh).HasColumnType("decimal(18, 2)");
        });

        modelBuilder.Entity<HR_NHANSU_NGAYLAMVIEC_THANG>(entity =>
        {
            entity.ToTable("HR_NHANSU_NGAYLAMVIEC_THANG");

            entity.HasIndex(e => new { e.NhanSuId, e.Nam, e.Thang }, "UX_HR_NHANSU_NGAYLAMVIEC_THANG_NhanSu_Thang")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.LyDoDieuChinh).HasMaxLength(1000);
            entity.Property(e => e.LyDoMoKhoa).HasMaxLength(1000);
            entity.Property(e => e.NgayChotCong).HasColumnType("datetime");
            entity.Property(e => e.NgayChotLuong).HasColumnType("datetime");
            entity.Property(e => e.NgayMoKhoa).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiChotCong).HasMaxLength(256);
            entity.Property(e => e.NguoiChotLuong).HasMaxLength(256);
            entity.Property(e => e.NguoiMoKhoa).HasMaxLength(256);
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.SoGioTieuChuan).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.SoNgayDieuChinh).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.SoNgayLamViecNhanSu).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.SoNgayLamViecQuyDinh).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.SoNgayTinhLuong)
                .HasComputedColumnSql("(isnull([SoNgayDieuChinh],[SoNgayLamViecNhanSu]))", false)
                .HasColumnType("decimal(18, 2)");
        });

        modelBuilder.Entity<HR_QUATRINH_BACLUONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_QUATR__3214EC07440FDE63");

            entity.ToTable("HR_QUATRINH_BACLUONG", tb => tb.HasTrigger("trg_NK_HR_QUATRINH_BACLUONG"));   // [01/12] nhật ký thay đổi tham số lương

            entity.HasIndex(e => new { e.NhanSuId, e.TuNgay }, "IX_HR_QUATRINH_BACLUONG_NHANSU").IsDescending(false, true);

            entity.HasIndex(e => new { e.NhanSuId, e.TuNgay, e.DenNgay }, "IX_HR_QUATRINH_BACLUONG_NHANSU_ACTIVE").IsDescending(false, true, false);

            entity.HasIndex(e => new { e.NhanSuId, e.TuNgay, e.DenNgay }, "IX_HR_QUATRINH_BACLUONG_NhanSu_TuNgay").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.BacLuongText).HasMaxLength(50);
            entity.Property(e => e.HeSoLuong).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.LoaiDieuChinh).HasDefaultValue(1);
            entity.Property(e => e.LyDo).HasMaxLength(1000);
            entity.Property(e => e.MucLuongApDung).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.MucLuongCoSo).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.TenCongThuc).HasMaxLength(250);
            entity.Property(e => e.TrangThai).HasDefaultValue(1);
        });

        modelBuilder.Entity<HR_TANGCA_THANG>(entity =>
        {
            entity.ToTable("HR_TANGCA_THANG");

            entity.HasIndex(e => new { e.NhanSuId, e.Nam, e.Thang }, "UX_HR_TANGCA_THANG_NhanSu_Nam_Thang")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MucLuongCB).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.MucLuongGio).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.NgayDuyet).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiDuyet).HasMaxLength(256);
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.SoGioOT).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.SoGioOTWeekend).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.SoNgayCongChuan).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TangThemOTThuong).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TangThemOTWeekend).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.ThanhTienOTThuong).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.ThanhTienOTWeekend).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TongTangThem).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TongThanhTien).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TongThucLanh).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TrangThaiDuyet).HasDefaultValue(1);
        });

        modelBuilder.Entity<Log>(entity =>
        {
            entity
                .HasNoKey()
                .ToTable("Log", tb => tb.HasTrigger("INSERT_Property"));

            entity.Property(e => e.Date).HasColumnType("datetime");
            entity.Property(e => e.Id).ValueGeneratedOnAdd();
            entity.Property(e => e.IpAddress)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.Level)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.Logger)
                .HasMaxLength(255)
                .IsUnicode(false);
            entity.Property(e => e.Message).HasMaxLength(4000);
            entity.Property(e => e.Thread)
                .HasMaxLength(255)
                .IsUnicode(false);
            entity.Property(e => e.UserName)
                .HasMaxLength(50)
                .IsUnicode(false);
        });

        modelBuilder.Entity<NGHIEPVU_HOSOMAU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_NGHIEPVU_HOSOMAU_1");

            entity.ToTable("NGHIEPVU_HOSOMAU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<NGHIEPVU_HOSOMAU_BIEUMAU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_HOSOMAU_TEPDINHKEM");

            entity.ToTable("NGHIEPVU_HOSOMAU_BIEUMAU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.TenBieuMau).HasMaxLength(500);
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<NS_LAMVIECTAINHA>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_NS_LamViecTaiNha");

            entity.ToTable("NS_LAMVIECTAINHA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayDuyet).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiDuyet)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.ThoiGian).HasColumnType("datetime");
            entity.Property(e => e.TrangThaiDuyetId).HasComment("0: Chưa gửi, 1: Chờ duyệt, 2: Đã duyệt, 3: Không duyệt");
        });

        modelBuilder.Entity<NS_NGHIPHEP>(entity =>
        {
            entity.ToTable("NS_NGHIPHEP");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DenNgay).HasColumnType("datetime");
            entity.Property(e => e.NgayDuyet).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiDuyet)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TrangThaiDuyetId).HasComment("0: Chưa duyệt, 1: ChoDuyet, 2: Đã duyệt, 3: Không duyệt");
            entity.Property(e => e.TuNgay).HasColumnType("datetime");
        });

        modelBuilder.Entity<PHANQUYEN>(entity =>
        {
            entity.ToTable("PHANQUYEN");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.ControllerName)
                .HasMaxLength(50)
                .IsUnicode(false);
        });

        modelBuilder.Entity<PHANQUYEN_NHOMQUYEN>(entity =>
        {
            entity.ToTable("PHANQUYEN_NHOMQUYEN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Icon)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<QLBH_BANHANG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_QLBH_BANGHANG");

            entity.ToTable("QLBH_BANHANG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayBan).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiBan).HasMaxLength(500);
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<QLBH_BANHANG_CHITIET>(entity =>
        {
            entity.ToTable("QLBH_BANHANG_CHITIET");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<QLBH_BANHANG_CHITIET_SOLUONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__QLBH_BAN__CC3A9CE85CF092CA");

            entity.ToTable("QLBH_BANHANG_CHITIET_SOLUONG");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<QLBH_PHIEUNHAP>(entity =>
        {
            entity.ToTable("QLBH_PHIEUNHAP");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayNhap).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiNhap).HasMaxLength(500);
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<QLBH_PHIEUNHAP_CHITIET>(entity =>
        {
            entity.ToTable("QLBH_PHIEUNHAP_CHITIET");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<QUANLYDENGHITHANHTOAN_DINHKEM>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__QUANLYDE__3214EC078612D084");

            entity.ToTable("QUANLYDENGHITHANHTOAN_DINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.MoRong).HasMaxLength(250);
            entity.Property(e => e.TenTapTin).HasMaxLength(500);
        });

        modelBuilder.Entity<QUANLYDUAN_NGUOIDUNG>(entity =>
        {
            entity.ToTable("QUANLYDUAN_NGUOIDUNG");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<QUANLYTAMUNG_DINHKEM>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__QUANLYTA__3214EC0764930134");

            entity.ToTable("QUANLYTAMUNG_DINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.MoRong).HasMaxLength(250);
            entity.Property(e => e.TenTapTin).HasMaxLength(500);
        });

        modelBuilder.Entity<QUANLYTHANHTOANTAMUNG_DINHKEM>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__QUANLYTH__3214EC07C055E874");

            entity.ToTable("QUANLYTHANHTOANTAMUNG_DINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.MoRong).HasMaxLength(250);
            entity.Property(e => e.TenTapTin).HasMaxLength(500);
        });

        modelBuilder.Entity<SYS_BLOCKIP>(entity =>
        {
            entity.HasKey(e => e.Ip).HasName("PK_SYS_BLOCKIP_1");

            entity.ToTable("SYS_BLOCKIP");

            entity.Property(e => e.Ip).HasMaxLength(100);
        });

        modelBuilder.Entity<SYS_CONFIG>(entity =>
        {
            entity.ToTable("SYS_CONFIG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Email).HasMaxLength(200);
            entity.Property(e => e.Host).HasMaxLength(200);
            entity.Property(e => e.NgayNhapViecToiDa).HasDefaultValue(0);
            entity.Property(e => e.Password).HasMaxLength(200);
        });

        modelBuilder.Entity<SYS_DOUUTIENNOIDUNGYEUCAU>(entity =>
        {
            entity.ToTable("SYS_DOUUTIENNOIDUNGYEUCAU");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<SYS_EMAIL>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_SYS_EMAIL_1");

            entity.ToTable("SYS_EMAIL");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Sender).HasMaxLength(200);
        });

        modelBuilder.Entity<SYS_LOAIPHIEUTAICHINH>(entity =>
        {
            entity.ToTable("SYS_LOAIPHIEUTAICHINH");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<SYS_MENU>(entity =>
        {
            entity.HasKey(e => e.ControllerName).HasName("PK_PHANQUYEN_QUYEN");

            entity.ToTable("SYS_MENU");

            entity.Property(e => e.ControllerName)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.Action)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.Controller)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.IsShowMenu).HasDefaultValue(true);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<SYS_PHUONGXA>(entity =>
        {
            entity.ToTable("SYS_PHUONGXA");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Ma).HasMaxLength(100);
            entity.Property(e => e.MaLienThong).HasMaxLength(100);
            entity.Property(e => e.MoTa).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(50);
            entity.Property(e => e.NguoiTao).HasMaxLength(50);
            entity.Property(e => e.NguoiXoa).HasMaxLength(50);
            entity.Property(e => e.Ten).HasMaxLength(300);
        });

        modelBuilder.Entity<SYS_QUANHUYEN>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_QuanH__3214EC2705890FDD");

            entity.ToTable("SYS_QUANHUYEN");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Ma).HasMaxLength(100);
            entity.Property(e => e.MaLienThong).HasMaxLength(100);
            entity.Property(e => e.MoTa).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(50);
            entity.Property(e => e.NguoiTao).HasMaxLength(50);
            entity.Property(e => e.NguoiXoa).HasMaxLength(50);
            entity.Property(e => e.Ten).HasMaxLength(300);
        });

        modelBuilder.Entity<SYS_SERCURITYCONFIG>(entity =>
        {
            entity.ToTable("SYS_SERCURITYCONFIG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BackupPath).HasMaxLength(1000);
            entity.Property(e => e.BackupTime).HasComment("Thời gian sao lưu cơ sở dữ liệu (theo ngày)");
            entity.Property(e => e.LogTime).HasComment("Thời gian lưu nhật ký (theo ngày)");
            entity.Property(e => e.Login_TimeFail)
                .HasDefaultValue(5)
                .HasComment("Số lần đăng nhập ko thành công");
            entity.Property(e => e.Password_MinLength).HasDefaultValue(6);
            entity.Property(e => e.Password_TimeChange).HasComment("Thời gian cần đổi mật khẩu (theo ngày)");
            entity.Property(e => e.TimeOutSession)
                .HasDefaultValue(120)
                .HasComment("Thời gian chờ phiên làm việc (theo phút)");
        });

        modelBuilder.Entity<SYS_TINHTHANH>(entity =>
        {
            entity.ToTable("SYS_TINHTHANH");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Ma).HasMaxLength(100);
            entity.Property(e => e.MaLienThong).HasMaxLength(100);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(50);
            entity.Property(e => e.NguoiTao).HasMaxLength(50);
            entity.Property(e => e.NguoiXoa).HasMaxLength(50);
            entity.Property(e => e.Ten).HasMaxLength(300);
        });

        modelBuilder.Entity<SYS_TINHTRANGNOIDUNGYEUCAU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_SYS_TRANGTHAINOIDUNGYEUCAU");

            entity.ToTable("SYS_TINHTRANGNOIDUNGYEUCAU");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<SYS_TRANGTHAICONGVIEC>(entity =>
        {
            entity
                .HasNoKey()
                .ToTable("SYS_TRANGTHAICONGVIEC");

            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<SYS_VAITROTHANHPHANTHAMGIAPHIEUTAICHINH>(entity =>
        {
            entity.ToTable("SYS_VAITROTHANHPHANTHAMGIAPHIEUTAICHINH");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<TAICHINH_QUANLYCHI>(entity =>
        {
            entity.ToTable("TAICHINH_QUANLYCHI");

            entity.HasIndex(e => new { e.DuAnId, e.NgayChungTu, e.NgayTao, e.IsDeleted, e.IsDuyet, e.LoaiPhieuThuId, e.NguoiDuyetId, e.NguoiXacNhanId }, "IX_TAICHINH_QUANLYCHI_Dashboard");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsDuyet).HasDefaultValue(false);
            entity.Property(e => e.IsHoaDonVAT).HasDefaultValue(false);
            entity.Property(e => e.LoaiPhieuThuId).HasComment("1 - Chứng từ, 2 - Tạm ứng, 3 - Thanh toán tạm ứng, 4 - Đề nghị thanh toán");
            entity.Property(e => e.MaPhieuThu).HasMaxLength(50);
            entity.Property(e => e.NgayChungTu).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayThu).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.SoPhieu).HasMaxLength(256);
            entity.Property(e => e.ThanhToanChuyenKhoan).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.ThanhToanTienMat).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.TongTien).HasColumnType("decimal(18, 0)");
        });

        modelBuilder.Entity<TAICHINH_QUANLYCHI_CHITIET>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__TAICHINH__3214EC07F510D39C");

            entity.ToTable("TAICHINH_QUANLYCHI_CHITIET");

            entity.HasIndex(e => e.PhieuChiId, "IX_TAICHINH_QUANLYCHI_CHITIET_PhieuChiId");

            entity.Property(e => e.Id).HasDefaultValueSql("(newsequentialid())");
            entity.Property(e => e.SoTien).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.TaiKhoanNganHang)
                .HasMaxLength(50)
                .IsUnicode(false);
        });

        modelBuilder.Entity<TAICHINH_QUANLYCHI_DINHKEM>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__TAICHINH__3214EC07F9803ACE");

            entity.ToTable("TAICHINH_QUANLYCHI_DINHKEM");

            entity.Property(e => e.Id).HasDefaultValueSql("(newsequentialid())");
            entity.Property(e => e.MoRong).HasMaxLength(250);
            entity.Property(e => e.TenTapTin).HasMaxLength(500);
        });

        modelBuilder.Entity<TAICHINH_QUANLYCHI_LICHSU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__TAICHINH__3214EC07F09A0816");

            entity.ToTable("TAICHINH_QUANLYCHI_LICHSU");

            entity.Property(e => e.Id).HasDefaultValueSql("(newsequentialid())");
            entity.Property(e => e.Action).HasMaxLength(50);
            entity.Property(e => e.LyDoTraVe).HasMaxLength(500);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
        });

        modelBuilder.Entity<TAICHINH_QUANLYTHU>(entity =>
        {
            entity.ToTable("TAICHINH_QUANLYTHU");

            entity.HasIndex(e => new { e.DuAnId, e.NgayChungTu, e.NgayTao, e.IsDeleted, e.IsDuyet, e.NguoiDuyetId, e.NguoiXacNhanId }, "IX_TAICHINH_QUANLYTHU_Dashboard");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsDuyet).HasDefaultValue(false);
            entity.Property(e => e.IsHoaDonVAT).HasDefaultValue(false);
            entity.Property(e => e.NgayChungTu).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.SoPhieu).HasMaxLength(256);
            entity.Property(e => e.TongThu).HasColumnType("decimal(18, 0)");
        });

        modelBuilder.Entity<TAICHINH_QUANLYTHU_CHITIET>(entity =>
        {
            entity.ToTable("TAICHINH_QUANLYTHU_CHITIET");

            entity.HasIndex(e => e.PhieuThuId, "IX_TAICHINH_QUANLYTHU_CHITIET_PhieuThuId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.ClientPhuongThucThanhToan).HasComment("1: tiền mặt, 2: chuyển khoản");
            entity.Property(e => e.SoTien).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.TaiKhoanNganHang)
                .HasMaxLength(25)
                .IsUnicode(false);
        });

        modelBuilder.Entity<TAICHINH_QUANLYTHU_DINHKEM>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__TAICHINH__3214EC07A1745A4A");

            entity.ToTable("TAICHINH_QUANLYTHU_DINHKEM");

            entity.Property(e => e.Id).HasDefaultValueSql("(newsequentialid())");
            entity.Property(e => e.MoRong).HasMaxLength(250);
            entity.Property(e => e.TenTapTin).HasMaxLength(500);
        });

        modelBuilder.Entity<TAICHINH_QUANLYTHU_LICHSU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__TAICHINH__3214EC076919E104");

            entity.ToTable("TAICHINH_QUANLYTHU_LICHSU");

            entity.Property(e => e.Id).HasDefaultValueSql("(newsequentialid())");
            entity.Property(e => e.Action).HasMaxLength(50);
            entity.Property(e => e.LyDoTraVe).HasMaxLength(500);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
        });

        modelBuilder.Entity<TAICHINH_QUYTRINHXULYPHIEUTAICHINH>(entity =>
        {
            entity.ToTable("TAICHINH_QUYTRINHXULYPHIEUTAICHINH");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>(entity =>
        {
            entity.ToTable("TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<TAIKHOAN>(entity =>
        {
            entity.ToTable("TAIKHOAN", tb => tb.HasTrigger("trg_TAIKHOAN_DongBoDonVi"));   // [02/12] trigger đa đơn vị (da_don_vi.sql) — thiếu khai báo thì EF lỗi khi cập nhật TAIKHOAN (đăng nhập)

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.AnhDaiDien).HasMaxLength(500);
            entity.Property(e => e.CountLoginFail).HasComment("Số lần đăng nhập sai");
            entity.Property(e => e.Email)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.GioiTinh).HasComment("0: nam, 1: nữ");
            entity.Property(e => e.HoLot).HasMaxLength(200);
            entity.Property(e => e.IsFirstLogin)
                .HasDefaultValue(false)
                .HasComment("Là đăng nhập lần đầu");
            entity.Property(e => e.Level).HasDefaultValue(1);
            entity.Property(e => e.MaNV).HasMaxLength(100);
            entity.Property(e => e.MatKhau).HasMaxLength(500);
            entity.Property(e => e.MatKhauSalt).HasMaxLength(100);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoDienThoai)
                .HasMaxLength(12)
                .IsUnicode(false);
            entity.Property(e => e.Ten).HasMaxLength(100);
            entity.Property(e => e.TimeChangePassword)
                .HasComment("Thời gian đổi mật khẩu gần nhất")
                .HasColumnType("datetime");
            entity.Property(e => e.TimeLoginFail)
                .HasComment("Thời gian đăng nhập sai gần nhất")
                .HasColumnType("datetime");
            entity.Property(e => e.UserName)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<TAIKHOAN_LOAICONGVIEC>(entity =>
        {
            entity.ToTable("TAIKHOAN_LOAICONGVIEC");

            entity.Property(e => e.Id).ValueGeneratedNever();
        });

        modelBuilder.Entity<TAIKHOAN_NGUOIQUANLY>(entity =>
        {
            entity.ToTable("TAIKHOAN_NGUOIQUANLY");

            entity.HasIndex(e => new { e.NguoiQuanLyId, e.TaiKhoanId }, "IX_TAIKHOAN_NGUOIQUANLY_QuanLy");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<TAISAN_TAISANCANXULY>(entity =>
        {
            entity.ToTable("TAISAN_TAISANCANXULY");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NgayXuLy).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TinhTrangId).HasComment("1 - Chờ xử lý, 2 - Đang xử lý, 3 - Đã xử lý");
        });

        modelBuilder.Entity<TAISAN_TAISANCANXULY_TEPDINHKEM>(entity =>
        {
            entity.ToTable("TAISAN_TAISANCANXULY_TEPDINHKEM");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<THONGBAO_NGUOIDUNG>(entity =>
        {
            entity.ToTable("THONGBAO_NGUOIDUNG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Delivered_At).HasColumnType("datetime");
            entity.Property(e => e.Read_At).HasColumnType("datetime");
        });

        modelBuilder.Entity<THONGTINNHANSU>(entity =>
        {
            entity.ToTable("THONGTINNHANSU");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CCCD).HasMaxLength(50);
            entity.Property(e => e.Email).HasMaxLength(250);
            entity.Property(e => e.HeSoLuong).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.HinhThucTraLuong).HasComment("1: Chuyển khoản 2: Tiền mặt");
            entity.Property(e => e.HoTen).HasMaxLength(500);
            entity.Property(e => e.LoaiHopDongId).HasComment("1: Thử việc 2: Xác định thời hạn 3: Không xác định thời hạn");
            entity.Property(e => e.LoaiNhanVienId).HasComment("1: Nhân viên chính thức; 2: Nhân viên khoán");
            entity.Property(e => e.MaNhanSu).HasMaxLength(50);
            entity.Property(e => e.MaSoThueCaNhan).HasMaxLength(50);
            entity.Property(e => e.NganHang).HasMaxLength(50);
            entity.Property(e => e.NgayCap).HasColumnType("datetime");
            entity.Property(e => e.NgayKetThucHopDong).HasColumnType("datetime");
            entity.Property(e => e.NgayKyHopDong).HasColumnType("datetime");
            entity.Property(e => e.NgaySinh).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayVaoCty).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.SoDienThoai).HasMaxLength(50);
            entity.Property(e => e.SoTaiKhoan).HasMaxLength(50);
            entity.Property(e => e.ThuTu).HasDefaultValue(0);
            entity.Property(e => e.TrinhDoHocVanId).HasComment("1: Tiến sĩ 2: Thạc sĩ 3: Đại học 4: Cao đẳng 5: Trung cấp");
        });

        modelBuilder.Entity<THONGTINNHANSU_PHUCAP>(entity =>
        {
            entity.ToTable("THONGTINNHANSU_PHUCAP");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
        });

        modelBuilder.Entity<THONGTINTAISAN>(entity =>
        {
            entity.ToTable("THONGTINTAISAN");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.BarCode).HasMaxLength(500);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.IsXacNhan).HasDefaultValue(false);
            entity.Property(e => e.MaTaiSan).HasMaxLength(50);
            entity.Property(e => e.NgayMua).HasColumnType("datetime");
            entity.Property(e => e.NgaySuDung).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<THONGTINTAISAN_CHUYENGIAO>(entity =>
        {
            entity.ToTable("THONGTINTAISAN_CHUYENGIAO");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiQuanLyId).HasComment("Id nhân sự");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_THONGTINTAISAN_PHANBO_TEPDINHKEM");

            entity.ToTable("THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<THONGTINTAISAN_TEPDINHKEM>(entity =>
        {
            entity.ToTable("THONGTINTAISAN_TEPDINHKEM");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<VAITRO>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_VAITRO_1");

            entity.ToTable("VAITRO");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
}
