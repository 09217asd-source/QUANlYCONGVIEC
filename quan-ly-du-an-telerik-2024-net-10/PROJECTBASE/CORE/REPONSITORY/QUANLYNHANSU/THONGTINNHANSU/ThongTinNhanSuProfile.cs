using AutoMapper;
using ENTITIES.DBContent;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.PHUCAP.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.PHUCAP.Requests;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.QUANLYNHANSU.THONGTINNHANSU
{
    public class ThongTinNhanSuProfile: Profile
    {
        public ThongTinNhanSuProfile()
        {
            CreateMap<ENTITIES.DBContent.THONGTINNHANSU, MODELThongTinNhanSu>();
            CreateMap<MODELThongTinNhanSu, ENTITIES.DBContent.THONGTINNHANSU>();
            CreateMap<ENTITIES.DBContent.THONGTINNHANSU, PostThongTinNhanSuRequest>();
            CreateMap<PostThongTinNhanSuRequest, ENTITIES.DBContent.THONGTINNHANSU>();

            CreateMap<ENTITIES.DBContent.THONGTINNHANSU_PHUCAP, MODELThongTinNhanSu_PhuCap>();
            CreateMap<MODELThongTinNhanSu_PhuCap, ENTITIES.DBContent.THONGTINNHANSU_PHUCAP>();
            CreateMap<ENTITIES.DBContent.THONGTINNHANSU_PHUCAP, PostThongTinNhanSu_PhuCapRequest>();
            CreateMap<PostThongTinNhanSu_PhuCapRequest, ENTITIES.DBContent.THONGTINNHANSU_PHUCAP>();

            CreateMap<PostTaoNhanhTaiKhoanRequest, TAIKHOAN>();

            CreateMap<NHANSU_LUONGCOBAN, PostNhanSu_LuongCoBanRequest>();
            CreateMap<PostNhanSu_LuongCoBanRequest, NHANSU_LUONGCOBAN>()
                .ForMember(d => d.LuongCoBan, opt => opt.MapFrom(s => s.LuongCoBan ?? 0))
                .ForMember(d => d.NgayApDung, opt => opt.MapFrom(s => s.NgayApDung ?? DateTime.Now))
                .ForMember(d => d.GhiChu, opt => opt.MapFrom(s => s.GhiChu));

            CreateMap<NHANSU_DIENBIENBACLUONG, PostDienBienBacLuongRequest>();
            CreateMap<PostDienBienBacLuongRequest, NHANSU_DIENBIENBACLUONG>()
                .ForMember(d => d.ChucDanhId, opt => opt.MapFrom(s => s.ChucDanhId.HasValue && s.ChucDanhId.Value != Guid.Empty ? s.ChucDanhId.Value : (s.ClientChucDanhId != null && !string.IsNullOrEmpty(s.ClientChucDanhId.Value) ? Guid.Parse(s.ClientChucDanhId.Value) : Guid.Empty)))
                .ForMember(d => d.HeSoLuongId, opt => opt.MapFrom(s => s.HeSoLuongId.HasValue && s.HeSoLuongId.Value != Guid.Empty ? s.HeSoLuongId.Value : (s.ClientHeSoLuongId != null && !string.IsNullOrEmpty(s.ClientHeSoLuongId.Value) ? Guid.Parse(s.ClientHeSoLuongId.Value) : Guid.Empty)))
                .ForMember(d => d.NgayApDung, opt => opt.MapFrom(s => s.NgayApDung ?? DateTime.Now));

            CreateMap<NHANSU_DIENBIENCHUCDANH, PostDienBienChucDanhRequest>();
            CreateMap<PostDienBienChucDanhRequest, NHANSU_DIENBIENCHUCDANH>()
                .ForMember(d => d.ChucDanhId, opt => opt.MapFrom(s => s.ChucDanhId.HasValue && s.ChucDanhId.Value != Guid.Empty ? s.ChucDanhId.Value : (s.ClientChucDanhId != null && !string.IsNullOrEmpty(s.ClientChucDanhId.Value) ? Guid.Parse(s.ClientChucDanhId.Value) : Guid.Empty)))
                .ForMember(d => d.HeSoDienBien, opt => opt.MapFrom(s => s.HeSoDienBien))
                .ForMember(d => d.NgayBatDau, opt => opt.MapFrom(s => s.NgayBatDau ?? DateTime.Now))
                .ForMember(d => d.NgayKetThuc, opt => opt.MapFrom(s => s.NgayKetThuc))
                .ForMember(d => d.NgayApDung, opt => opt.MapFrom(s => s.NgayApDung))
                .ForMember(d => d.IsChucDanhChinh, opt => opt.MapFrom(s => s.IsChucDanhChinh));

            CreateMap<NHANSU_QUANLYHOPDONG, PostQuanLyHopDongRequest>();
            CreateMap<PostQuanLyHopDongRequest, NHANSU_QUANLYHOPDONG>()
                .ForMember(d => d.LoaiHopDongId, opt => opt.MapFrom(s => s.LoaiHopDongId.HasValue && s.LoaiHopDongId.Value != Guid.Empty ? s.LoaiHopDongId.Value : (s.ClientLoaiHopDong != null && !string.IsNullOrEmpty(s.ClientLoaiHopDong.Value) ? Guid.Parse(s.ClientLoaiHopDong.Value) : Guid.Empty)))
                .ForMember(d => d.SoHopDong, opt => opt.MapFrom(s => s.SoHopDong ?? ""))
                .ForMember(d => d.NgayHopDong, opt => opt.MapFrom(s => s.NgayHopDong ?? DateTime.Now))
                .ForMember(d => d.HD_TuNgay, opt => opt.MapFrom(s => s.HD_TuNgay ?? DateTime.Now))
                .ForMember(d => d.HD_DenNgay, opt => opt.MapFrom(s => s.HD_DenNgay))
                .ForMember(d => d.LuongHopDong, opt => opt.MapFrom(s => s.LuongHopDong));

            CreateMap<NHANSU_QUATRINHDAOTAO, PostQuaTrinhDaoTaoRequest>();
            CreateMap<PostQuaTrinhDaoTaoRequest, NHANSU_QUATRINHDAOTAO>()
                .ForMember(d => d.HinhThucId, opt => opt.MapFrom(s => s.HinhThucId.HasValue && s.HinhThucId.Value != Guid.Empty ? s.HinhThucId.Value : (s.ClientHinhThuc != null && !string.IsNullOrEmpty(s.ClientHinhThuc.Value) ? Guid.Parse(s.ClientHinhThuc.Value) : (Guid?)null)))
                .ForMember(d => d.TruongDaoTao, opt => opt.MapFrom(s => s.TruongDaoTao))
                .ForMember(d => d.ChuyenNganhDaoTao, opt => opt.MapFrom(s => s.ChuyenNganhDaoTao))
                .ForMember(d => d.TuNgay, opt => opt.MapFrom(s => s.TuNgay))
                .ForMember(d => d.DenNgay, opt => opt.MapFrom(s => s.DenNgay))
                .ForMember(d => d.VanBangChungChi, opt => opt.MapFrom(s => s.VanBangChungChi))
                .ForMember(d => d.NgayCapBangTotNghiep, opt => opt.MapFrom(s => s.NgayCapBangTotNghiep));

            CreateMap<NHANSU_QUANHEGIADINH, PostNhanSu_QuanHeGiaDinhRequest>()
                .ForMember(d => d.QHGD_NoiOHienTai, opt => opt.MapFrom(s => s.NoiOHienTai))
                .ForMember(d => d.QHGD_NgayCap, opt => opt.MapFrom(s => s.NgayCap))
                .ForMember(d => d.QHGD_NoiCap, opt => opt.MapFrom(s => s.NoiCap));
            CreateMap<PostNhanSu_QuanHeGiaDinhRequest, NHANSU_QUANHEGIADINH>()
                .ForMember(d => d.MoiQuanHeId, opt => opt.MapFrom(s => s.MoiQuanHeId.HasValue ? s.MoiQuanHeId.Value : (s.ClientMoiQuanHe != null && !string.IsNullOrEmpty(s.ClientMoiQuanHe.Value) ? int.Parse(s.ClientMoiQuanHe.Value) : (int?)null)))
                .ForMember(d => d.HoTenNguoiThan, opt => opt.MapFrom(s => s.HoTenNguoiThan))
                .ForMember(d => d.NamSinh, opt => opt.MapFrom(s => s.NamSinh))
                .ForMember(d => d.QueQuanNguoiThan, opt => opt.MapFrom(s => s.QueQuanNguoiThan))
                .ForMember(d => d.DiaChiThuongTru, opt => opt.MapFrom(s => s.DiaChiThuongTru))
                .ForMember(d => d.NoiOHienTai, opt => opt.MapFrom(s => !string.IsNullOrEmpty(s.QHGD_NoiOHienTai) ? s.QHGD_NoiOHienTai : s.NoiOHienTai))
                .ForMember(d => d.NgheNghiepNguoiThan, opt => opt.MapFrom(s => s.NgheNghiepNguoiThan))
                .ForMember(d => d.DonViCongTac, opt => opt.MapFrom(s => s.DonViCongTac))
                .ForMember(d => d.ChucDanhNguoiThan, opt => opt.MapFrom(s => s.ChucDanhNguoiThan))
                .ForMember(d => d.ChucVuNguoiThan, opt => opt.MapFrom(s => s.ChucVuNguoiThan))
                .ForMember(d => d.QuaTrinhCongTac, opt => opt.MapFrom(s => s.QuaTrinhCongTac))
                .ForMember(d => d.CCCDNguoiThan, opt => opt.MapFrom(s => s.CCCDNguoiThan))
                .ForMember(d => d.NgayCap, opt => opt.MapFrom(s => s.QHGD_NgayCap.HasValue ? s.QHGD_NgayCap : s.NgayCap))
                .ForMember(d => d.NoiCap, opt => opt.MapFrom(s => !string.IsNullOrEmpty(s.QHGD_NoiCap) ? s.QHGD_NoiCap : s.NoiCap))
                .ForMember(d => d.LaDangVien, opt => opt.MapFrom(s => s.LaDangVien))
                .ForMember(d => d.LichSuChinhTri, opt => opt.MapFrom(s => s.LichSuChinhTri))
                .ForMember(d => d.HasQuocTichVN, opt => opt.MapFrom(s => s.HasQuocTichVN))
                .ForMember(d => d.IsO_NuocNgoai, opt => opt.MapFrom(s => s.IsO_NuocNgoai))
                .ForMember(d => d.HasQuocTichNN, opt => opt.MapFrom(s => s.HasQuocTichNN))
                .ForMember(d => d.NuocDangO, opt => opt.MapFrom(s => s.NuocDangO))
                .ForMember(d => d.NgayDiNuocNgoai, opt => opt.MapFrom(s => s.NgayDiNuocNgoai))
                .ForMember(d => d.NgayVeNuocNgoai, opt => opt.MapFrom(s => s.NgayVeNuocNgoai))
                .ForMember(d => d.MucDichNuocNgoai, opt => opt.MapFrom(s => s.MucDichNuocNgoai))
                .ForMember(d => d.IsLamViecToChucNN, opt => opt.MapFrom(s => s.IsLamViecToChucNN))
                .ForMember(d => d.NgheNghiepNuocNgoai, opt => opt.MapFrom(s => s.NgheNghiepNuocNgoai));

            CreateMap<NHANSU_VITRICONGTAC, PostNhanSu_ViTriCongTacRequest>();
            CreateMap<PostNhanSu_ViTriCongTacRequest, NHANSU_VITRICONGTAC>()
                .ForMember(d => d.LoaiLuanChuyenId, opt => opt.MapFrom(s => s.LoaiLuanChuyenId))
                .ForMember(d => d.Tu_DonViId, opt => opt.MapFrom(s => s.Tu_DonViId.HasValue && s.Tu_DonViId.Value != Guid.Empty ? s.Tu_DonViId.Value : (s.ClientTuDonVi != null && !string.IsNullOrEmpty(s.ClientTuDonVi.Value) ? Guid.Parse(s.ClientTuDonVi.Value) : (Guid?)null)))
                .ForMember(d => d.Den_DonViId, opt => opt.MapFrom(s => s.Den_DonViId.HasValue && s.Den_DonViId.Value != Guid.Empty ? s.Den_DonViId.Value : (s.ClientDenDonVi != null && !string.IsNullOrEmpty(s.ClientDenDonVi.Value) ? Guid.Parse(s.ClientDenDonVi.Value) : (Guid?)null)))
                .ForMember(d => d.Tu_PhongBanId, opt => opt.MapFrom(s => s.Tu_PhongBanId.HasValue && s.Tu_PhongBanId.Value != Guid.Empty ? s.Tu_PhongBanId.Value : (s.ClientTuPhongBan != null && !string.IsNullOrEmpty(s.ClientTuPhongBan.Value) ? Guid.Parse(s.ClientTuPhongBan.Value) : (Guid?)null)))
                .ForMember(d => d.Den_PhongBanId, opt => opt.MapFrom(s => s.Den_PhongBanId.HasValue && s.Den_PhongBanId.Value != Guid.Empty ? s.Den_PhongBanId.Value : (s.ClientDenPhongBan != null && !string.IsNullOrEmpty(s.ClientDenPhongBan.Value) ? Guid.Parse(s.ClientDenPhongBan.Value) : (Guid?)null)))
                .ForMember(d => d.Tu_ChucDanhId, opt => opt.MapFrom(s => s.Tu_ChucDanhId.HasValue && s.Tu_ChucDanhId.Value != Guid.Empty ? s.Tu_ChucDanhId.Value : (s.ClientTuChucDanh != null && !string.IsNullOrEmpty(s.ClientTuChucDanh.Value) ? Guid.Parse(s.ClientTuChucDanh.Value) : (Guid?)null)))
                .ForMember(d => d.Den_ChucDanhId, opt => opt.MapFrom(s => s.Den_ChucDanhId.HasValue && s.Den_ChucDanhId.Value != Guid.Empty ? s.Den_ChucDanhId.Value : (s.ClientDenChucDanh != null && !string.IsNullOrEmpty(s.ClientDenChucDanh.Value) ? Guid.Parse(s.ClientDenChucDanh.Value) : (Guid?)null)))
                .ForMember(d => d.NoiDungVanBan, opt => opt.MapFrom(s => s.NoiDungVanBan))
                .ForMember(d => d.TuNgay, opt => opt.MapFrom(s => s.TuNgay))
                .ForMember(d => d.DenNgay, opt => opt.MapFrom(s => s.DenNgay))
                .ForMember(d => d.SoQuyetDinh, opt => opt.MapFrom(s => s.SoQuyetDinh))
                .ForMember(d => d.NgayQuyetDinh, opt => opt.MapFrom(s => s.NgayQuyetDinh))
                .ForMember(d => d.GhiChu, opt => opt.MapFrom(s => s.GhiChu));

            CreateMap<NHANSU_QUATRINH_CONGTAC, PostNhanSu_QuaTrinh_CongTacRequest>();
            CreateMap<PostNhanSu_QuaTrinh_CongTacRequest, NHANSU_QUATRINH_CONGTAC>()
                .ForMember(d => d.TuNgay, opt => opt.MapFrom(s => s.TuNgay))
                .ForMember(d => d.DenNgay, opt => opt.MapFrom(s => s.DenNgay))
                .ForMember(d => d.ChucDanh, opt => opt.MapFrom(s => s.ChucDanh))
                .ForMember(d => d.DonVi, opt => opt.MapFrom(s => s.DonVi))
                .ForMember(d => d.MoTa, opt => opt.MapFrom(s => s.MoTa))
                .ForMember(d => d.GhiChu, opt => opt.MapFrom(s => s.GhiChu));

            CreateMap<NHANSU_DANHHIEU_PHONGTANG, PostNhanSu_DanhHieu_PhongTangRequest>();
            CreateMap<PostNhanSu_DanhHieu_PhongTangRequest, NHANSU_DANHHIEU_PHONGTANG>()
                .ForMember(d => d.LoaiDanhHieuId, opt => opt.MapFrom(s => s.LoaiDanhHieuId))
                .ForMember(d => d.TenDanhHieu, opt => opt.MapFrom(s => s.TenDanhHieu))
                .ForMember(d => d.NamPhongTang, opt => opt.MapFrom(s => s.NamPhongTang))
                .ForMember(d => d.CoQuanQuyetDinh, opt => opt.MapFrom(s => s.CoQuanQuyetDinh))
                .ForMember(d => d.MoTa, opt => opt.MapFrom(s => s.MoTa))
                .ForMember(d => d.GhiChu, opt => opt.MapFrom(s => s.GhiChu));

            CreateMap<NHANSU_LICHSU_PHAPLUAT, PostNhanSu_LichSu_PhapLuatRequest>();
            CreateMap<PostNhanSu_LichSu_PhapLuatRequest, NHANSU_LICHSU_PHAPLUAT>()
                .ForMember(d => d.ThoiGian, opt => opt.MapFrom(s => s.ThoiGian))
                .ForMember(d => d.CoQuanXuLy, opt => opt.MapFrom(s => s.CoQuanXuLy))
                .ForMember(d => d.HinhThucXuLy, opt => opt.MapFrom(s => s.HinhThucXuLy))
                .ForMember(d => d.NoiThiHanhAn, opt => opt.MapFrom(s => s.NoiThiHanhAn))
                .ForMember(d => d.MoTa, opt => opt.MapFrom(s => s.MoTa))
                .ForMember(d => d.GhiChu, opt => opt.MapFrom(s => s.GhiChu));

            CreateMap<NHANSU_NUOCNGOAI_DADI, PostNhanSu_NuocNgoai_DaDiRequest>();
            CreateMap<PostNhanSu_NuocNgoai_DaDiRequest, NHANSU_NUOCNGOAI_DADI>()
                .ForMember(d => d.SoQuyetDinh, opt => opt.MapFrom(s => s.SoQuyetDinh))
                .ForMember(d => d.NgayQuyetDinh, opt => opt.MapFrom(s => s.NgayQuyetDinh))
                .ForMember(d => d.QuocGiaId, opt => opt.MapFrom(s => s.QuocGiaId.HasValue ? s.QuocGiaId.Value : (s.ClientQuocGia != null && !string.IsNullOrEmpty(s.ClientQuocGia.Value) ? int.Parse(s.ClientQuocGia.Value) : (int?)null)))
                .ForMember(d => d.NgayDi, opt => opt.MapFrom(s => s.NgayDi))
                .ForMember(d => d.NgayVe, opt => opt.MapFrom(s => s.NgayVe))
                .ForMember(d => d.TongSoNgay, opt => opt.MapFrom(s => s.TongSoNgay))
                .ForMember(d => d.MucDichId, opt => opt.MapFrom(s => s.MucDichId.HasValue ? s.MucDichId.Value : (s.ClientMucDich != null && !string.IsNullOrEmpty(s.ClientMucDich.Value) ? int.Parse(s.ClientMucDich.Value) : (int?)null)))
                .ForMember(d => d.NhomChucDanhId, opt => opt.MapFrom(s => s.NhomChucDanhId.HasValue && s.NhomChucDanhId.Value != Guid.Empty ? s.NhomChucDanhId.Value : (s.ClientNhomChucDanh != null && !string.IsNullOrEmpty(s.ClientNhomChucDanh.Value) ? Guid.Parse(s.ClientNhomChucDanh.Value) : (Guid?)null)))
                .ForMember(d => d.IsViecRieng, opt => opt.MapFrom(s => s.IsViecRieng))
                .ForMember(d => d.MoTa, opt => opt.MapFrom(s => s.MoTa))
                .ForMember(d => d.GhiChu, opt => opt.MapFrom(s => s.GhiChu));

            CreateMap<NHANSU_QUATRINH_LICHSU, PostNhanSu_QuaTrinh_LichSuRequest>();
            CreateMap<PostNhanSu_QuaTrinh_LichSuRequest, NHANSU_QUATRINH_LICHSU>()
                .ForMember(d => d.TuNgay, opt => opt.MapFrom(s => s.TuNgay))
                .ForMember(d => d.DenNgay, opt => opt.MapFrom(s => s.DenNgay))
                .ForMember(d => d.NoiDungSuKien, opt => opt.MapFrom(s => s.NoiDungSuKien))
                .ForMember(d => d.DiaDiemCoQuanLienQuan, opt => opt.MapFrom(s => s.DiaDiemCoQuanLienQuan))
                .ForMember(d => d.ToChucLienQuan, opt => opt.MapFrom(s => s.ToChucLienQuan))
                .ForMember(d => d.MoTa, opt => opt.MapFrom(s => s.MoTa))
                .ForMember(d => d.GhiChu, opt => opt.MapFrom(s => s.GhiChu));
        }
    }
}
