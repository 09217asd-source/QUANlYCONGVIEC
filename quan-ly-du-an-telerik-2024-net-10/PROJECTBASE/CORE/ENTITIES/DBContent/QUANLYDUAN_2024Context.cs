using System;
using System.Collections.Generic;
using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

public partial class QUANLYDUAN_2024Context : DbContext
{
    public QUANLYDUAN_2024Context(DbContextOptions<QUANLYDUAN_2024Context> options)
        : base(options)
    {
    }

    public virtual DbSet<BANGLUONGCHINHLY> BANGLUONGCHINHLies { get; set; }

    public virtual DbSet<CHAMCONG> CHAMCONGs { get; set; }

    public virtual DbSet<CHAMCONGNHANSUCHINHLY> CHAMCONGNHANSUCHINHLies { get; set; }

    public virtual DbSet<CHAMCONGNHANSUCHINHLY_CONGVIEC> CHAMCONGNHANSUCHINHLY_CONGVIECs { get; set; }

    public virtual DbSet<CHAMCONG_DINHKEM> CHAMCONG_DINHKEMs { get; set; }

    public virtual DbSet<CHAMCONG_LICHSU> CHAMCONG_LICHSUs { get; set; }

    public virtual DbSet<CHINHLY_DULIEUCHAMCONG> CHINHLY_DULIEUCHAMCONGs { get; set; }

    public virtual DbSet<CHUYENTRANGTHAI> CHUYENTRANGTHAIs { get; set; }

    public virtual DbSet<DANGKYLICHCONGTAC> DANGKYLICHCONGTACs { get; set; }

    public virtual DbSet<DANGKYLICHCONGTAC_THANHPHAN> DANGKYLICHCONGTAC_THANHPHANs { get; set; }

    public virtual DbSet<DM_BACLUONG> DM_BACLUONGs { get; set; }

    public virtual DbSet<DM_BAOCAOCONGTAC> DM_BAOCAOCONGTACs { get; set; }

    public virtual DbSet<DM_BAOCAOCONGTAC_TEPDINHKEM> DM_BAOCAOCONGTAC_TEPDINHKEMs { get; set; }

    public virtual DbSet<DM_CALAMVIEC> DM_CALAMVIECs { get; set; }

    public virtual DbSet<DM_CHUCDANH> DM_CHUCDANHs { get; set; }

    public virtual DbSet<DM_CHUCDANH_LUONG> DM_CHUCDANH_LUONGs { get; set; }

    public virtual DbSet<DM_CHUCVU> DM_CHUCVUs { get; set; }

    public virtual DbSet<DM_CHUDAUTU> DM_CHUDAUTUs { get; set; }

    public virtual DbSet<DM_CHUDAUTU_GOP> DM_CHUDAUTU_GOPs { get; set; }

    public virtual DbSet<DM_CHUNGLOAITAISAN> DM_CHUNGLOAITAISANs { get; set; }

    public virtual DbSet<DM_CONGVIEC> DM_CONGVIECs { get; set; }

    public virtual DbSet<DM_CONGVIECTRONGGIAIDOAN> DM_CONGVIECTRONGGIAIDOANs { get; set; }

    public virtual DbSet<DM_DANHHIEUKHENTHUONG> DM_DANHHIEUKHENTHUONGs { get; set; }

    public virtual DbSet<DM_DANTOC> DM_DANTOCs { get; set; }

    public virtual DbSet<DM_DEXUATMUAHANG> DM_DEXUATMUAHANGs { get; set; }

    public virtual DbSet<DM_DEXUATMUAHANG_BAOGIum> DM_DEXUATMUAHANG_BAOGIAs { get; set; }

    public virtual DbSet<DM_DEXUATMUAHANG_CHITIET> DM_DEXUATMUAHANG_CHITIETs { get; set; }

    public virtual DbSet<DM_DEXUATMUAHANG_DINHKEM> DM_DEXUATMUAHANG_DINHKEMs { get; set; }

    public virtual DbSet<DM_DEXUATMUAHANG_LICHSU> DM_DEXUATMUAHANG_LICHSUs { get; set; }

    public virtual DbSet<DM_DONVI> DM_DONVIs { get; set; }

    public virtual DbSet<DM_DONVITINH> DM_DONVITINHs { get; set; }

    public virtual DbSet<DM_GIAIDOANDUAN> DM_GIAIDOANDUANs { get; set; }

    public virtual DbSet<DM_HANGHOA> DM_HANGHOAs { get; set; }

    public virtual DbSet<DM_HANGSANXUAT> DM_HANGSANXUATs { get; set; }

    public virtual DbSet<DM_HESOLUONG> DM_HESOLUONGs { get; set; }

    public virtual DbSet<DM_HINHTHUCDAOTAO> DM_HINHTHUCDAOTAOs { get; set; }

    public virtual DbSet<DM_HINHTHUCKHENTHUONG> DM_HINHTHUCKHENTHUONGs { get; set; }

    public virtual DbSet<DM_KEHOACHMAU> DM_KEHOACHMAUs { get; set; }

    public virtual DbSet<DM_KEHOACHMAU_CHITIET> DM_KEHOACHMAU_CHITIETs { get; set; }

    public virtual DbSet<DM_KYNANG> DM_KYNANGs { get; set; }

    public virtual DbSet<DM_LOAICHIPHI> DM_LOAICHIPHIs { get; set; }

    public virtual DbSet<DM_LOAICONGVIEC> DM_LOAICONGVIECs { get; set; }

    public virtual DbSet<DM_LOAIDUAN> DM_LOAIDUANs { get; set; }

    public virtual DbSet<DM_LOAIHANGHOA> DM_LOAIHANGHOAs { get; set; }

    public virtual DbSet<DM_LOAIHOPDONG> DM_LOAIHOPDONGs { get; set; }

    public virtual DbSet<DM_LOAIHOPDONGLAODONG> DM_LOAIHOPDONGLAODONGs { get; set; }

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

    public virtual DbSet<DM_NHOMCHUCDANH> DM_NHOMCHUCDANHs { get; set; }

    public virtual DbSet<DM_NOILAMVIECCHINHLY> DM_NOILAMVIECCHINHLies { get; set; }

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

    public virtual DbSet<DM_TAIKHOANKETOAN> DM_TAIKHOANKETOANs { get; set; }

    public virtual DbSet<DM_TONGIAO> DM_TONGIAOs { get; set; }

    public virtual DbSet<DM_TRANGTHAI> DM_TRANGTHAIs { get; set; }

    public virtual DbSet<DM_TYGIum> DM_TYGIAs { get; set; }

    public virtual DbSet<DUAN_CAYDUAN_CHIPHI> DUAN_CAYDUAN_CHIPHIs { get; set; }

    public virtual DbSet<DUAN_CAYDUAN_CHIPHI_DINHKEM> DUAN_CAYDUAN_CHIPHI_DINHKEMs { get; set; }

    public virtual DbSet<DUAN_CHIPHI_DINHKY> DUAN_CHIPHI_DINHKies { get; set; }

    public virtual DbSet<DUAN_CHIPHI_TUCHI> DUAN_CHIPHI_TUCHIs { get; set; }

    public virtual DbSet<DUAN_CHIPHI_TUCHI_DINHKEM> DUAN_CHIPHI_TUCHI_DINHKEMs { get; set; }

    public virtual DbSet<DUAN_CONGVIEC_DANHGIum> DUAN_CONGVIEC_DANHGIAs { get; set; }

    public virtual DbSet<DUAN_DANHSACHNGUOITHUCHIEN> DUAN_DANHSACHNGUOITHUCHIENs { get; set; }

    public virtual DbSet<DUAN_DAUTHAU_TEP> DUAN_DAUTHAU_TEPs { get; set; }

    public virtual DbSet<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI> DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHIs { get; set; }

    public virtual DbSet<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM> DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEMs { get; set; }

    public virtual DbSet<DUAN_HOSODUAN> DUAN_HOSODUANs { get; set; }

    public virtual DbSet<DUAN_HOSODUAN_TEPDINHKEM> DUAN_HOSODUAN_TEPDINHKEMs { get; set; }

    public virtual DbSet<DUAN_HOSO_MAU> DUAN_HOSO_MAUs { get; set; }

    public virtual DbSet<DUAN_KEHOACH_CHIPHI> DUAN_KEHOACH_CHIPHIs { get; set; }

    public virtual DbSet<DUAN_KEHOACH_CHIPHI_CHITIET> DUAN_KEHOACH_CHIPHI_CHITIETs { get; set; }

    public virtual DbSet<DUAN_KEHOACH_CHIPHI_LICHSU> DUAN_KEHOACH_CHIPHI_LICHSUs { get; set; }

    public virtual DbSet<DUAN_KEHOACH_TIENDO> DUAN_KEHOACH_TIENDOs { get; set; }

    public virtual DbSet<DUAN_LICHSUGIAOVIEC> DUAN_LICHSUGIAOVIECs { get; set; }

    public virtual DbSet<DUAN_NHACVIEC_DAXEM> DUAN_NHACVIEC_DAXEMs { get; set; }

    public virtual DbSet<DUAN_NHACVIEC_GHIM> DUAN_NHACVIEC_GHIMs { get; set; }

    public virtual DbSet<DUAN_NHACVIEC_HOAN> DUAN_NHACVIEC_HOANs { get; set; }

    public virtual DbSet<DUAN_NOIDUNGYEUCAU> DUAN_NOIDUNGYEUCAUs { get; set; }

    public virtual DbSet<DUAN_NOIDUNGYEUCAU_NGUOITHUCHIEN> DUAN_NOIDUNGYEUCAU_NGUOITHUCHIENs { get; set; }

    public virtual DbSet<DUAN_NOIDUNGYEUCAU_TEPDINHKEM> DUAN_NOIDUNGYEUCAU_TEPDINHKEMs { get; set; }

    public virtual DbSet<DUAN_PHANBO_CHIPHINHANSU> DUAN_PHANBO_CHIPHINHANSUs { get; set; }

    public virtual DbSet<DUAN_QUANLYCONGVIEC> DUAN_QUANLYCONGVIECs { get; set; }

    public virtual DbSet<DUAN_QUANLYCONGVIEC_CHITIET> DUAN_QUANLYCONGVIEC_CHITIETs { get; set; }

    public virtual DbSet<DUAN_QUANLYCONGVIEC_DUYETHT> DUAN_QUANLYCONGVIEC_DUYETHTs { get; set; }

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

    public virtual DbSet<DUAN_QUANLYDUAN_CHIPHITHUCHIEN> DUAN_QUANLYDUAN_CHIPHITHUCHIENs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMAT> DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMATs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMAT_MOITRUONG> DUAN_QUANLYDUAN_CHITIETKIEMTHUANTOANBAOMAT_MOITRUONGs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU> DUAN_QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHUs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_DIEUKIENTRIENKHAI> DUAN_QUANLYDUAN_DIEUKIENTRIENKHAIs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_DOTTHANHTOAN> DUAN_QUANLYDUAN_DOTTHANHTOANs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_EXT> DUAN_QUANLYDUAN_EXTs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_GOITHAU> DUAN_QUANLYDUAN_GOITHAUs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_HOPDONG> DUAN_QUANLYDUAN_HOPDONGs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN> DUAN_QUANLYDUAN_KEHOACHTRIENKHAITAPHUANs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM> DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEMs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH> DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINHs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KEHOACHXAYDUNG> DUAN_QUANLYDUAN_KEHOACHXAYDUNGs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM> DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEMs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG> DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONGs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum> DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIAs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA> DUAN_QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRAs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_PHANCONGNHANSU> DUAN_QUANLYDUAN_PHANCONGNHANSUs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_PHULUCHD> DUAN_QUANLYDUAN_PHULUCHDs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_THANHPHANTHAMGIA_DAIDIENDONVI> DUAN_QUANLYDUAN_THANHPHANTHAMGIA_DAIDIENDONVIs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_THANHPHANTHAMGIum> DUAN_QUANLYDUAN_THANHPHANTHAMGIAs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM> DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEMs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM_DOITUONGKIEMTRA> DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM_DOITUONGKIEMTRAs { get; set; }

    public virtual DbSet<DUAN_QUANLYVANBAN> DUAN_QUANLYVANBANs { get; set; }

    public virtual DbSet<DUAN_QUANLYVANBAN_LUANCHUYEN> DUAN_QUANLYVANBAN_LUANCHUYENs { get; set; }

    public virtual DbSet<DUAN_QUANLYVANBAN_TEPDINHKEM> DUAN_QUANLYVANBAN_TEPDINHKEMs { get; set; }

    public virtual DbSet<DUAN_QUYTHUONG_CAUHINH> DUAN_QUYTHUONG_CAUHINHs { get; set; }

    public virtual DbSet<DUAN_THONGBAO_NHACVIEC> DUAN_THONGBAO_NHACVIECs { get; set; }

    public virtual DbSet<HETHONG_HUONGDAN> HETHONG_HUONGDANs { get; set; }

    public virtual DbSet<HETHONG_HUONGDAN_PHIENBAN> HETHONG_HUONGDAN_PHIENBANs { get; set; }

    public virtual DbSet<HETHONG_THONGBAO> HETHONG_THONGBAOs { get; set; }

    public virtual DbSet<HETHONG_THONGBAO_TEPDINHKEM> HETHONG_THONGBAO_TEPDINHKEMs { get; set; }

    public virtual DbSet<HR_BANGCHAMCONG_THANG> HR_BANGCHAMCONG_THANGs { get; set; }

    public virtual DbSet<HR_BANGLUONG_CHITIET> HR_BANGLUONG_CHITIETs { get; set; }

    public virtual DbSet<HR_BANGLUONG_THANG> HR_BANGLUONG_THANGs { get; set; }

    public virtual DbSet<HR_CAUHINH_BAOHIEM> HR_CAUHINH_BAOHIEMs { get; set; }

    public virtual DbSet<HR_CAUHINH_LUONG> HR_CAUHINH_LUONGs { get; set; }

    public virtual DbSet<HR_CAUHINH_LUONG_HESO> HR_CAUHINH_LUONG_HESOs { get; set; }

    public virtual DbSet<HR_CAUHINH_THANGCONG> HR_CAUHINH_THANGCONGs { get; set; }

    public virtual DbSet<HR_CHAT_CAMXUC> HR_CHAT_CAMXUCs { get; set; }

    public virtual DbSet<HR_CHAT_LUU> HR_CHAT_LUUs { get; set; }

    public virtual DbSet<HR_CHAT_PHONG> HR_CHAT_PHONGs { get; set; }

    public virtual DbSet<HR_CHAT_TIN> HR_CHAT_TINs { get; set; }

    public virtual DbSet<HR_CHAT_TV> HR_CHAT_TVs { get; set; }

    public virtual DbSet<HR_CHITAMUNG_NHANSU> HR_CHITAMUNG_NHANSUs { get; set; }

    public virtual DbSet<HR_CONGTHUC_LUONG> HR_CONGTHUC_LUONGs { get; set; }

    public virtual DbSet<HR_DANHGIA_CAUHINH> HR_DANHGIA_CAUHINHs { get; set; }

    public virtual DbSet<HR_DANHGIA_KETQUA> HR_DANHGIA_KETQUAs { get; set; }

    public virtual DbSet<HR_DANHGIA_KY> HR_DANHGIA_Kies { get; set; }

    public virtual DbSet<HR_DANHGIA_PHUCKHAO> HR_DANHGIA_PHUCKHAOs { get; set; }

    public virtual DbSet<HR_DIEMTHANG> HR_DIEMTHANGs { get; set; }

    public virtual DbSet<HR_DIEMTHANG_CHAMTAY> HR_DIEMTHANG_CHAMTAYs { get; set; }

    public virtual DbSet<HR_DIEMTHANG_DIEUCHINH> HR_DIEMTHANG_DIEUCHINHs { get; set; }

    public virtual DbSet<HR_DIEMTHANG_DUAN> HR_DIEMTHANG_DUANs { get; set; }

    public virtual DbSet<HR_DIEMTHANG_KHIEUNAI> HR_DIEMTHANG_KHIEUNAIs { get; set; }

    public virtual DbSet<HR_DM_CHINHSACH_NGAYCONG> HR_DM_CHINHSACH_NGAYCONGs { get; set; }

    public virtual DbSet<HR_DM_MUCLUONG_COSO> HR_DM_MUCLUONG_COSOs { get; set; }

    public virtual DbSet<HR_DM_NGAYNGHI_LE> HR_DM_NGAYNGHI_LEs { get; set; }

    public virtual DbSet<HR_DM_PHUCAP> HR_DM_PHUCAPs { get; set; }

    public virtual DbSet<HR_DM_PHUCAP_DINHMUC> HR_DM_PHUCAP_DINHMUCs { get; set; }

    public virtual DbSet<HR_DM_THANGBANG_LUONG_BAC> HR_DM_THANGBANG_LUONG_BACs { get; set; }

    public virtual DbSet<HR_DM_THANGBANG_LUONG_VTVL> HR_DM_THANGBANG_LUONG_VTVLs { get; set; }

    public virtual DbSet<HR_HOSO_CCCD> HR_HOSO_CCCDs { get; set; }

    public virtual DbSet<HR_KHAUTRU_GIACANH> HR_KHAUTRU_GIACANHs { get; set; }

    public virtual DbSet<HR_KHOAN_NGAYNGHI_TANGTHEM_THANG> HR_KHOAN_NGAYNGHI_TANGTHEM_THANGs { get; set; }

    public virtual DbSet<HR_LUONGCOBAN> HR_LUONGCOBANs { get; set; }

    public virtual DbSet<HR_LUONGKHOAN_THANG> HR_LUONGKHOAN_THANGs { get; set; }

    public virtual DbSet<HR_LUONG_DIEUCHINH> HR_LUONG_DIEUCHINHs { get; set; }

    public virtual DbSet<HR_LUONG_NGUOIKY> HR_LUONG_NGUOIKies { get; set; }

    public virtual DbSet<HR_NHANSU_NGAYLAMVIEC_THANG> HR_NHANSU_NGAYLAMVIEC_THANGs { get; set; }

    public virtual DbSet<HR_PHUCAP_KY> HR_PHUCAP_Kies { get; set; }

    public virtual DbSet<HR_QUATRINH_BACLUONG> HR_QUATRINH_BACLUONGs { get; set; }

    public virtual DbSet<HR_TANGCA_THANG> HR_TANGCA_THANGs { get; set; }

    public virtual DbSet<HR_THUONGNAM_CANHAN> HR_THUONGNAM_CANHANs { get; set; }

    public virtual DbSet<HR_THUONGNAM_QUY> HR_THUONGNAM_QUies { get; set; }

    public virtual DbSet<HR_TUYENDUNG_DOT> HR_TUYENDUNG_DOTs { get; set; }

    public virtual DbSet<HR_TUYENDUNG_LICHSU> HR_TUYENDUNG_LICHSUs { get; set; }

    public virtual DbSet<HR_TUYENDUNG_UNGVIEN> HR_TUYENDUNG_UNGVIENs { get; set; }

    public virtual DbSet<HT_GIOCONG_TUDONG_CAUHINH> HT_GIOCONG_TUDONG_CAUHINHs { get; set; }

    public virtual DbSet<HT_GIOCONG_TUDONG_LOAI> HT_GIOCONG_TUDONG_LOAIs { get; set; }

    public virtual DbSet<HT_GIOCONG_TUDONG_NHATKY> HT_GIOCONG_TUDONG_NHATKies { get; set; }

    public virtual DbSet<HT_VITRI_MACDINH> HT_VITRI_MACDINHs { get; set; }

    public virtual DbSet<KH_BAOGIA_CONGVIEC> KH_BAOGIA_CONGVIECs { get; set; }

    public virtual DbSet<KH_BAOGIA_DONG> KH_BAOGIA_DONGs { get; set; }

    public virtual DbSet<KH_BAOGIA_DOT> KH_BAOGIA_DOTs { get; set; }

    public virtual DbSet<KH_BAOGIum> KH_BAOGIAs { get; set; }

    public virtual DbSet<KH_CHAMSOC> KH_CHAMSOCs { get; set; }

    public virtual DbSet<KH_COHOI> KH_COHOIs { get; set; }

    public virtual DbSet<KH_COHOI_LICHSU> KH_COHOI_LICHSUs { get; set; }

    public virtual DbSet<KH_NGUOILIENHE> KH_NGUOILIENHEs { get; set; }

    public virtual DbSet<KT_BUTTOAN> KT_BUTTOANs { get; set; }

    public virtual DbSet<KT_BUTTOAN_CHITIET> KT_BUTTOAN_CHITIETs { get; set; }

    public virtual DbSet<KT_HOADON> KT_HOADONs { get; set; }

    public virtual DbSet<KT_HOPDONG_THUTRUOC> KT_HOPDONG_THUTRUOCs { get; set; }

    public virtual DbSet<KT_NHOMDOANHTHU> KT_NHOMDOANHTHUs { get; set; }

    public virtual DbSet<KT_SAOKE_GIAODICH> KT_SAOKE_GIAODICHes { get; set; }

    public virtual DbSet<KT_TAIKHOAN> KT_TAIKHOANs { get; set; }

    public virtual DbSet<KT_TSCD> KT_TSCDs { get; set; }

    public virtual DbSet<Log> Logs { get; set; }

    public virtual DbSet<NGHIEPVU_HOSOMAU> NGHIEPVU_HOSOMAUs { get; set; }

    public virtual DbSet<NGHIEPVU_HOSOMAU_BIEUMAU> NGHIEPVU_HOSOMAU_BIEUMAUs { get; set; }

    public virtual DbSet<NHANSUCHINHLY> NHANSUCHINHLies { get; set; }

    public virtual DbSet<NHANSUCHINHLY_CONGVIEC> NHANSUCHINHLY_CONGVIECs { get; set; }

    public virtual DbSet<NHANSUCHINHLY_NOILAMVIEC> NHANSUCHINHLY_NOILAMVIECs { get; set; }

    public virtual DbSet<NHANSU_DANHHIEU_PHONGTANG> NHANSU_DANHHIEU_PHONGTANGs { get; set; }

    public virtual DbSet<NHANSU_DIENBIENBACLUONG> NHANSU_DIENBIENBACLUONGs { get; set; }

    public virtual DbSet<NHANSU_DIENBIENCHUCDANH> NHANSU_DIENBIENCHUCDANHs { get; set; }

    public virtual DbSet<NHANSU_KYNANG> NHANSU_KYNANGs { get; set; }

    public virtual DbSet<NHANSU_LICHSU_PHAPLUAT> NHANSU_LICHSU_PHAPLUATs { get; set; }

    public virtual DbSet<NHANSU_LUONGCOBAN> NHANSU_LUONGCOBANs { get; set; }

    public virtual DbSet<NHANSU_NUOCNGOAI_DADI> NHANSU_NUOCNGOAI_DADIs { get; set; }

    public virtual DbSet<NHANSU_PHUCAP_COMTRUA> NHANSU_PHUCAP_COMTRUAs { get; set; }

    public virtual DbSet<NHANSU_PHUCAP_COMTRUA_CHITIET> NHANSU_PHUCAP_COMTRUA_CHITIETs { get; set; }

    public virtual DbSet<NHANSU_PHUCAP_KHAC> NHANSU_PHUCAP_KHACs { get; set; }

    public virtual DbSet<NHANSU_PHUCAP_KHAC_CHITIET> NHANSU_PHUCAP_KHAC_CHITIETs { get; set; }

    public virtual DbSet<NHANSU_PHUCAP_XANGXE> NHANSU_PHUCAP_XANGXEs { get; set; }

    public virtual DbSet<NHANSU_PHUCAP_XANGXE_CHITIET> NHANSU_PHUCAP_XANGXE_CHITIETs { get; set; }

    public virtual DbSet<NHANSU_QUANHEGIADINH> NHANSU_QUANHEGIADINHs { get; set; }

    public virtual DbSet<NHANSU_QUANLYHOPDONG> NHANSU_QUANLYHOPDONGs { get; set; }

    public virtual DbSet<NHANSU_QUANLYKHENTHUONGKYLUAT> NHANSU_QUANLYKHENTHUONGKYLUATs { get; set; }

    public virtual DbSet<NHANSU_QUATRINHDAOTAO> NHANSU_QUATRINHDAOTAOs { get; set; }

    public virtual DbSet<NHANSU_QUATRINH_CONGTAC> NHANSU_QUATRINH_CONGTACs { get; set; }

    public virtual DbSet<NHANSU_QUATRINH_LICHSU> NHANSU_QUATRINH_LICHSUs { get; set; }

    public virtual DbSet<NHANSU_VITRICONGTAC> NHANSU_VITRICONGTACs { get; set; }

    public virtual DbSet<NS_LAMVIECTAINHA> NS_LAMVIECTAINHAs { get; set; }

    public virtual DbSet<NS_NGHIPHEP> NS_NGHIPHEPs { get; set; }

    public virtual DbSet<NV_QUYETDINHDAOTAOBOIDUONG> NV_QUYETDINHDAOTAOBOIDUONGs { get; set; }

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

    public virtual DbSet<QUYETDINHDAOTAOBOIDUONG_NHANSU> QUYETDINHDAOTAOBOIDUONG_NHANSUs { get; set; }

    public virtual DbSet<SYS_BLOCKIP> SYS_BLOCKIPs { get; set; }

    public virtual DbSet<SYS_CONFIG> SYS_CONFIGs { get; set; }

    public virtual DbSet<SYS_DOUUTIENNOIDUNGYEUCAU> SYS_DOUUTIENNOIDUNGYEUCAUs { get; set; }

    public virtual DbSet<SYS_EMAIL> SYS_EMAILs { get; set; }

    public virtual DbSet<SYS_GIAIDOANCOHOI> SYS_GIAIDOANCOHOIs { get; set; }

    public virtual DbSet<SYS_LOAILUANCHUYEN> SYS_LOAILUANCHUYENs { get; set; }

    public virtual DbSet<SYS_LOAIPHIEUTAICHINH> SYS_LOAIPHIEUTAICHINHs { get; set; }

    public virtual DbSet<SYS_MENU> SYS_MENUs { get; set; }

    public virtual DbSet<SYS_MOIQUANHE> SYS_MOIQUANHEs { get; set; }

    public virtual DbSet<SYS_NHANSU_QUANLYNHANUOC> SYS_NHANSU_QUANLYNHANUOCs { get; set; }

    public virtual DbSet<SYS_NHANSU_TINHTRANGHONNHAN> SYS_NHANSU_TINHTRANGHONNHANs { get; set; }

    public virtual DbSet<SYS_NHANSU_TRINHDOCHUYENMON> SYS_NHANSU_TRINHDOCHUYENMONs { get; set; }

    public virtual DbSet<SYS_PHUONGXA> SYS_PHUONGXAs { get; set; }

    public virtual DbSet<SYS_QUANHUYEN> SYS_QUANHUYENs { get; set; }

    public virtual DbSet<SYS_QUANLYDUAN_TRANGTHAI> SYS_QUANLYDUAN_TRANGTHAIs { get; set; }

    public virtual DbSet<SYS_SERCURITYCONFIG> SYS_SERCURITYCONFIGs { get; set; }

    public virtual DbSet<SYS_TAICHINH_NGUONCHI> SYS_TAICHINH_NGUONCHIs { get; set; }

    public virtual DbSet<SYS_TINHTHANH> SYS_TINHTHANHs { get; set; }

    public virtual DbSet<SYS_TINHTRANGNOIDUNGYEUCAU> SYS_TINHTRANGNOIDUNGYEUCAUs { get; set; }

    public virtual DbSet<SYS_TRANGTHAICONGVIEC> SYS_TRANGTHAICONGVIECs { get; set; }

    public virtual DbSet<SYS_TRANGTHAITAISAN> SYS_TRANGTHAITAISANs { get; set; }

    public virtual DbSet<SYS_VAITROTHANHPHANTHAMGIAPHIEUTAICHINH> SYS_VAITROTHANHPHANTHAMGIAPHIEUTAICHINHs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYCHI> TAICHINH_QUANLYCHIs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYCHI_CHITIET> TAICHINH_QUANLYCHI_CHITIETs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYCHI_DINHKEM> TAICHINH_QUANLYCHI_DINHKEMs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYCHI_DINHKHOAN> TAICHINH_QUANLYCHI_DINHKHOANs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYCHI_LICHSU> TAICHINH_QUANLYCHI_LICHSUs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYTHU> TAICHINH_QUANLYTHUs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYTHU_CHITIET> TAICHINH_QUANLYTHU_CHITIETs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYTHU_DINHKEM> TAICHINH_QUANLYTHU_DINHKEMs { get; set; }

    public virtual DbSet<TAICHINH_QUANLYTHU_LICHSU> TAICHINH_QUANLYTHU_LICHSUs { get; set; }

    public virtual DbSet<TAICHINH_QUYTRINHXULYPHIEUTAICHINH> TAICHINH_QUYTRINHXULYPHIEUTAICHINHs { get; set; }

    public virtual DbSet<TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum> TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIAs { get; set; }

    public virtual DbSet<TAIKHOAN> TAIKHOANs { get; set; }

    public virtual DbSet<TAIKHOAN_DONVI> TAIKHOAN_DONVIs { get; set; }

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

    public virtual DbSet<THONGTINTAISAN_LICHSUSUDUNG> THONGTINTAISAN_LICHSUSUDUNGs { get; set; }

    public virtual DbSet<THONGTINTAISAN_TEPDINHKEM> THONGTINTAISAN_TEPDINHKEMs { get; set; }

    public virtual DbSet<VAITRO> VAITROs { get; set; }

    public virtual DbSet<V_TAIKHOAN_NHANSU> V_TAIKHOAN_NHANSUs { get; set; }

    public virtual DbSet<vw_DUAN_360_TAICHINH> vw_DUAN_360_TAICHINHs { get; set; }

    public virtual DbSet<vw_HETHONG_HUONGDAN> vw_HETHONG_HUONGDANs { get; set; }

    public virtual DbSet<vw_KHACHHANG> vw_KHACHHANGs { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<BANGLUONGCHINHLY>(entity =>
        {
            entity.ToTable("BANGLUONGCHINHLY");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Thang).HasColumnType("datetime");
        });

        modelBuilder.Entity<CHAMCONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__CHAMCONG__3214EC0709FA357A");

            entity.ToTable("CHAMCONG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.GioRa).HasColumnType("datetime");
            entity.Property(e => e.GioVao).HasColumnType("datetime");
            entity.Property(e => e.LAT).HasColumnType("decimal(12, 8)");
            entity.Property(e => e.LAT_RA).HasColumnType("decimal(12, 8)");
            entity.Property(e => e.LON).HasColumnType("decimal(12, 8)");
            entity.Property(e => e.LON_RA).HasColumnType("decimal(12, 8)");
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

        modelBuilder.Entity<CHAMCONGNHANSUCHINHLY>(entity =>
        {
            entity.ToTable("CHAMCONGNHANSUCHINHLY");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.NgayChamCong).HasColumnType("datetime");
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

        modelBuilder.Entity<CHAMCONGNHANSUCHINHLY_CONGVIEC>(entity =>
        {
            entity.ToTable("CHAMCONGNHANSUCHINHLY_CONGVIEC");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsDieuChinh).HasDefaultValue(true);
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

        modelBuilder.Entity<CHINHLY_DULIEUCHAMCONG>(entity =>
        {
            entity.ToTable("CHINHLY_DULIEUCHAMCONG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.CCCD).HasMaxLength(256);
            entity.Property(e => e.GioRa).HasColumnType("datetime");
            entity.Property(e => e.GioVao).HasColumnType("datetime");
            entity.Property(e => e.Ngay).HasColumnType("datetime");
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

            entity.HasIndex(e => e.DonViId, "IX_DANGKYLICHCONGTAC_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DiaDiem).HasMaxLength(255);
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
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

        modelBuilder.Entity<DM_CHUCDANH>(entity =>
        {
            entity.ToTable("DM_CHUCDANH");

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

            entity.HasIndex(e => e.DonViId, "IX_DM_CHUDAUTU_DonViId");

            entity.HasIndex(e => e.MaSoThue, "UX_DM_CHUDAUTU_MST")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0) AND [MaSoThue] IS NOT NULL AND [MaSoThue]<>'')");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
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
            entity.Property(e => e.TenDayDu).HasMaxLength(1000);
        });

        modelBuilder.Entity<DM_CHUDAUTU_GOP>(entity =>
        {
            entity.ToTable("DM_CHUDAUTU_GOP");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.LyDo).HasMaxLength(1000);
            entity.Property(e => e.NgayGop)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiGop)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenCu).HasMaxLength(1000);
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

        modelBuilder.Entity<DM_CONGVIEC>(entity =>
        {
            entity.ToTable("DM_CONGVIEC");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.LoaiChamCongId)
                .HasDefaultValue(1)
                .HasComment("1: Theo ngày 2: sản lượng");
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

        modelBuilder.Entity<DM_CONGVIECTRONGGIAIDOAN>(entity =>
        {
            entity.ToTable("DM_CONGVIECTRONGGIAIDOAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsSoHoaChinhLy).HasComment("Chỉ lấy số hóa, chinh lý cho chí phí dự án của chị Hiền");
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

        modelBuilder.Entity<DM_DANHHIEUKHENTHUONG>(entity =>
        {
            entity.ToTable("DM_DANHHIEUKHENTHUONG");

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
            entity.Property(e => e.TenGoi).HasMaxLength(500);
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

        modelBuilder.Entity<DM_DEXUATMUAHANG>(entity =>
        {
            entity.ToTable("DM_DEXUATMUAHANG");

            entity.HasIndex(e => new { e.NguoiXacNhanId, e.TrangThaiId }, "IX_DM_DEXUATMUAHANG_ChoDuyet").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.DuAnId, e.NgayDeXuat }, "IX_DM_DEXUATMUAHANG_DuAn").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.SoDeXuat, "UX_DM_DEXUATMUAHANG_SoDeXuat")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DoUuTien).HasDefaultValue((byte)2);
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayDeXuat).HasColumnType("datetime");
            entity.Property(e => e.NgayDuyet).HasColumnType("datetime");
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoDeXuat).HasMaxLength(50);
            entity.Property(e => e.TieuDe).HasMaxLength(500);
            entity.Property(e => e.TongTien).HasColumnType("decimal(18, 0)");
        });

        modelBuilder.Entity<DM_DEXUATMUAHANG_BAOGIum>(entity =>
        {
            entity.ToTable("DM_DEXUATMUAHANG_BAOGIA");

            entity.HasIndex(e => e.DeXuatId, "IX_DM_DEXUATMUAHANG_BAOGIA_DeXuat").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.DeXuatId, "UX_DM_DEXUATMUAHANG_BAOGIA_Chon")
                .IsUnique()
                .HasFilter("([IsChon]=(1) AND [IsDeleted]=(0))");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BaoHanh).HasMaxLength(200);
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.LyDoChon).HasMaxLength(500);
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TenNhaCungCap).HasMaxLength(500);
            entity.Property(e => e.TongTien).HasColumnType("decimal(18, 0)");

            entity.HasOne(d => d.DeXuat).WithOne(p => p.DM_DEXUATMUAHANG_BAOGIum)
                .HasForeignKey<DM_DEXUATMUAHANG_BAOGIum>(d => d.DeXuatId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_DM_DEXUATMUAHANG_BAOGIA_DM_DEXUATMUAHANG");
        });

        modelBuilder.Entity<DM_DEXUATMUAHANG_CHITIET>(entity =>
        {
            entity.ToTable("DM_DEXUATMUAHANG_CHITIET");

            entity.HasIndex(e => new { e.DeXuatId, e.STT }, "IX_DM_DEXUATMUAHANG_CHITIET_DeXuat").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonGia).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.DonViTinh).HasMaxLength(100);
            entity.Property(e => e.GhiChu).HasMaxLength(500);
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.QuyCach).HasMaxLength(1000);
            entity.Property(e => e.SoLuong).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.SoLuongNhan).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TenHang).HasMaxLength(500);
            entity.Property(e => e.ThanhTien)
                .HasComputedColumnSql("(CONVERT([decimal](18,0),round(([SoLuong]*[DonGia])*((1)+[ThueVAT]/(100)),(0))))", true)
                .HasColumnType("decimal(18, 0)");
            entity.Property(e => e.ThueVAT).HasColumnType("decimal(5, 2)");

            entity.HasOne(d => d.DeXuat).WithMany(p => p.DM_DEXUATMUAHANG_CHITIETs)
                .HasForeignKey(d => d.DeXuatId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_DM_DEXUATMUAHANG_CHITIET_DM_DEXUATMUAHANG");
        });

        modelBuilder.Entity<DM_DEXUATMUAHANG_DINHKEM>(entity =>
        {
            entity.ToTable("DM_DEXUATMUAHANG_DINHKEM");

            entity.HasIndex(e => e.DeXuatId, "IX_DM_DEXUATMUAHANG_DINHKEM_DeXuat");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.MoRong).HasMaxLength(250);
            entity.Property(e => e.TenTapTin).HasMaxLength(500);

            entity.HasOne(d => d.BaoGia).WithMany(p => p.DM_DEXUATMUAHANG_DINHKEMs)
                .HasForeignKey(d => d.BaoGiaId)
                .HasConstraintName("FK_DM_DEXUATMUAHANG_DINHKEM_DM_DEXUATMUAHANG_BAOGIA");

            entity.HasOne(d => d.DeXuat).WithMany(p => p.DM_DEXUATMUAHANG_DINHKEMs)
                .HasForeignKey(d => d.DeXuatId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_DM_DEXUATMUAHANG_DINHKEM_DM_DEXUATMUAHANG");
        });

        modelBuilder.Entity<DM_DEXUATMUAHANG_LICHSU>(entity =>
        {
            entity.ToTable("DM_DEXUATMUAHANG_LICHSU");

            entity.HasIndex(e => new { e.DeXuatId, e.NgayTao }, "IX_DM_DEXUATMUAHANG_LICHSU_DeXuat");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Action).HasMaxLength(50);
            entity.Property(e => e.LyDoTraVe).HasMaxLength(500);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");

            entity.HasOne(d => d.DeXuat).WithMany(p => p.DM_DEXUATMUAHANG_LICHSUs)
                .HasForeignKey(d => d.DeXuatId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_DM_DEXUATMUAHANG_LICHSU_DM_DEXUATMUAHANG");
        });

        modelBuilder.Entity<DM_DONVI>(entity =>
        {
            entity.ToTable("DM_DONVI");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.ChucVuDaiDien).HasMaxLength(100);
            entity.Property(e => e.DiaChi).HasMaxLength(1000);
            entity.Property(e => e.DiaDanh).HasMaxLength(100);
            entity.Property(e => e.DienThoai)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.Email)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.KyHieuBaoGia).HasMaxLength(30);
            entity.Property(e => e.LogoUrl).HasMaxLength(500);
            entity.Property(e => e.MaSoThue).HasMaxLength(256);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiDaiDien).HasMaxLength(200);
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

        modelBuilder.Entity<DM_HESOLUONG>(entity =>
        {
            entity.ToTable("DM_HESOLUONG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.MaNgach).HasMaxLength(50);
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

        modelBuilder.Entity<DM_HINHTHUCDAOTAO>(entity =>
        {
            entity.ToTable("DM_HINHTHUCDAOTAO");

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
            entity.Property(e => e.TenGoi).HasMaxLength(500);
        });

        modelBuilder.Entity<DM_HINHTHUCKHENTHUONG>(entity =>
        {
            entity.ToTable("DM_HINHTHUCKHENTHUONG");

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
            entity.Property(e => e.TenGoi).HasMaxLength(500);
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

        modelBuilder.Entity<DM_KYNANG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_KYNAN__3214EC07DCCDE2A0");

            entity.ToTable("DM_KYNANG");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MaKyNang)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(100)
                .IsUnicode(false);
            entity.Property(e => e.NhomKyNang).HasMaxLength(100);
            entity.Property(e => e.TenKyNang).HasMaxLength(200);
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

        modelBuilder.Entity<DM_LOAIHOPDONGLAODONG>(entity =>
        {
            entity.ToTable("DM_LOAIHOPDONGLAODONG");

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

        modelBuilder.Entity<DM_NHOMCHUCDANH>(entity =>
        {
            entity.ToTable("DM_NHOMCHUCDANH");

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

        modelBuilder.Entity<DM_NOILAMVIECCHINHLY>(entity =>
        {
            entity.ToTable("DM_NOILAMVIECCHINHLY");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Ma).HasMaxLength(500);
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

            entity.HasIndex(e => e.DonViId, "IX_DM_QUANLYDENGHITHANHTOAN_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BoPhan).HasMaxLength(500);
            entity.Property(e => e.ChungTu).HasMaxLength(500);
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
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

            entity.HasIndex(e => e.DonViId, "IX_DM_QUANLYTAMUNG_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BoPhan).HasMaxLength(500);
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
            entity.Property(e => e.DuAnId).HasDefaultValue(new Guid("bb3f63b5-5c6f-4b3d-883c-13c8475cd589"));
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.IsTamUngLuong).HasDefaultValue(false);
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

            entity.HasIndex(e => e.DonViId, "IX_DM_QUANLYTHANHTOANTAMUNG_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BoPhan).HasMaxLength(500);
            entity.Property(e => e.ChungTu).HasMaxLength(500);
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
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

        modelBuilder.Entity<DM_TAIKHOANKETOAN>(entity =>
        {
            entity.ToTable("DM_TAIKHOANKETOAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.MaTaiKhoan)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasComment("VD: 111, 1111, 642, 6427 (Unique)");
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
            entity.Property(e => e.TenTaiKhoan).HasMaxLength(256);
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

        modelBuilder.Entity<DM_TYGIum>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DM_TYGIA__3214EC07D67D4A99");

            entity.ToTable("DM_TYGIA");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(255);
            entity.Property(e => e.MaTienTe)
                .HasMaxLength(3)
                .IsUnicode(false);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(100)
                .IsUnicode(false);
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

        modelBuilder.Entity<DUAN_CHIPHI_DINHKY>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_CHI__3214EC0789965C8A");

            entity.ToTable("DUAN_CHIPHI_DINHKY");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.ChuKyThang).HasDefaultValue(1);
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.LoaiChiPhi).HasDefaultValue(1);
            entity.Property(e => e.MaTienTe)
                .HasMaxLength(3)
                .IsUnicode(false)
                .HasDefaultValue("VND");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(100)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(100)
                .IsUnicode(false);
            entity.Property(e => e.NhaCungCap).HasMaxLength(255);
            entity.Property(e => e.TenChiPhi).HasMaxLength(255);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_CHIPHI_DINHKies)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__DUAN_CHIP__DuAnI__59911583");
        });

        modelBuilder.Entity<DUAN_CHIPHI_TUCHI>(entity =>
        {
            entity.ToTable("DUAN_CHIPHI_TUCHI");

            entity.HasIndex(e => e.DonViId, "IX_DUAN_CHIPHI_TUCHI_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayChi).HasColumnType("datetime");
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

        modelBuilder.Entity<DUAN_CHIPHI_TUCHI_DINHKEM>(entity =>
        {
            entity.ToTable("DUAN_CHIPHI_TUCHI_DINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<DUAN_CONGVIEC_DANHGIum>(entity =>
        {
            entity.HasKey(e => e.CongViecId);

            entity.ToTable("DUAN_CONGVIEC_DANHGIA");

            entity.HasIndex(e => new { e.TaiKhoanId, e.NgayHoanThanhDG }, "IX_DUAN_CONGVIEC_DANHGIA_TK");

            entity.Property(e => e.CongViecId).ValueGeneratedNever();
            entity.Property(e => e.DieuChinhQL).HasColumnType("decimal(4, 2)");
            entity.Property(e => e.KChatLuong).HasColumnType("decimal(4, 2)");
            entity.Property(e => e.KKho).HasColumnType("decimal(4, 2)");
            entity.Property(e => e.KKhoDeXuat).HasColumnType("decimal(4, 2)");
            entity.Property(e => e.KTienDo).HasColumnType("decimal(4, 2)");
            entity.Property(e => e.LyDoDeXuatKKho).HasMaxLength(500);
            entity.Property(e => e.LyDoDieuChinh).HasMaxLength(500);
            entity.Property(e => e.NgayBaoVuong).HasColumnType("datetime");
            entity.Property(e => e.NgayChotKKho).HasColumnType("datetime");
            entity.Property(e => e.NgayDeXuatKKho).HasColumnType("datetime");
            entity.Property(e => e.NgayDieuChinhQL).HasColumnType("datetime");
            entity.Property(e => e.NgayHoanThanhDG).HasColumnType("datetime");
            entity.Property(e => e.NgayKhoa).HasColumnType("datetime");
            entity.Property(e => e.NgayNop).HasColumnType("datetime");
            entity.Property(e => e.NgayNopTinh).HasColumnType("datetime");
            entity.Property(e => e.NgayTinh).HasColumnType("datetime");
            entity.Property(e => e.NgayXacNhanTQ).HasColumnType("datetime");
            entity.Property(e => e.NguoiTinh)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXacNhanTQ)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.NguonDuyetHT)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.NoiDungBaoVuong).HasMaxLength(1000);
        });

        modelBuilder.Entity<DUAN_DANHSACHNGUOITHUCHIEN>(entity =>
        {
            entity
                .HasNoKey()
                .ToTable("DUAN_DANHSACHNGUOITHUCHIEN");
        });

        modelBuilder.Entity<DUAN_DAUTHAU_TEP>(entity =>
        {
            entity.ToTable("DUAN_DAUTHAU_TEP");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.DuongDan).HasMaxLength(600);
            entity.Property(e => e.GhiChu).HasMaxLength(400);
            entity.Property(e => e.LoaiTep).HasMaxLength(120);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(100)
                .IsUnicode(false);
            entity.Property(e => e.RefType).HasMaxLength(30);
            entity.Property(e => e.TenTep).HasMaxLength(300);
        });

        modelBuilder.Entity<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>(entity =>
        {
            entity.ToTable("DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.NgayChi).HasColumnType("datetime");
            entity.Property(e => e.NguonId).HasComment("1: Theo dự án 2: Phát sinh");
            entity.Property(e => e.NhomViecId).HasComment("Nếu Guid.Empty: Phát sinh khác");
            entity.Property(e => e.TrangThaiId).HasComment("0: Chờ duyệt, 1. Đã chi");
        });

        modelBuilder.Entity<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>(entity =>
        {
            entity.ToTable("DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong)
                .HasMaxLength(7)
                .IsUnicode(false);
            entity.Property(e => e.Url).HasMaxLength(1000);
        });

        modelBuilder.Entity<DUAN_HOSODUAN>(entity =>
        {
            entity.ToTable("DUAN_HOSODUAN");

            entity.HasIndex(e => e.DonViId, "IX_DUAN_HOSODUAN_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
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

        modelBuilder.Entity<DUAN_HOSO_MAU>(entity =>
        {
            entity.ToTable("DUAN_HOSO_MAU");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MoTa).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(100)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(100)
                .IsUnicode(false);
            entity.Property(e => e.Nhom).HasMaxLength(30);
            entity.Property(e => e.PhienBan).HasMaxLength(30);
            entity.Property(e => e.Ten).HasMaxLength(300);
        });

        modelBuilder.Entity<DUAN_KEHOACH_CHIPHI>(entity =>
        {
            entity.ToTable("DUAN_KEHOACH_CHIPHI");

            entity.HasIndex(e => e.DonViId, "IX_DUAN_KEHOACH_CHIPHI_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
            entity.Property(e => e.NgayDuyet).HasColumnType("datetime");
            entity.Property(e => e.NgayKeHoach).HasColumnType("datetime");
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
            entity.Property(e => e.PhienBan).HasDefaultValue(1);
            entity.Property(e => e.TrangThai).HasComment("0: Chưa gửi, 1: Chờ duyệt, 2: Đã duyệt, 3: Từ chối");
        });

        modelBuilder.Entity<DUAN_KEHOACH_CHIPHI_CHITIET>(entity =>
        {
            entity.ToTable("DUAN_KEHOACH_CHIPHI_CHITIET");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.CachTinhId).HasComment("1. Theo nhân sự: Số nhân sự * đơn giá mỗi người, 2. Theo khối lượng: Khối lượng * Đơn giá mỗi đơn vị, 3. Khoản cố định: Nhập trực tiếp");
            entity.Property(e => e.HeSoQuyDoi).HasDefaultValue(1);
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

        modelBuilder.Entity<DUAN_KEHOACH_CHIPHI_LICHSU>(entity =>
        {
            entity.ToTable("DUAN_KEHOACH_CHIPHI_LICHSU");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayDuyet).HasColumnType("datetime");
            entity.Property(e => e.NgayKeHoach).HasColumnType("datetime");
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
            entity.Property(e => e.PhienBan).HasDefaultValue(1);
            entity.Property(e => e.TrangThai).HasComment("0: Chưa gửi, 1: Chờ duyệt, 2: Đã duyệt, 3: Từ chối");
        });

        modelBuilder.Entity<DUAN_KEHOACH_TIENDO>(entity =>
        {
            entity.ToTable("DUAN_KEHOACH_TIENDO");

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

        modelBuilder.Entity<DUAN_NHACVIEC_DAXEM>(entity =>
        {
            entity.HasKey(e => new { e.CongViecId, e.NguoiDungId, e.NgayDuKien }).HasName("PK_NHACVIEC_DAXEM");

            entity.ToTable("DUAN_NHACVIEC_DAXEM");

            entity.Property(e => e.XemLuc)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())");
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
            entity.Property(e => e.KenhTiepNhan).HasMaxLength(50);
            entity.Property(e => e.NgayPhanHoi).HasColumnType("datetime");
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

        modelBuilder.Entity<DUAN_NOIDUNGYEUCAU_NGUOITHUCHIEN>(entity =>
        {
            entity.ToTable("DUAN_NOIDUNGYEUCAU_NGUOITHUCHIEN");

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

        modelBuilder.Entity<DUAN_PHANBO_CHIPHINHANSU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_PHA__3214EC07A2526E22");

            entity.ToTable("DUAN_PHANBO_CHIPHINHANSU");

            entity.HasIndex(e => new { e.Nam, e.Thang, e.DuAnId }, "IX_DUAN_PHANBO_CPNS_Ky");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.ChiPhiBHCongTy).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.ChiPhiLuong).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.ChiPhiPhanBo).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.DonGiaGio).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.Loai)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(100)
                .IsUnicode(false);
            entity.Property(e => e.NguonChiPhi)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.TongChiPhiThang).HasColumnType("decimal(18, 0)");
        });

        modelBuilder.Entity<DUAN_QUANLYCONGVIEC>(entity =>
        {
            entity.ToTable("DUAN_QUANLYCONGVIEC");

            entity.HasIndex(e => e.DonViId, "IX_DUAN_QUANLYCONGVIEC_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
            entity.Property(e => e.DuKienDenNgay).HasColumnType("datetime");
            entity.Property(e => e.DuKienTuNgay).HasColumnType("datetime");
            entity.Property(e => e.GioCongDuKien).HasComment("Tính theo giờ");
            entity.Property(e => e.LAT).HasColumnType("decimal(12, 8)");
            entity.Property(e => e.LON).HasColumnType("decimal(12, 8)");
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
            entity.Property(e => e.LAT).HasColumnType("decimal(12, 8)");
            entity.Property(e => e.LON).HasColumnType("decimal(12, 8)");
            entity.Property(e => e.LyDoTraGio).HasMaxLength(500);
            entity.Property(e => e.NgayDuyetGio).HasColumnType("datetime");
            entity.Property(e => e.NgayHoanThanh).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiDuyetGio)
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
            entity.Property(e => e.Priority).HasDefaultValue(1);
            entity.Property(e => e.ReturnCount).HasDefaultValue(0);
            entity.Property(e => e.TenCongViecCon).HasMaxLength(4000);
            entity.Property(e => e.Weight).HasDefaultValue(1.0);
        });

        modelBuilder.Entity<DUAN_QUANLYCONGVIEC_DUYETHT>(entity =>
        {
            entity.HasKey(e => e.CongViecId);

            entity.ToTable("DUAN_QUANLYCONGVIEC_DUYETHT");

            entity.HasIndex(e => e.NguoiDuyetId, "IX_DUAN_QUANLYCONGVIEC_DUYETHT_ND");

            entity.Property(e => e.CongViecId).ValueGeneratedNever();
            entity.Property(e => e.NgayDuyet).HasColumnType("datetime");
            entity.Property(e => e.NgayGan).HasColumnType("datetime");
            entity.Property(e => e.NguoiGan)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NoiDungDuyet).HasMaxLength(1000);
            entity.Property(e => e.SoGioDuyet).HasColumnType("decimal(6, 2)");

            entity.HasOne(d => d.CongViec).WithOne(p => p.DUAN_QUANLYCONGVIEC_DUYETHT)
                .HasForeignKey<DUAN_QUANLYCONGVIEC_DUYETHT>(d => d.CongViecId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_DUAN_QUANLYCONGVIEC_DUYETHT_CV");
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

            entity.HasIndex(e => e.DonViId, "IX_DUAN_QUANLYDUAN_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BaoHanh_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.BaoHanh_TuNgay).HasColumnType("datetime");
            entity.Property(e => e.ChuDauTu).HasMaxLength(500);
            entity.Property(e => e.DieuKienTrienKhai_BatDau).HasColumnType("datetime");
            entity.Property(e => e.DieuKienTrienKhai_DaiDienDonViGiamSat_HoVaTen).HasMaxLength(256);
            entity.Property(e => e.DieuKienTrienKhai_DaiDienDonViNhaThau_HoVaTen).HasMaxLength(256);
            entity.Property(e => e.DieuKienTrienKhai_KetThuc).HasColumnType("datetime");
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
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

            entity.HasOne(d => d.ChuDauTuNavigation).WithMany(p => p.DUAN_QUANLYDUANs)
                .HasForeignKey(d => d.ChuDauTuId)
                .HasConstraintName("FK_DUAN_QUANLYDUAN_DM_CHUDAUTU");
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

        modelBuilder.Entity<DUAN_QUANLYDUAN_CHIPHITHUCHIEN>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_CHIPHITHUCHIEN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.ThanhPhanId).HasComment("1: Chi phí hồ sơ;\r\n2: Chi phí triển khai;\r\n3: Chi phí code;");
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

        modelBuilder.Entity<DUAN_QUANLYDUAN_DOTTHANHTOAN>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC073A06225D");

            entity.ToTable("DUAN_QUANLYDUAN_DOTTHANHTOAN");

            entity.HasIndex(e => e.HopDongId, "IX_DOTTT_HopDongId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MaTienTe)
                .HasMaxLength(3)
                .IsUnicode(false);
            entity.Property(e => e.MocDieuKien).HasMaxLength(1000);
            entity.Property(e => e.NgayDuKien).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayThucTe).HasColumnType("datetime");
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
            entity.Property(e => e.SoHoaDon).HasMaxLength(50);
            entity.Property(e => e.TenDot).HasMaxLength(500);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_DOTTHANHTOANs)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_DOTTT_DUAN");

            entity.HasOne(d => d.HopDong).WithMany(p => p.DUAN_QUANLYDUAN_DOTTHANHTOANs)
                .HasForeignKey(d => d.HopDongId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_DOTTT_HOPDONG");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_DUTOAN>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC07D274A11C");

            entity.ToTable("DUAN_QUANLYDUAN_DUTOAN");

            entity.HasIndex(e => e.DuAnId, "IX_DUTOAN_DuAnId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayLap).HasColumnType("datetime");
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoHieu).HasMaxLength(100);
            entity.Property(e => e.TenDuToan).HasMaxLength(1000);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_DUTOANs)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_DUTOAN_DUAN");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC0719596979");

            entity.ToTable("DUAN_QUANLYDUAN_DUTOAN_HANGMUC");

            entity.HasIndex(e => e.DuToanId, "IX_DTHM_DuToanId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.DVT).HasMaxLength(50);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MaHieu).HasMaxLength(100);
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.STT).HasMaxLength(50);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_DUTOAN_HANGMUCs)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_DTHM_DUAN");

            entity.HasOne(d => d.DuToan).WithMany(p => p.DUAN_QUANLYDUAN_DUTOAN_HANGMUCs)
                .HasForeignKey(d => d.DuToanId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_DTHM_DUTOAN");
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

        modelBuilder.Entity<DUAN_QUANLYDUAN_GIAINGAN>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC07B52E2C78");

            entity.ToTable("DUAN_QUANLYDUAN_GIAINGAN");

            entity.HasIndex(e => e.DuAnId, "IX_GN_DuAnId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.ChungTu).HasMaxLength(500);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayGiaiNgan).HasColumnType("datetime");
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguonVon).HasMaxLength(500);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_GIAINGANs)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_GN_DUAN");

            entity.HasOne(d => d.KeHoachVon).WithMany(p => p.DUAN_QUANLYDUAN_GIAINGANs)
                .HasForeignKey(d => d.KeHoachVonId)
                .HasConstraintName("FK_GN_KHVON");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_GOITHAU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC07682D181C");

            entity.ToTable("DUAN_QUANLYDUAN_GOITHAU");

            entity.HasIndex(e => e.DuAnId, "IX_GOITHAU_DuAnId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MaGoiThau).HasMaxLength(100);
            entity.Property(e => e.NgayChonThau).HasColumnType("datetime");
            entity.Property(e => e.NgayDongThau).HasColumnType("datetime");
            entity.Property(e => e.NgayKyHD).HasColumnType("datetime");
            entity.Property(e => e.NgayMoiThau).HasColumnType("datetime");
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguonVon).HasMaxLength(1000);
            entity.Property(e => e.TenGoiThau).HasMaxLength(1000);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_GOITHAUs)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_GOITHAU_DUAN");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_HOPDONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC07570368A4");

            entity.ToTable("DUAN_QUANLYDUAN_HOPDONG");

            entity.HasIndex(e => e.DuAnId, "IX_HOPDONG_DuAnId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.BaoHanh_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.BaoHanh_TuNgay).HasColumnType("datetime");
            entity.Property(e => e.DonGiaGio).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.HieuLuc_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.HieuLuc_TuNgay).HasColumnType("datetime");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MaTienTe)
                .HasMaxLength(3)
                .IsUnicode(false);
            entity.Property(e => e.NgayKy).HasColumnType("datetime");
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NhaThau).HasMaxLength(1000);
            entity.Property(e => e.SoHopDong).HasMaxLength(200);
            entity.Property(e => e.TenHopDong).HasMaxLength(1000);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_HOPDONGs)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_HOPDONG_DUAN");

            entity.HasOne(d => d.GoiThau).WithMany(p => p.DUAN_QUANLYDUAN_HOPDONGs)
                .HasForeignKey(d => d.GoiThauId)
                .HasConstraintName("FK_HOPDONG_GOITHAU");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_HOSOPHAPLY>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC07A05CC730");

            entity.ToTable("DUAN_QUANLYDUAN_HOSOPHAPLY");

            entity.HasIndex(e => e.DuAnId, "IX_HSPL_DuAnId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CoQuanBanHanh).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayBanHanh).HasColumnType("datetime");
            entity.Property(e => e.NgayHetHan).HasColumnType("datetime");
            entity.Property(e => e.NgayHieuLuc).HasColumnType("datetime");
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoVanBan).HasMaxLength(200);
            entity.Property(e => e.TenHoSo).HasMaxLength(1000);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_HOSOPHAPLies)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_HSPL_DUAN");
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

        modelBuilder.Entity<DUAN_QUANLYDUAN_KEHOACHVON>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC074C08549F");

            entity.ToTable("DUAN_QUANLYDUAN_KEHOACHVON");

            entity.HasIndex(e => e.DuAnId, "IX_KHVON_DuAnId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguonVon).HasMaxLength(500);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_KEHOACHVONs)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KHVON_DUAN");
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

        modelBuilder.Entity<DUAN_QUANLYDUAN_NGHIEMTHU_KL>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC07E4EA6EDD");

            entity.ToTable("DUAN_QUANLYDUAN_NGHIEMTHU_KL");

            entity.HasIndex(e => e.DuAnId, "IX_NTKL_DuAnId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayNghiemThu).HasColumnType("datetime");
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoBienBan).HasMaxLength(200);
            entity.Property(e => e.TenDot).HasMaxLength(500);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_NGHIEMTHU_KLs)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_NTKL_DUAN");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC07C3C76C53");

            entity.ToTable("DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET");

            entity.HasIndex(e => e.NghiemThuId, "IX_NTKLCT_NghiemThuId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.DVT).HasMaxLength(50);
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);

            entity.HasOne(d => d.NghiemThu).WithMany(p => p.DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIETs)
                .HasForeignKey(d => d.NghiemThuId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_NTKLCT_NT");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_NHATKY>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC0721DC890B");

            entity.ToTable("DUAN_QUANLYDUAN_NHATKY");

            entity.HasIndex(e => e.DuAnId, "IX_NHATKY_DuAnId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.Ngay).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiGhi)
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
            entity.Property(e => e.ThoiTiet).HasMaxLength(200);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_NHATKies)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_NHATKY_DUAN");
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

        modelBuilder.Entity<DUAN_QUANLYDUAN_PHULUCHD>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC07B2D8A757");

            entity.ToTable("DUAN_QUANLYDUAN_PHULUCHD");

            entity.HasIndex(e => e.HopDongId, "IX_PHULUC_HopDongId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayKy).HasColumnType("datetime");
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoPhuLuc).HasMaxLength(200);

            entity.HasOne(d => d.HopDong).WithMany(p => p.DUAN_QUANLYDUAN_PHULUCHDs)
                .HasForeignKey(d => d.HopDongId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_PHULUC_HOPDONG");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_RUIRO>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC07A0A15E9B");

            entity.ToTable("DUAN_QUANLYDUAN_RUIRO");

            entity.HasIndex(e => e.DuAnId, "IX_RUIRO_DuAnId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.HanXuLy).HasColumnType("datetime");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayPhatHien).HasColumnType("datetime");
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_RUIROs)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_RUIRO_DUAN");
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

        modelBuilder.Entity<DUAN_QUANLYDUAN_TIENDO>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC07B1FBE2FE");

            entity.ToTable("DUAN_QUANLYDUAN_TIENDO");

            entity.HasIndex(e => e.DuAnId, "IX_TIENDO_DuAnId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Baseline_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.Baseline_TuNgay).HasColumnType("datetime");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.KeHoach_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.KeHoach_TuNgay).HasColumnType("datetime");
            entity.Property(e => e.MaWBS).HasMaxLength(100);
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.STT).HasMaxLength(50);
            entity.Property(e => e.ThucTe_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.ThucTe_TuNgay).HasColumnType("datetime");

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_TIENDOs)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_TIENDO_DUAN");
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__DUAN_QUA__3214EC07B9FDEB3A");

            entity.ToTable("DUAN_QUANLYDUAN_TIENDO_PHUTHUOC");

            entity.HasIndex(e => e.TienDoId, "IX_TDPT_TienDoId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.LoaiPhuThuoc).HasDefaultValue(1);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);

            entity.HasOne(d => d.DuAn).WithMany(p => p.DUAN_QUANLYDUAN_TIENDO_PHUTHUOCs)
                .HasForeignKey(d => d.DuAnId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_TDPT_DUAN");

            entity.HasOne(d => d.TienDo).WithMany(p => p.DUAN_QUANLYDUAN_TIENDO_PHUTHUOCTienDos)
                .HasForeignKey(d => d.TienDoId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_TDPT_SAU");

            entity.HasOne(d => d.TienDoTruoc).WithMany(p => p.DUAN_QUANLYDUAN_TIENDO_PHUTHUOCTienDoTruocs)
                .HasForeignKey(d => d.TienDoTruocId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_TDPT_TRUOC");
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

            entity.HasIndex(e => e.DonViId, "IX_DUAN_QUANLYVANBAN_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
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

        modelBuilder.Entity<DUAN_QUANLYVANBAN_LUANCHUYEN>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_VBLC");

            entity.ToTable("DUAN_QUANLYVANBAN_LUANCHUYEN");

            entity.HasIndex(e => e.VanBanId, "IX_VBLC_VanBan");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.NgayChuyen)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayNhan).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXuLy).HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(255);
            entity.Property(e => e.NoiDungChuyen).HasMaxLength(2000);
            entity.Property(e => e.ThuTu).HasDefaultValue(1);
            entity.Property(e => e.YKienXuLy).HasMaxLength(2000);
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

        modelBuilder.Entity<DUAN_QUYTHUONG_CAUHINH>(entity =>
        {
            entity.ToTable("DUAN_QUYTHUONG_CAUHINH");

            entity.HasIndex(e => new { e.DuAnId, e.HieuLucTu }, "IX_DUAN_QUYTHUONG_CAUHINH_DuAn");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CauHinhMa)
                .HasMaxLength(30)
                .IsUnicode(false);
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.TyLeTrichRieng).HasColumnType("decimal(5, 2)");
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

        modelBuilder.Entity<HETHONG_HUONGDAN>(entity =>
        {
            entity.ToTable("HETHONG_HUONGDAN");

            entity.HasIndex(e => e.Ma, "UX_HETHONG_HUONGDAN_Ma").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.Ma).HasMaxLength(100);
            entity.Property(e => e.MoTa).HasMaxLength(1000);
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.Nhom).HasMaxLength(150);
            entity.Property(e => e.SoChinh).HasDefaultValue(1);
            entity.Property(e => e.ThuTu).HasDefaultValue(100);
            entity.Property(e => e.TieuDe).HasMaxLength(300);
            entity.Property(e => e.TuKhoa).HasMaxLength(1000);
            entity.Property(e => e.ViTri).HasMaxLength(1000);
        });

        modelBuilder.Entity<HETHONG_HUONGDAN_PHIENBAN>(entity =>
        {
            entity.ToTable("HETHONG_HUONGDAN_PHIENBAN");

            entity.HasIndex(e => new { e.HuongDanId, e.SoChinh, e.SoPhu }, "IX_HETHONG_HUONGDAN_PHIENBAN_HuongDan");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.LoaiThayDoi).HasMaxLength(20);
            entity.Property(e => e.Ma).HasMaxLength(100);
            entity.Property(e => e.MoTa).HasMaxLength(1000);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.Nhom).HasMaxLength(150);
            entity.Property(e => e.TieuDe).HasMaxLength(300);
            entity.Property(e => e.TuKhoa).HasMaxLength(1000);
            entity.Property(e => e.ViTri).HasMaxLength(1000);

            entity.HasOne(d => d.HuongDan).WithMany(p => p.HETHONG_HUONGDAN_PHIENBANs)
                .HasForeignKey(d => d.HuongDanId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_HUONGDAN_PHIENBAN_HUONGDAN");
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
                .HasDefaultValue(1050m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhtnDv)
                .HasDefaultValue(10000m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhtnNld)
                .HasDefaultValue(10000m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhxhDv)
                .HasDefaultValue(175000m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhxhNld)
                .HasDefaultValue(80000m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhytDv)
                .HasDefaultValue(30000m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeBhytNld)
                .HasDefaultValue(15000m)
                .HasColumnType("decimal(18, 4)");
            entity.Property(e => e.TyLeKpcdDv)
                .HasDefaultValue(20000m)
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

        modelBuilder.Entity<HR_CHAT_CAMXUC>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_CHAT___3214EC07A7B6B3BC");

            entity.ToTable("HR_CHAT_CAMXUC");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Ky).HasMaxLength(20);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
        });

        modelBuilder.Entity<HR_CHAT_LUU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_CHAT___3214EC07D5BBCE8F");

            entity.ToTable("HR_CHAT_LUU");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
        });

        modelBuilder.Entity<HR_CHAT_PHONG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_CHAT___3214EC077BECAFD0");

            entity.ToTable("HR_CHAT_PHONG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.PhongBan).HasMaxLength(200);
            entity.Property(e => e.Ten).HasMaxLength(200);
        });

        modelBuilder.Entity<HR_CHAT_TIN>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_CHAT___3214EC07D823BF83");

            entity.ToTable("HR_CHAT_TIN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.ChuyenTu).HasMaxLength(200);
            entity.Property(e => e.Luc)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
        });

        modelBuilder.Entity<HR_CHAT_TV>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_CHAT___3214EC077AB7A43E");

            entity.ToTable("HR_CHAT_TV");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DaDocLuc).HasColumnType("datetime");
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

        modelBuilder.Entity<HR_DANHGIA_CAUHINH>(entity =>
        {
            entity.ToTable("HR_DANHGIA_CAUHINH");

            entity.HasIndex(e => new { e.Ma, e.PhienBan }, "UQ_HR_DANHGIA_CAUHINH").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.Ma)
                .HasMaxLength(30)
                .IsUnicode(false);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.PhienBan).HasDefaultValue(1);
            entity.Property(e => e.Ten).HasMaxLength(200);
        });

        modelBuilder.Entity<HR_DANHGIA_KETQUA>(entity =>
        {
            entity.ToTable("HR_DANHGIA_KETQUA");

            entity.HasIndex(e => new { e.KyId, e.TaiKhoanId }, "IX_HR_DANHGIA_KETQUA_Ky");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.HS).HasColumnType("decimal(6, 3)");
            entity.Property(e => e.HoTen).HasMaxLength(255);
            entity.Property(e => e.KClThang).HasColumnType("decimal(4, 2)");
            entity.Property(e => e.KDoi).HasColumnType("decimal(4, 2)");
            entity.Property(e => e.KDuyet).HasColumnType("decimal(4, 2)");
            entity.Property(e => e.NgayTinh)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTinh)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.NhomTinh)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.TruLoiSauHT).HasColumnType("decimal(4, 2)");
            entity.Property(e => e.TyLeCoMat).HasColumnType("decimal(5, 3)");
            entity.Property(e => e.XepLoai)
                .HasMaxLength(1)
                .IsUnicode(false)
                .IsFixedLength();
        });

        modelBuilder.Entity<HR_DANHGIA_KY>(entity =>
        {
            entity.ToTable("HR_DANHGIA_KY");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.LoaiKy)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.Ma)
                .HasMaxLength(40)
                .IsUnicode(false);
            entity.Property(e => e.NgayChot).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiChot)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(50)
                .IsUnicode(false);
        });

        modelBuilder.Entity<HR_DANHGIA_PHUCKHAO>(entity =>
        {
            entity.ToTable("HR_DANHGIA_PHUCKHAO");

            entity.HasIndex(e => new { e.CongViecId, e.TrangThai }, "IX_HR_DANHGIA_PHUCKHAO_CV");

            entity.HasIndex(e => new { e.NguoiXuLyId, e.TrangThai }, "IX_HR_DANHGIA_PHUCKHAO_XL");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.KetLuan).HasMaxLength(2000);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXuLy).HasColumnType("datetime");
            entity.Property(e => e.NoiDung).HasMaxLength(2000);
        });

        modelBuilder.Entity<HR_DIEMTHANG>(entity =>
        {
            entity.ToTable("HR_DIEMTHANG");

            entity.HasIndex(e => new { e.Nam, e.Thang }, "IX_HR_DIEMTHANG_Ky");

            entity.HasIndex(e => new { e.TaiKhoanId, e.Nam, e.Thang }, "UX_HR_DIEMTHANG").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Diem)
                .HasDefaultValue(100m)
                .HasColumnType("decimal(9, 2)");
            entity.Property(e => e.DiemCong).HasColumnType("decimal(9, 2)");
            entity.Property(e => e.DiemGoc)
                .HasDefaultValue(100m)
                .HasColumnType("decimal(9, 2)");
            entity.Property(e => e.DiemPhuLuc).HasColumnType("decimal(9, 2)");
            entity.Property(e => e.DiemTichLuy).HasColumnType("decimal(14, 2)");
            entity.Property(e => e.DiemTru).HasColumnType("decimal(9, 2)");
            entity.Property(e => e.GioCong).HasColumnType("decimal(12, 2)");
            entity.Property(e => e.HeSo)
                .HasDefaultValue(1m)
                .HasColumnType("decimal(9, 4)");
            entity.Property(e => e.NgayChot).HasColumnType("datetime");
            entity.Property(e => e.NgayTinh).HasColumnType("datetime");
            entity.Property(e => e.NguoiChot)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.XepLoai)
                .HasMaxLength(2)
                .IsUnicode(false);
        });

        modelBuilder.Entity<HR_DIEMTHANG_CHAMTAY>(entity =>
        {
            entity.ToTable("HR_DIEMTHANG_CHAMTAY");

            entity.HasIndex(e => new { e.TaiKhoanId, e.Nam, e.Thang }, "IX_HR_DTCT_Ky").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Diem).HasColumnType("decimal(9, 2)");
            entity.Property(e => e.GhiChu).HasMaxLength(1000);
            entity.Property(e => e.Loai)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiCham)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoLan).HasDefaultValue(1);
            entity.Property(e => e.TieuChi)
                .HasMaxLength(30)
                .IsUnicode(false);
        });

        modelBuilder.Entity<HR_DIEMTHANG_DIEUCHINH>(entity =>
        {
            entity.ToTable("HR_DIEMTHANG_DIEUCHINH");

            entity.HasIndex(e => new { e.TaiKhoanId, e.Nam, e.Thang, e.TrangThai }, "IX_HR_DTDC_Ky");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GiaTriCu).HasColumnType("decimal(14, 2)");
            entity.Property(e => e.GiaTriMoi).HasColumnType("decimal(14, 2)");
            entity.Property(e => e.LyDo).HasMaxLength(1000);
            entity.Property(e => e.LyDoPhucHoi).HasMaxLength(500);
            entity.Property(e => e.NgayPhucHoi).HasColumnType("datetime");
            entity.Property(e => e.NgaySua)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiPhucHoi)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TrangThai).HasDefaultValue((byte)1);
            entity.Property(e => e.Truong)
                .HasMaxLength(60)
                .IsUnicode(false);
        });

        modelBuilder.Entity<HR_DIEMTHANG_DUAN>(entity =>
        {
            entity.HasKey(e => new { e.DiemThangId, e.DuAnId });

            entity.ToTable("HR_DIEMTHANG_DUAN");

            entity.Property(e => e.DiemTichLuy).HasColumnType("decimal(14, 2)");
            entity.Property(e => e.GioCong).HasColumnType("decimal(12, 2)");

            entity.HasOne(d => d.DiemThang).WithMany(p => p.HR_DIEMTHANG_DUANs)
                .HasForeignKey(d => d.DiemThangId)
                .HasConstraintName("FK_HR_DTDA_DT");
        });

        modelBuilder.Entity<HR_DIEMTHANG_KHIEUNAI>(entity =>
        {
            entity.ToTable("HR_DIEMTHANG_KHIEUNAI");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXuLy).HasColumnType("datetime");
            entity.Property(e => e.NguoiGui)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXuLy)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NoiDung).HasMaxLength(2000);
            entity.Property(e => e.PhanHoi).HasMaxLength(2000);

            entity.HasOne(d => d.DiemThang).WithMany(p => p.HR_DIEMTHANG_KHIEUNAIs)
                .HasForeignKey(d => d.DiemThangId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_HR_DTKN_DT");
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

        modelBuilder.Entity<HR_HOSO_CCCD>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_HOSO___3214EC078AAAED17");

            entity.ToTable("HR_HOSO_CCCD");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DuongDan).HasMaxLength(1000);
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.HoTen).HasMaxLength(200);
            entity.Property(e => e.Mat).HasMaxLength(10);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(100)
                .IsUnicode(false);
            entity.Property(e => e.TenFile).HasMaxLength(400);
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

        modelBuilder.Entity<HR_LUONG_DIEUCHINH>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_LUONG__3214EC0711716D2C");

            entity.ToTable("HR_LUONG_DIEUCHINH");

            entity.Property(e => e.GiaTriDieuChinh).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.GiaTriGoc).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.LyDo).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(100);
            entity.Property(e => e.NguoiTao).HasMaxLength(100);
            entity.Property(e => e.TenChiTieu).HasMaxLength(60);
        });

        modelBuilder.Entity<HR_LUONG_NGUOIKY>(entity =>
        {
            entity.ToTable("HR_LUONG_NGUOIKY");

            entity.HasIndex(e => new { e.VaiTro, e.NgayHieuLuc }, "IX_HR_LUONG_NGUOIKY_VaiTro_Ngay");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.ChucDanh).HasMaxLength(200);
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.HoTen).HasMaxLength(200);
            entity.Property(e => e.IsActive).HasDefaultValue(true);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(200);
            entity.Property(e => e.VaiTro)
                .HasMaxLength(20)
                .IsUnicode(false);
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

        modelBuilder.Entity<HR_PHUCAP_KY>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__HR_PHUCA__3214EC070B97F3CE");

            entity.ToTable("HR_PHUCAP_KY", tb => tb.HasTrigger("trg_NK_HR_PHUCAP_KY"));   // [01/12] nhật ký thay đổi tham số lương

            entity.HasIndex(e => new { e.Nam, e.Thang, e.NhanSuId }, "IX_HR_PHUCAP_KY_ky").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.LoaiPhuCap).HasMaxLength(100);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(100);
            entity.Property(e => e.NguoiTao).HasMaxLength(100);
            entity.Property(e => e.SoTien).HasColumnType("decimal(18, 2)");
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

            entity.HasOne(d => d.ChucVu).WithMany(p => p.HR_QUATRINH_BACLUONGs)
                .HasForeignKey(d => d.ChucVuId)
                .HasConstraintName("FK_HR_QUATRINH_BACLUONG_DM_CHUCVU");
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

        modelBuilder.Entity<HR_THUONGNAM_CANHAN>(entity =>
        {
            entity.ToTable("HR_THUONGNAM_CANHAN");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.DiemTichLuy).HasColumnType("decimal(16, 2)");
            entity.Property(e => e.SoTien).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.TyLe).HasColumnType("decimal(9, 6)");

            entity.HasOne(d => d.Quy).WithMany(p => p.HR_THUONGNAM_CANHANs)
                .HasForeignKey(d => d.QuyId)
                .HasConstraintName("FK_HR_TNCN_QUY");
        });

        modelBuilder.Entity<HR_THUONGNAM_QUY>(entity =>
        {
            entity.ToTable("HR_THUONGNAM_QUY");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.LaiLo).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.NgayChot).HasColumnType("datetime");
            entity.Property(e => e.NgayTinh).HasColumnType("datetime");
            entity.Property(e => e.NguoiChot)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoTienQuy).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.TongDiem).HasColumnType("decimal(16, 2)");
            entity.Property(e => e.TyLeTrich).HasColumnType("decimal(9, 4)");
        });

        modelBuilder.Entity<HR_TUYENDUNG_DOT>(entity =>
        {
            entity.ToTable("HR_TUYENDUNG_DOT");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Ma).HasMaxLength(30);
            entity.Property(e => e.MucLuongDen).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.MucLuongTu).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoLuong).HasDefaultValue(1);
            entity.Property(e => e.TieuDe).HasMaxLength(300);
            entity.Property(e => e.TrangThai).HasDefaultValue((byte)1);
        });

        modelBuilder.Entity<HR_TUYENDUNG_LICHSU>(entity =>
        {
            entity.ToTable("HR_TUYENDUNG_LICHSU");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);

            entity.HasOne(d => d.UngVien).WithMany(p => p.HR_TUYENDUNG_LICHSUs)
                .HasForeignKey(d => d.UngVienId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_HR_TUYENDUNG_LICHSU_UV");
        });

        modelBuilder.Entity<HR_TUYENDUNG_UNGVIEN>(entity =>
        {
            entity.ToTable("HR_TUYENDUNG_UNGVIEN");

            entity.HasIndex(e => new { e.DotId, e.Buoc }, "IX_HR_TUYENDUNG_UNGVIEN_Dot").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Buoc).HasDefaultValue((byte)1);
            entity.Property(e => e.CvUrl).HasMaxLength(1000);
            entity.Property(e => e.DienThoai).HasMaxLength(30);
            entity.Property(e => e.Email).HasMaxLength(200);
            entity.Property(e => e.HoTen).HasMaxLength(200);
            entity.Property(e => e.LichPhongVan).HasColumnType("datetime");
            entity.Property(e => e.LuongMongMuon).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.LyDoLoai).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguonUngTuyen).HasMaxLength(100);

            entity.HasOne(d => d.Dot).WithMany(p => p.HR_TUYENDUNG_UNGVIENs)
                .HasForeignKey(d => d.DotId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_HR_TUYENDUNG_UNGVIEN_DOT");
        });

        modelBuilder.Entity<HT_GIOCONG_TUDONG_CAUHINH>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_HT_GCTD_CAUHINH");

            entity.ToTable("HT_GIOCONG_TUDONG_CAUHINH");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.BatTat).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<HT_GIOCONG_TUDONG_LOAI>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_HT_GCTD_LOAI");

            entity.ToTable("HT_GIOCONG_TUDONG_LOAI");

            entity.HasIndex(e => e.Ma, "UX_HT_GCTD_LOAI_Ma").IsUnique();

            entity.HasIndex(e => e.Route, "UX_HT_GCTD_LOAI_Route").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.BatTat).HasDefaultValue(true);
            entity.Property(e => e.Ma)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.MoTa).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.Route)
                .HasMaxLength(200)
                .IsUnicode(false);
            entity.Property(e => e.Ten).HasMaxLength(200);
            entity.Property(e => e.ThuTu).HasDefaultValue(100);
        });

        modelBuilder.Entity<HT_GIOCONG_TUDONG_NHATKY>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_HT_GCTD_NHATKY");

            entity.ToTable("HT_GIOCONG_TUDONG_NHATKY");

            entity.HasIndex(e => new { e.UserName, e.Ngay, e.Loai, e.DuAnId }, "IX_HT_GCTD_NHATKY_Gom");

            entity.HasIndex(e => new { e.Loai, e.RefId }, "IX_HT_GCTD_NHATKY_Ref").HasFilter("([RefId] IS NOT NULL)");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Loai)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.MoTa).HasMaxLength(500);
            entity.Property(e => e.ThoiGian)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.UserName)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<HT_VITRI_MACDINH>(entity =>
        {
            entity.ToTable("HT_VITRI_MACDINH");

            entity.HasIndex(e => e.DonViId, "UX_HT_VITRI_MACDINH_CONGTY")
                .IsUnique()
                .HasFilter("([Loai]='CONGTY')");

            entity.HasIndex(e => e.TaiKhoanId, "UX_HT_VITRI_MACDINH_NHA")
                .IsUnique()
                .HasFilter("([Loai]='NHA')");

            entity.HasIndex(e => new { e.Loai, e.RefId }, "UX_HT_VITRI_MACDINH_REF")
                .IsUnique()
                .HasFilter("([RefId] IS NOT NULL)");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.BanKinhM).HasDefaultValue(200);
            entity.Property(e => e.DiaChi).HasMaxLength(500);
            entity.Property(e => e.LAT).HasColumnType("decimal(12, 8)");
            entity.Property(e => e.LON).HasColumnType("decimal(12, 8)");
            entity.Property(e => e.Loai)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.NgaySua)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.Ten).HasMaxLength(200);
        });

        modelBuilder.Entity<KH_BAOGIA_CONGVIEC>(entity =>
        {
            entity.ToTable("KH_BAOGIA_CONGVIEC");

            entity.HasIndex(e => e.CongViecId, "IX_KH_BGCV_CongViec");

            entity.HasIndex(e => new { e.BaoGiaId, e.KhoaNoiDung }, "UX_KH_BGCV_Khoa").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.KhoaNoiDung).HasMaxLength(32);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");

            entity.HasOne(d => d.BaoGia).WithMany(p => p.KH_BAOGIA_CONGVIECs)
                .HasForeignKey(d => d.BaoGiaId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KH_BGCV_BAOGIA");

            entity.HasOne(d => d.CongViec).WithMany(p => p.KH_BAOGIA_CONGVIECs)
                .HasForeignKey(d => d.CongViecId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KH_BGCV_CONGVIEC");
        });

        modelBuilder.Entity<KH_BAOGIA_DONG>(entity =>
        {
            entity.ToTable("KH_BAOGIA_DONG");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.DonGia).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.DonViTinh).HasMaxLength(50);
            entity.Property(e => e.NhomDoanhThu)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.NoiDung).HasMaxLength(1000);
            entity.Property(e => e.SoLuong).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.ThanhTien).HasColumnType("decimal(18, 0)");

            entity.HasOne(d => d.BaoGia).WithMany(p => p.KH_BAOGIA_DONGs)
                .HasForeignKey(d => d.BaoGiaId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KH_BAOGIA_DONG_BG");
        });

        modelBuilder.Entity<KH_BAOGIA_DOT>(entity =>
        {
            entity.ToTable("KH_BAOGIA_DOT");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.MocDieuKien).HasMaxLength(1000);
            entity.Property(e => e.TenDot).HasMaxLength(300);
            entity.Property(e => e.TyLePhanTram).HasColumnType("decimal(5, 2)");

            entity.HasOne(d => d.BaoGia).WithMany(p => p.KH_BAOGIA_DOTs)
                .HasForeignKey(d => d.BaoGiaId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KH_BAOGIA_DOT_BG");
        });

        modelBuilder.Entity<KH_BAOGIum>(entity =>
        {
            entity.ToTable("KH_BAOGIA");

            entity.HasIndex(e => e.DuAnId, "IX_KH_BAOGIA_DuAn").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.MauIn)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.NgayChapNhan).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.SoBaoGia).HasMaxLength(30);
            entity.Property(e => e.ThueSuat)
                .HasDefaultValue(10m)
                .HasColumnType("decimal(5, 2)");
            entity.Property(e => e.TienThue).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.TieuDe).HasMaxLength(500);
            entity.Property(e => e.TongCong).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.TongTruocThue).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.TrangThai).HasDefaultValue((byte)1);
            entity.Property(e => e.TuyChonIn).HasMaxLength(2000);

            entity.HasOne(d => d.ChuDauTu).WithMany(p => p.KH_BAOGIa)
                .HasForeignKey(d => d.ChuDauTuId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KH_BAOGIA_DM_CHUDAUTU");

            entity.HasOne(d => d.CoHoi).WithMany(p => p.KH_BAOGIa)
                .HasForeignKey(d => d.CoHoiId)
                .HasConstraintName("FK_KH_BAOGIA_COHOI");

            entity.HasOne(d => d.DonVi).WithMany(p => p.KH_BAOGIa)
                .HasForeignKey(d => d.DonViId)
                .HasConstraintName("FK_KH_BAOGIA_DONVI");
        });

        modelBuilder.Entity<KH_CHAMSOC>(entity =>
        {
            entity.ToTable("KH_CHAMSOC");

            entity.HasIndex(e => new { e.ChuDauTuId, e.ThoiGian }, "IX_KH_CHAMSOC_ChuDauTu").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.CoHoiId, "IX_KH_CHAMSOC_CoHoi").HasFilter("([CoHoiId] IS NOT NULL AND [IsDeleted]=(0))");

            entity.HasIndex(e => new { e.NguoiPhuTrachId, e.NgayHenTiep }, "IX_KH_CHAMSOC_Nhac").HasFilter("([NgayHenTiep] IS NOT NULL AND [IsHoanThanh]=(0) AND [IsDeleted]=(0))");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.KetQua).HasMaxLength(1000);
            entity.Property(e => e.NgayHenTiep).HasColumnType("datetime");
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.ThoiGian).HasColumnType("datetime");
            entity.Property(e => e.TieuDe).HasMaxLength(500);

            entity.HasOne(d => d.ChuDauTu).WithMany(p => p.KH_CHAMSOCs)
                .HasForeignKey(d => d.ChuDauTuId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KH_CHAMSOC_DM_CHUDAUTU");

            entity.HasOne(d => d.CoHoi).WithMany(p => p.KH_CHAMSOCs)
                .HasForeignKey(d => d.CoHoiId)
                .HasConstraintName("FK_KH_CHAMSOC_KH_COHOI");

            entity.HasOne(d => d.NguoiLienHe).WithMany(p => p.KH_CHAMSOCs)
                .HasForeignKey(d => d.NguoiLienHeId)
                .HasConstraintName("FK_KH_CHAMSOC_KH_NGUOILIENHE");
        });

        modelBuilder.Entity<KH_COHOI>(entity =>
        {
            entity.ToTable("KH_COHOI");

            entity.HasIndex(e => e.ChuDauTuId, "IX_KH_COHOI_ChuDauTu").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.NguoiPhuTrachId, e.GiaiDoanId }, "IX_KH_COHOI_PhuTrach").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.MaCoHoi, "UX_KH_COHOI_Ma")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.ChiPhiDuKien).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.DoiThu).HasMaxLength(500);
            entity.Property(e => e.GiaTriDuKien).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.GiaiDoanId).HasDefaultValue(1);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.LyDoThua).HasMaxLength(500);
            entity.Property(e => e.MaCoHoi).HasMaxLength(50);
            entity.Property(e => e.NgayDong).HasColumnType("datetime");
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguonKhach).HasMaxLength(200);
            entity.Property(e => e.TenCoHoi).HasMaxLength(500);

            entity.HasOne(d => d.ChuDauTu).WithMany(p => p.KH_COHOIs)
                .HasForeignKey(d => d.ChuDauTuId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KH_COHOI_DM_CHUDAUTU");

            entity.HasOne(d => d.GiaiDoan).WithMany(p => p.KH_COHOIs)
                .HasForeignKey(d => d.GiaiDoanId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KH_COHOI_SYS_GIAIDOANCOHOI");

            entity.HasOne(d => d.NguoiLienHe).WithMany(p => p.KH_COHOIs)
                .HasForeignKey(d => d.NguoiLienHeId)
                .HasConstraintName("FK_KH_COHOI_KH_NGUOILIENHE");
        });

        modelBuilder.Entity<KH_COHOI_LICHSU>(entity =>
        {
            entity.ToTable("KH_COHOI_LICHSU");

            entity.HasIndex(e => new { e.CoHoiId, e.NgayTao }, "IX_KH_COHOI_LICHSU_CoHoi");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.GiaTriDuKien).HasColumnType("decimal(18, 0)");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);

            entity.HasOne(d => d.CoHoi).WithMany(p => p.KH_COHOI_LICHSUs)
                .HasForeignKey(d => d.CoHoiId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KH_COHOI_LICHSU_KH_COHOI");
        });

        modelBuilder.Entity<KH_NGUOILIENHE>(entity =>
        {
            entity.ToTable("KH_NGUOILIENHE");

            entity.HasIndex(e => e.ChuDauTuId, "IX_KH_NGUOILIENHE_ChuDauTu").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.ChuDauTuId, "UX_KH_NGUOILIENHE_Chinh")
                .IsUnique()
                .HasFilter("([IsChinh]=(1) AND [IsDeleted]=(0))");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.ChucVu).HasMaxLength(256);
            entity.Property(e => e.DienThoai).HasMaxLength(50);
            entity.Property(e => e.Email).HasMaxLength(200);
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.HoTen).HasMaxLength(256);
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
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);

            entity.HasOne(d => d.ChuDauTu).WithOne(p => p.KH_NGUOILIENHE)
                .HasForeignKey<KH_NGUOILIENHE>(d => d.ChuDauTuId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KH_NGUOILIENHE_DM_CHUDAUTU");
        });

        modelBuilder.Entity<KT_BUTTOAN>(entity =>
        {
            entity.ToTable("KT_BUTTOAN");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CheDo)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.ChungTuGocType).HasMaxLength(50);
            entity.Property(e => e.DienGiai).HasMaxLength(1000);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(100);
            entity.Property(e => e.SoChungTu).HasMaxLength(50);
            entity.Property(e => e.TongTien).HasColumnType("decimal(18, 2)");

            entity.HasOne(d => d.DuAn).WithMany(p => p.KT_BUTTOANs)
                .HasForeignKey(d => d.DuAnId)
                .HasConstraintName("FK_KT_BUTTOAN_DUAN");
        });

        modelBuilder.Entity<KT_BUTTOAN_CHITIET>(entity =>
        {
            entity.ToTable("KT_BUTTOAN_CHITIET");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.DienGiai).HasMaxLength(1000);
            entity.Property(e => e.DoiTuongType).HasMaxLength(50);
            entity.Property(e => e.Dong).HasDefaultValue(1);
            entity.Property(e => e.SoTien).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TaiKhoanCo)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.TaiKhoanNo)
                .HasMaxLength(20)
                .IsUnicode(false);

            entity.HasOne(d => d.ButToan).WithMany(p => p.KT_BUTTOAN_CHITIETs)
                .HasForeignKey(d => d.ButToanId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KT_BTCT_BUTTOAN");
        });

        modelBuilder.Entity<KT_HOADON>(entity =>
        {
            entity.ToTable("KT_HOADON");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CheDo)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.ChungTuGocType).HasMaxLength(50);
            entity.Property(e => e.DoiTac).HasMaxLength(300);
            entity.Property(e => e.KyHieu).HasMaxLength(20);
            entity.Property(e => e.Loai)
                .HasMaxLength(5)
                .IsUnicode(false);
            entity.Property(e => e.MST).HasMaxLength(20);
            entity.Property(e => e.MaCQT).HasMaxLength(50);
            entity.Property(e => e.MauSo).HasMaxLength(20);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(100);
            entity.Property(e => e.NhomDoanhThu)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.NoiDung).HasMaxLength(500);
            entity.Property(e => e.SoHoaDon).HasMaxLength(20);
            entity.Property(e => e.TaiKhoanChiPhi)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.ThueSuat).HasColumnType("decimal(5, 2)");
            entity.Property(e => e.TienThue).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TienTruocThue).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TongThanhToan).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TrangThai)
                .HasMaxLength(30)
                .HasDefaultValue("Nháp");

            entity.HasOne(d => d.ChuDauTu).WithMany(p => p.KT_HOADONs)
                .HasForeignKey(d => d.ChuDauTuId)
                .HasConstraintName("FK_KT_HOADON_DM_CHUDAUTU");

            entity.HasOne(d => d.NhomDoanhThuNavigation).WithMany(p => p.KT_HOADONs)
                .HasPrincipalKey(p => p.Ma)
                .HasForeignKey(d => d.NhomDoanhThu)
                .HasConstraintName("FK_KT_HOADON_NhomDoanhThu");
        });

        modelBuilder.Entity<KT_HOPDONG_THUTRUOC>(entity =>
        {
            entity.ToTable("KT_HOPDONG_THUTRUOC");

            entity.HasIndex(e => e.DotThanhToanId, "IX_KT_HDTT_Dot").HasFilter("([IsDeleted]=(0) AND [DotThanhToanId] IS NOT NULL)");

            entity.HasIndex(e => e.HopDongId, "IX_KT_HDTT_HopDong").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.PhieuThuId, "IX_KT_HDTT_PhieuThu").HasFilter("([IsDeleted]=(0) AND [PhieuThuId] IS NOT NULL)");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.Loai)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.SoTien).HasColumnType("decimal(18, 2)");

            entity.HasOne(d => d.DotThanhToan).WithMany(p => p.KT_HOPDONG_THUTRUOCs)
                .HasForeignKey(d => d.DotThanhToanId)
                .HasConstraintName("FK_KT_HDTT_DOT");

            entity.HasOne(d => d.HopDong).WithMany(p => p.KT_HOPDONG_THUTRUOCs)
                .HasForeignKey(d => d.HopDongId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_KT_HDTT_HOPDONG");

            entity.HasOne(d => d.PhieuThu).WithMany(p => p.KT_HOPDONG_THUTRUOCs)
                .HasForeignKey(d => d.PhieuThuId)
                .HasConstraintName("FK_KT_HDTT_PHIEUTHU");
        });

        modelBuilder.Entity<KT_NHOMDOANHTHU>(entity =>
        {
            entity.ToTable("KT_NHOMDOANHTHU");

            entity.HasIndex(e => e.Ma, "UQ_KT_NHOMDOANHTHU_Ma").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.Ma)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.MoTa).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.TaiKhoanTT133)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.TaiKhoanTT200)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.Ten).HasMaxLength(200);
            entity.Property(e => e.ThuTu).HasDefaultValue(100);
            entity.Property(e => e.ThueSuatMacDinh).HasColumnType("decimal(5, 2)");
        });

        modelBuilder.Entity<KT_SAOKE_GIAODICH>(entity =>
        {
            entity.ToTable("KT_SAOKE_GIAODICH");

            entity.HasIndex(e => e.NgayGiaoDich, "IX_KT_SKGD_Ngay");

            entity.HasIndex(e => e.KhoaTrung, "UX_KT_SKGD_KhoaTrung").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.KhoaTrung)
                .HasMaxLength(64)
                .IsUnicode(false)
                .IsFixedLength();
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NoiDung).HasMaxLength(500);
            entity.Property(e => e.SoGiaoDich).HasMaxLength(100);
            entity.Property(e => e.SoTien).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.TrangThai)
                .HasMaxLength(10)
                .IsUnicode(false);

            entity.HasOne(d => d.DotThanhToan).WithMany(p => p.KT_SAOKE_GIAODICHes)
                .HasForeignKey(d => d.DotThanhToanId)
                .HasConstraintName("FK_KT_SKGD_DOT");

            entity.HasOne(d => d.HoaDon).WithMany(p => p.KT_SAOKE_GIAODICHes)
                .HasForeignKey(d => d.HoaDonId)
                .HasConstraintName("FK_KT_SKGD_HD");

            entity.HasOne(d => d.HopDong).WithMany(p => p.KT_SAOKE_GIAODICHes)
                .HasForeignKey(d => d.HopDongId)
                .HasConstraintName("FK_KT_SKGD_HOPDONG");

            entity.HasOne(d => d.PhieuThu).WithMany(p => p.KT_SAOKE_GIAODICHes)
                .HasForeignKey(d => d.PhieuThuId)
                .HasConstraintName("FK_KT_SKGD_PT");

            entity.HasOne(d => d.TaiKhoanChuyen).WithMany(p => p.KT_SAOKE_GIAODICHes)
                .HasForeignKey(d => d.TaiKhoanChuyenId)
                .HasConstraintName("FK_KT_SKGD_TK");
        });

        modelBuilder.Entity<KT_TAIKHOAN>(entity =>
        {
            entity.ToTable("KT_TAIKHOAN");

            entity.HasIndex(e => new { e.CheDo, e.SoHieu }, "UX_KT_TAIKHOAN_CheDo_SoHieu")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CapTK).HasDefaultValue(1);
            entity.Property(e => e.CheDo)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.LoaiTK).HasMaxLength(50);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(100);
            entity.Property(e => e.SoHieu)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.SoHieuCha)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.Ten).HasMaxLength(300);
            entity.Property(e => e.TinhChat).HasMaxLength(20);
        });

        modelBuilder.Entity<KT_TSCD>(entity =>
        {
            entity.ToTable("KT_TSCD");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.BoPhan).HasMaxLength(150);
            entity.Property(e => e.CheDo)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.GiaTriDaKH).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.Loai)
                .HasMaxLength(10)
                .IsUnicode(false)
                .HasDefaultValue("TSCD");
            entity.Property(e => e.Ma).HasMaxLength(30);
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(100);
            entity.Property(e => e.Nguon)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.NguyenGia).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.NhomTS).HasMaxLength(100);
            entity.Property(e => e.PhuongPhap)
                .HasMaxLength(30)
                .HasDefaultValue("Đường thẳng");
            entity.Property(e => e.SoKyKhauHao).HasDefaultValue(12);
            entity.Property(e => e.TaiKhoanChiPhi)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.TaiKhoanKH)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.TaiKhoanTS)
                .HasMaxLength(10)
                .IsUnicode(false);
            entity.Property(e => e.Ten).HasMaxLength(300);
            entity.Property(e => e.TrangThai)
                .HasMaxLength(30)
                .HasDefaultValue("Đang dùng");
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

        modelBuilder.Entity<NHANSUCHINHLY>(entity =>
        {
            entity.ToTable("NHANSUCHINHLY");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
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

        modelBuilder.Entity<NHANSUCHINHLY_CONGVIEC>(entity =>
        {
            entity.ToTable("NHANSUCHINHLY_CONGVIEC");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.NgayApDung).HasColumnType("datetime");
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

        modelBuilder.Entity<NHANSUCHINHLY_NOILAMVIEC>(entity =>
        {
            entity.ToTable("NHANSUCHINHLY_NOILAMVIEC");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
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
        });

        modelBuilder.Entity<NHANSU_DANHHIEU_PHONGTANG>(entity =>
        {
            entity.ToTable("NHANSU_DANHHIEU_PHONGTANG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.CoQuanQuyetDinh).HasMaxLength(500);
            entity.Property(e => e.LoaiDanhHieuId).HasComment("1. Chính quyền/chuyên môn, 2. Đảng, 3. Đoàn thể");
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
            entity.Property(e => e.TenDanhHieu).HasMaxLength(500);
        });

        modelBuilder.Entity<NHANSU_DIENBIENBACLUONG>(entity =>
        {
            entity.ToTable("NHANSU_DIENBIENBACLUONG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayApDung).HasColumnType("datetime");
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

        modelBuilder.Entity<NHANSU_DIENBIENCHUCDANH>(entity =>
        {
            entity.ToTable("NHANSU_DIENBIENCHUCDANH");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayApDung).HasColumnType("datetime");
            entity.Property(e => e.NgayBatDau).HasColumnType("datetime");
            entity.Property(e => e.NgayKetThuc).HasColumnType("datetime");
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

        modelBuilder.Entity<NHANSU_KYNANG>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__NHANSU_K__3214EC078103CE80");

            entity.ToTable("NHANSU_KYNANG");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CapDo).HasDefaultValue(1);
            entity.Property(e => e.ChungChi).HasMaxLength(255);
            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(100)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(100)
                .IsUnicode(false);

            entity.HasOne(d => d.KyNang).WithMany(p => p.NHANSU_KYNANGs)
                .HasForeignKey(d => d.KyNangId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__NHANSU_KY__KyNan__69C77D4C");

            entity.HasOne(d => d.NhanSu).WithMany(p => p.NHANSU_KYNANGs)
                .HasForeignKey(d => d.NhanSuId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__NHANSU_KY__NhanS__68D35913");
        });

        modelBuilder.Entity<NHANSU_LICHSU_PHAPLUAT>(entity =>
        {
            entity.ToTable("NHANSU_LICHSU_PHAPLUAT");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.CoQuanXuLy).HasMaxLength(500);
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

        modelBuilder.Entity<NHANSU_LUONGCOBAN>(entity =>
        {
            entity.ToTable("NHANSU_LUONGCOBAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayApDung).HasColumnType("datetime");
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

        modelBuilder.Entity<NHANSU_NUOCNGOAI_DADI>(entity =>
        {
            entity.ToTable("NHANSU_NUOCNGOAI_DADI");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MucDichId).HasComment("1: Việc riêng, 2: Công tác/học tập, 3: Theo đoàn");
            entity.Property(e => e.NgayDi).HasColumnType("datetime");
            entity.Property(e => e.NgayQuyetDinh).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayVe).HasColumnType("datetime");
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
            entity.Property(e => e.SoQuyetDinh).HasMaxLength(256);
        });

        modelBuilder.Entity<NHANSU_PHUCAP_COMTRUA>(entity =>
        {
            entity.ToTable("NHANSU_PHUCAP_COMTRUA");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayApDung).HasColumnType("datetime");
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

        modelBuilder.Entity<NHANSU_PHUCAP_COMTRUA_CHITIET>(entity =>
        {
            entity.ToTable("NHANSU_PHUCAP_COMTRUA_CHITIET");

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

        modelBuilder.Entity<NHANSU_PHUCAP_KHAC>(entity =>
        {
            entity.ToTable("NHANSU_PHUCAP_KHAC");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DenNgay).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayThucHien).HasColumnType("datetime");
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
            entity.Property(e => e.TuNgay).HasColumnType("datetime");
        });

        modelBuilder.Entity<NHANSU_PHUCAP_KHAC_CHITIET>(entity =>
        {
            entity.ToTable("NHANSU_PHUCAP_KHAC_CHITIET");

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

        modelBuilder.Entity<NHANSU_PHUCAP_XANGXE>(entity =>
        {
            entity.ToTable("NHANSU_PHUCAP_XANGXE");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayApDung).HasColumnType("datetime");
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

        modelBuilder.Entity<NHANSU_PHUCAP_XANGXE_CHITIET>(entity =>
        {
            entity.ToTable("NHANSU_PHUCAP_XANGXE_CHITIET");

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

        modelBuilder.Entity<NHANSU_QUANHEGIADINH>(entity =>
        {
            entity.ToTable("NHANSU_QUANHEGIADINH");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.CCCDNguoiThan)
                .HasMaxLength(50)
                .IsUnicode(false);
            entity.Property(e => e.DiaChiThuongTru).HasMaxLength(500);
            entity.Property(e => e.HoTenNguoiThan).HasMaxLength(300);
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.MucDichNuocNgoai).HasMaxLength(500);
            entity.Property(e => e.NgayCap).HasColumnType("datetime");
            entity.Property(e => e.NgayDiNuocNgoai).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayVeNuocNgoai).HasColumnType("datetime");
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
            entity.Property(e => e.NoiOHienTai).HasMaxLength(500);
            entity.Property(e => e.NuocDangO).HasMaxLength(500);
            entity.Property(e => e.QuaTrinhCongTac).HasMaxLength(500);
        });

        modelBuilder.Entity<NHANSU_QUANLYHOPDONG>(entity =>
        {
            entity.ToTable("NHANSU_QUANLYHOPDONG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.HD_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.HD_TuNgay).HasColumnType("datetime");
            entity.Property(e => e.NgayHopDong).HasColumnType("datetime");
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

        modelBuilder.Entity<NHANSU_QUANLYKHENTHUONGKYLUAT>(entity =>
        {
            entity.ToTable("NHANSU_QUANLYKHENTHUONGKYLUAT");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.LoaiQuyetDinhId).HasComment("0: Khen thưởng, 1: Kỷ luật");
            entity.Property(e => e.MucDoViPhamId).HasComment("0: Thấp, 1: Trung bình, 2: Cao");
            entity.Property(e => e.NgayKhenThuong).HasColumnType("datetime");
            entity.Property(e => e.NgayQuyetDinh).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiKy).HasMaxLength(256);
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguonGoc).HasMaxLength(256);
            entity.Property(e => e.NhanSuId).IsUnicode(false);
            entity.Property(e => e.SoQuyetDinh).HasMaxLength(256);
            entity.Property(e => e.THKyLuat_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.THKyLuat_TuNgay).HasColumnType("datetime");
        });

        modelBuilder.Entity<NHANSU_QUATRINHDAOTAO>(entity =>
        {
            entity.ToTable("NHANSU_QUATRINHDAOTAO");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.ChuyenNganhDaoTao).HasMaxLength(500);
            entity.Property(e => e.DenNgay).HasColumnType("datetime");
            entity.Property(e => e.NgayCapBangTotNghiep).HasColumnType("datetime");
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
            entity.Property(e => e.TruongDaoTao).HasMaxLength(500);
            entity.Property(e => e.TuNgay).HasColumnType("datetime");
            entity.Property(e => e.VanBangChungChi).HasMaxLength(500);
        });

        modelBuilder.Entity<NHANSU_QUATRINH_CONGTAC>(entity =>
        {
            entity.ToTable("NHANSU_QUATRINH_CONGTAC");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.ChucDanh).HasMaxLength(500);
            entity.Property(e => e.DenNgay).HasColumnType("datetime");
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
            entity.Property(e => e.TuNgay).HasColumnType("datetime");
        });

        modelBuilder.Entity<NHANSU_QUATRINH_LICHSU>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__NHANSU_Q__3214EC071137CDE8");

            entity.ToTable("NHANSU_QUATRINH_LICHSU");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.DenNgay).HasColumnType("datetime");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasDefaultValue("system");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasDefaultValue("system");
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.ToChucLienQuan).HasMaxLength(500);
            entity.Property(e => e.TuNgay).HasColumnType("datetime");
        });

        modelBuilder.Entity<NHANSU_VITRICONGTAC>(entity =>
        {
            entity.ToTable("NHANSU_VITRICONGTAC");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DenNgay).HasColumnType("datetime");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayQuyetDinh).HasColumnType("datetime");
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
            entity.Property(e => e.NoiDungVanBan).HasMaxLength(500);
            entity.Property(e => e.SoQuyetDinh).HasMaxLength(250);
            entity.Property(e => e.TuNgay).HasColumnType("datetime");
        });

        modelBuilder.Entity<NS_LAMVIECTAINHA>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_NS_LamViecTaiNha");

            entity.ToTable("NS_LAMVIECTAINHA");

            entity.HasIndex(e => e.DonViId, "IX_NS_LAMVIECTAINHA_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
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

            entity.HasIndex(e => e.DonViId, "IX_NS_NGHIPHEP_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DenNgay).HasColumnType("datetime");
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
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

        modelBuilder.Entity<NV_QUYETDINHDAOTAOBOIDUONG>(entity =>
        {
            entity.ToTable("NV_QUYETDINHDAOTAOBOIDUONG");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DenNgay).HasColumnType("datetime");
            entity.Property(e => e.HinhThucId).HasComment("0. Trực tiếp, 1. Trực tuyến");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.KinhPhi).HasDefaultValue(0.0);
            entity.Property(e => e.LopDaoTao).HasMaxLength(500);
            entity.Property(e => e.NgayQuyetDinh).HasColumnType("datetime");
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
            entity.Property(e => e.NoiDaoTao).HasMaxLength(500);
            entity.Property(e => e.SoNgay).HasDefaultValue(0);
            entity.Property(e => e.SoQuyetDinh).HasMaxLength(256);
            entity.Property(e => e.TuNgay).HasColumnType("datetime");
            entity.Property(e => e.VanBangChungChi).HasMaxLength(500);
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

            entity.HasIndex(e => e.DonViId, "IX_QLBH_BANHANG_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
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

            entity.HasIndex(e => e.DonViId, "IX_QLBH_PHIEUNHAP_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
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

        modelBuilder.Entity<QUYETDINHDAOTAOBOIDUONG_NHANSU>(entity =>
        {
            entity.ToTable("QUYETDINHDAOTAOBOIDUONG_NHANSU");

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

        modelBuilder.Entity<SYS_GIAIDOANCOHOI>(entity =>
        {
            entity.ToTable("SYS_GIAIDOANCOHOI");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.TenGoi).HasMaxLength(200);
        });

        modelBuilder.Entity<SYS_LOAILUANCHUYEN>(entity =>
        {
            entity.ToTable("SYS_LOAILUANCHUYEN");

            entity.Property(e => e.Id).ValueGeneratedNever();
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

        modelBuilder.Entity<SYS_MOIQUANHE>(entity =>
        {
            entity.ToTable("SYS_MOIQUANHE");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.MoiQuanHe).HasMaxLength(100);
        });

        modelBuilder.Entity<SYS_NHANSU_QUANLYNHANUOC>(entity =>
        {
            entity.ToTable("SYS_NHANSU_QUANLYNHANUOC");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.IsDeleted).HasComment("Cho biết dòng dữ liệu bị xóa hay không (0: chưa bị xóa; 1: bị xóa)");
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.NgaySua)
                .HasComment("Ngày sửa (lần cuối)")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasComment("Ngày tạo ")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXoa)
                .HasComment("Ngày xóa")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasComment("");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasComment("");
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasComment("");
        });

        modelBuilder.Entity<SYS_NHANSU_TINHTRANGHONNHAN>(entity =>
        {
            entity.ToTable("SYS_NHANSU_TINHTRANGHONNHAN");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.IsDeleted).HasComment("Cho biết dòng dữ liệu bị xóa hay không (0: chưa bị xóa; 1: bị xóa)");
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.NgaySua)
                .HasComment("Ngày sửa (lần cuối)")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasComment("Ngày tạo ")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXoa)
                .HasComment("Ngày xóa")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasComment("");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasComment("");
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasComment("");
        });

        modelBuilder.Entity<SYS_NHANSU_TRINHDOCHUYENMON>(entity =>
        {
            entity.ToTable("SYS_NHANSU_TRINHDOCHUYENMON");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.IsDeleted).HasComment("Cho biết dòng dữ liệu bị xóa hay không (0: chưa bị xóa; 1: bị xóa)");
            entity.Property(e => e.Ma).HasMaxLength(256);
            entity.Property(e => e.NgaySua)
                .HasComment("Ngày sửa (lần cuối)")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasComment("Ngày tạo ")
                .HasColumnType("datetime");
            entity.Property(e => e.NgayXoa)
                .HasComment("Ngày xóa")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasComment("");
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasComment("");
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false)
                .HasComment("");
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

        modelBuilder.Entity<SYS_QUANLYDUAN_TRANGTHAI>(entity =>
        {
            entity.ToTable("SYS_QUANLYDUAN_TRANGTHAI");

            entity.Property(e => e.Id).ValueGeneratedNever();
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

        modelBuilder.Entity<SYS_TAICHINH_NGUONCHI>(entity =>
        {
            entity.ToTable("SYS_TAICHINH_NGUONCHI");

            entity.Property(e => e.Id).ValueGeneratedNever();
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

        modelBuilder.Entity<SYS_TRANGTHAITAISAN>(entity =>
        {
            entity.ToTable("SYS_TRANGTHAITAISAN");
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

            entity.HasIndex(e => e.DonViId, "IX_TAICHINH_QUANLYCHI_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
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
            entity.Property(e => e.NguonChiId).HasComment("1: Chi phí dự án, 2: Chi phí quản lý, 3: Quỹ công ty...");
            entity.Property(e => e.SoHopDong).HasMaxLength(256);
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
            entity.Property(e => e.NoiDungChiPhi).HasMaxLength(500);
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

        modelBuilder.Entity<TAICHINH_QUANLYCHI_DINHKHOAN>(entity =>
        {
            entity.ToTable("TAICHINH_QUANLYCHI_DINHKHOAN");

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

            entity.HasIndex(e => e.DonViId, "IX_TAICHINH_QUANLYTHU_DonViId");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.DonViId).HasDefaultValueSql("([dbo].[fn_DonViHienHanh]())");
            entity.Property(e => e.IsDuyet).HasDefaultValue(false);
            entity.Property(e => e.IsHoaDonVAT).HasDefaultValue(false);
            entity.Property(e => e.NgayChungTu).HasColumnType("datetime");
            entity.Property(e => e.NgayKy).HasColumnType("datetime");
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

            entity.HasIndex(e => e.NhanSuId, "UX_TAIKHOAN_NhanSuId")
                .IsUnique()
                .HasFilter("([NhanSuId] IS NOT NULL)");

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

        modelBuilder.Entity<TAIKHOAN_DONVI>(entity =>
        {
            entity.ToTable("TAIKHOAN_DONVI");

            entity.HasIndex(e => e.TaiKhoanId, "IX_TKDV_DangChon").HasFilter("([IsDangChon]=(1))");

            entity.HasIndex(e => new { e.TaiKhoanId, e.DonViId }, "UQ_TAIKHOAN_DONVI").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
            entity.Property(e => e.NguoiSua)
                .HasMaxLength(100)
                .IsUnicode(false);
            entity.Property(e => e.NguoiTao)
                .HasMaxLength(100)
                .IsUnicode(false);

            entity.HasOne(d => d.DonVi).WithMany(p => p.TAIKHOAN_DONVIs)
                .HasForeignKey(d => d.DonViId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_TKDV_DONVI");

            entity.HasOne(d => d.TaiKhoan).WithMany(p => p.TAIKHOAN_DONVIs)
                .HasForeignKey(d => d.TaiKhoanId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_TKDV_TAIKHOAN");

            entity.HasOne(d => d.VaiTro).WithMany(p => p.TAIKHOAN_DONVIs)
                .HasForeignKey(d => d.VaiTroId)
                .HasConstraintName("FK_TKDV_VAITRO");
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
            entity.Property(e => e.ChieuCao).HasMaxLength(50);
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
            entity.Property(e => e.NgayCapSoBHXH).HasColumnType("datetime");
            entity.Property(e => e.NgayKetThucHopDong).HasColumnType("datetime");
            entity.Property(e => e.NgayKyHopDong).HasColumnType("datetime");
            entity.Property(e => e.NgayNhapNgu).HasColumnType("datetime");
            entity.Property(e => e.NgaySinh).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgayVaoCty).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NgayXuatNgu).HasColumnType("datetime");
            entity.Property(e => e.NguoiSua).HasMaxLength(256);
            entity.Property(e => e.NguoiTao).HasMaxLength(256);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256);
            entity.Property(e => e.NhomMau).HasMaxLength(50);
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
            entity.Property(e => e.NgayDuocGiao).HasColumnType("datetime");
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
            entity.Property(e => e.TrangThaiId)
                .HasDefaultValue(1)
                .HasComment("ID tham chiếu theo bảng SYS_TRANGTHAITAISAN");
        });

        modelBuilder.Entity<THONGTINTAISAN_CHUYENGIAO>(entity =>
        {
            entity.ToTable("THONGTINTAISAN_CHUYENGIAO");

            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.NgayGiao)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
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

        modelBuilder.Entity<THONGTINTAISAN_LICHSUSUDUNG>(entity =>
        {
            entity.ToTable("THONGTINTAISAN_LICHSUSUDUNG");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.NgayApDung)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime");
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

        modelBuilder.Entity<V_TAIKHOAN_NHANSU>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("V_TAIKHOAN_NHANSU");

            entity.Property(e => e.CCCD).HasMaxLength(50);
            entity.Property(e => e.ChieuCao).HasMaxLength(50);
            entity.Property(e => e.Email).HasMaxLength(256);
            entity.Property(e => e.HeSoLuong).HasColumnType("decimal(18, 4)");
            entity.Property(e => e.HoLot).HasMaxLength(200);
            entity.Property(e => e.HoTen).HasMaxLength(500);
            entity.Property(e => e.MaNhanSu).HasMaxLength(100);
            entity.Property(e => e.MaSoThueCaNhan).HasMaxLength(50);
            entity.Property(e => e.MatKhauSalt).HasMaxLength(100);
            entity.Property(e => e.NganHang).HasMaxLength(50);
            entity.Property(e => e.NgayCap).HasColumnType("datetime");
            entity.Property(e => e.NgayCapSoBHXH).HasColumnType("datetime");
            entity.Property(e => e.NgayKetThucHopDong).HasColumnType("datetime");
            entity.Property(e => e.NgayKyHopDong).HasColumnType("datetime");
            entity.Property(e => e.NgayNhapNgu).HasColumnType("datetime");
            entity.Property(e => e.NgaySinh).HasColumnType("datetime");
            entity.Property(e => e.NgayVaoCty).HasColumnType("datetime");
            entity.Property(e => e.NgayXuatNgu).HasColumnType("datetime");
            entity.Property(e => e.NhomMau).HasMaxLength(50);
            entity.Property(e => e.SoDienThoai).HasMaxLength(50);
            entity.Property(e => e.SoTaiKhoan).HasMaxLength(50);
            entity.Property(e => e.Ten).HasMaxLength(100);
            entity.Property(e => e.TimeChangePassword).HasColumnType("datetime");
            entity.Property(e => e.TimeLoginFail).HasColumnType("datetime");
            entity.Property(e => e.UserName)
                .HasMaxLength(256)
                .IsUnicode(false);
        });

        modelBuilder.Entity<vw_DUAN_360_TAICHINH>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_DUAN_360_TAICHINH");

            entity.Property(e => e.ChuDauTu).HasMaxLength(500);
            entity.Property(e => e.MaDuAn).HasMaxLength(50);
            entity.Property(e => e.TenDuAn).HasMaxLength(500);
        });

        modelBuilder.Entity<vw_HETHONG_HUONGDAN>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_HETHONG_HUONGDAN");

            entity.Property(e => e.GhiChu).HasMaxLength(500);
            entity.Property(e => e.Ma).HasMaxLength(100);
            entity.Property(e => e.MoTa).HasMaxLength(1000);
            entity.Property(e => e.NgayCapNhat).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguoiCapNhat)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.NguoiXoa)
                .HasMaxLength(256)
                .IsUnicode(false);
            entity.Property(e => e.Nhom).HasMaxLength(150);
            entity.Property(e => e.PhienBan)
                .HasMaxLength(20)
                .IsUnicode(false);
            entity.Property(e => e.TieuDe).HasMaxLength(300);
            entity.Property(e => e.TuKhoa).HasMaxLength(1000);
            entity.Property(e => e.ViTri).HasMaxLength(1000);
        });

        modelBuilder.Entity<vw_KHACHHANG>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("vw_KHACHHANG");

            entity.Property(e => e.CongNo131).HasColumnType("decimal(38, 2)");
            entity.Property(e => e.DoanhThuHoaDon).HasColumnType("decimal(38, 2)");
            entity.Property(e => e.Email).HasMaxLength(200);
            entity.Property(e => e.MaSoThue).HasMaxLength(30);
            entity.Property(e => e.MaToChuc).HasMaxLength(256);
            entity.Property(e => e.NguoiLienHe).HasMaxLength(256);
            entity.Property(e => e.SoLienHe).HasMaxLength(256);
            entity.Property(e => e.TenDayDu).HasMaxLength(1000);
        });

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
}
