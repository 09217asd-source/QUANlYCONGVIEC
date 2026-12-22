using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.DANHMUC.GIAIDOANDUAN.Dtos;
using MODELS.DUAN.BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA.Dtos;
using MODELS.DUAN.HOSOKYTHUAT.Dtos;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU.Dtos;
using MODELS.DUAN.QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_DIEUKIENTRIENKHAI.Dtos;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH.Dtos;
using MODELS.DUAN.QUANLYDUAN_KEHOACHXAYDUNG.Dtos;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG.Dtos;
using MODELS.DUAN.QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA.Dtos;
using MODELS.DUAN.QUANLYDUAN_VATTUTHIETBIPHANMEM.Dtos;
using MODELS.DUAN.QUANLYDUAN_VATUTHIETBIPHANMEM_DOITUONGKIEMTRA.Dtos;

namespace REPONSITORY.DUAN.HOSOKYTHUAT
{
    [RegisterClassAsTransient]
    public class HOSOKYTHUATService : IHOSOKYTHUATService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;

        public HOSOKYTHUATService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
        }

        public BaseResponse<MODELExport1_KHTK> Export1_KHTK(MODELQuanLyDuAn modelQuanLyDuAn)
        {
            BaseResponse<MODELExport1_KHTK> response = new BaseResponse<MODELExport1_KHTK>();
            try
            {
                var model = new MODELExport1_KHTK();

                // Thông tin dự án
                //var duAn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetById(request.Id.Value);
                model.QuanLyDuAn = modelQuanLyDuAn;

                // Lấy danh sách kế hoạch xây dựng
                var existKeHoachXayDung = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHXAYDUNG>()
                    .GetAll(x => x.DuAnId == modelQuanLyDuAn.Id && !x.IsDeleted).ToList();
                var modelExistKeHoachXayDung = _mapper.Map<List<MODELKeHoachXayDung>>(existKeHoachXayDung);
                if (existKeHoachXayDung.Any())
                {
                    modelExistKeHoachXayDung = modelExistKeHoachXayDung.OrderBy(x => x.STT).ToList();

                    var giaiDoanIds = modelExistKeHoachXayDung.Select(x => x.GiaiDoanId).Distinct().ToList();

                    var dsGiaiDoan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>().GetAll(x => giaiDoanIds.Contains(x.Id) && !x.IsDeleted && x.IsActived).ToList();
                    foreach (var item in giaiDoanIds)
                    {
                        var giaiDoan = dsGiaiDoan.FirstOrDefault(x => x.Id == item);

                        if (giaiDoan is null)
                        {
                            continue;
                        }
                        else
                        {
                            var modelGiaiDoan = _mapper.Map<MODELGiaiDoanDuAn>(giaiDoan);
                            var modelKeHoachXayDungByGiaiDoanId =
                                modelExistKeHoachXayDung.Where(x => x.GiaiDoanId == modelGiaiDoan.Id);
                            modelGiaiDoan.KeHoachXayDungs.AddRange(modelKeHoachXayDungByGiaiDoanId);

                            model.GiaiDoanDuAns.Add(modelGiaiDoan);
                        }
                    }
                }

                // Lấy danh sách phân công nhân sự
                var existPhanCongNhanSu = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU>()
                    .GetAll(x => x.DuAnId == modelQuanLyDuAn.Id && !x.IsDeleted).ToList();
                if (existPhanCongNhanSu.Any())
                {
                    var nhanSuIds = existPhanCongNhanSu.Select(x => x.NhanSuId).Distinct().ToList();
                    var nhanSus = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                        .GetAll(x => nhanSuIds.Contains(x.Id) && !x.IsDeleted && x.IsActived)
                        .Select(x => $"{x.HoLot} {x.Ten}").ToList();

                    model.NguoiThucHiens = string.Join(", ", nhanSus);
                }

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELExport2_DieuKienTrienKhai> Export2_BIEN_BAN_KIEM_TRA_DIEU_KIEN_TRIEN_KHAI(MODELQuanLyDuAn modelQuanLyDuAn)
        {
            BaseResponse<MODELExport2_DieuKienTrienKhai> response = new BaseResponse<MODELExport2_DieuKienTrienKhai>();
            try
            {
                var model = new MODELExport2_DieuKienTrienKhai();

                // Thông tin dự án
                model.QuanLyDuAn = modelQuanLyDuAn;
                var donViTuVan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_DONVI>()
                    .GetAll(x => x.Id == modelQuanLyDuAn.DieuKienTrienKhai_DaiDienDonViGiamSat_DonVi && !x.IsDeleted).FirstOrDefault();
                if (donViTuVan != null)
                {
                    model.QuanLyDuAn.DieuKienTrienKhai_DaiDienDonViGiamSat_DonViText = donViTuVan.TenGoi;
                }
                var chucVuTuVan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCVU>()
                    .GetAll(x => x.Id == modelQuanLyDuAn.DieuKienTrienKhai_DaiDienDonViGiamSat_ChucVu && !x.IsDeleted).FirstOrDefault();
                if (chucVuTuVan != null)
                {
                    model.QuanLyDuAn.DieuKienTrienKhai_DaiDienDonViGiamSat_ChucVuText = chucVuTuVan.TenChucVu;
                }
                var donViNhaThau = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_DONVI>()
                    .GetAll(x => x.Id == modelQuanLyDuAn.DieuKienTrienKhai_DaiDienDonViNhaThau_DonVi && !x.IsDeleted).FirstOrDefault();
                if (donViNhaThau != null)
                {
                    model.QuanLyDuAn.DieuKienTrienKhai_DaiDienDonViNhaThau_DonViText = donViNhaThau.TenGoi;
                }
                var chucVuNhaThau = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCVU>()
                    .GetAll(x => x.Id == modelQuanLyDuAn.DieuKienTrienKhai_DaiDienDonViNhaThau_ChucVu && !x.IsDeleted).FirstOrDefault();
                if (chucVuNhaThau != null)
                {
                    model.QuanLyDuAn.DieuKienTrienKhai_DaiDienDonViNhaThau_ChucVuText = chucVuNhaThau.TenChucVu;
                }

                // Lấy danh sách điều kiện triển khai
                var existDieuKienTrienKhai = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_DIEUKIENTRIENKHAI>()
                    .GetAll(x => x.DuAnId == modelQuanLyDuAn.Id && !x.IsDeleted).ToList();
                model.DieuKienTrienKhais = _mapper.Map<List<MODELDieuKienTrienKhai>>(existDieuKienTrienKhai);

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELExport3_NangLucNhaThau> Export3_NANG_LUC_NHA_THAU(MODELQuanLyDuAn modelQuanLyDuAn)
        {
            BaseResponse<MODELExport3_NangLucNhaThau> response = new BaseResponse<MODELExport3_NangLucNhaThau>();
            try
            {
                var model = new MODELExport3_NangLucNhaThau();

                // Thông tin dự án
                model.QuanLyDuAn = modelQuanLyDuAn;

                var donViTuVan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_DONVI>()
                    .GetAll(x => x.Id == modelQuanLyDuAn.NangLucNhaThau_DaiDienDonViGiamSat_DonVi && !x.IsDeleted).FirstOrDefault();
                if (donViTuVan != null)
                {
                    model.QuanLyDuAn.NangLucNhaThau_DaiDienDonViGiamSat_DonViText = donViTuVan.TenGoi;
                }

                var chucVuTuVan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCVU>()
                    .GetAll(x => x.Id == modelQuanLyDuAn.NangLucNhaThau_DaiDienDonViGiamSat_ChucVu && !x.IsDeleted).FirstOrDefault();
                if (chucVuTuVan != null)
                {
                    model.QuanLyDuAn.NangLucNhaThau_DaiDienDonViGiamSat_ChucVuText = chucVuTuVan.TenChucVu;
                }

                var donViNhaThau = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_DONVI>()
                    .GetAll(x => x.Id == modelQuanLyDuAn.NangLucNhaThau_DaiDienDonViNhaThau_DonVi && !x.IsDeleted).FirstOrDefault();
                if (donViNhaThau != null)
                {
                    model.QuanLyDuAn.NangLucNhaThau_DaiDienDonViNhaThau_DonViText = donViNhaThau.TenGoi;
                }

                var chucVuNhaThau = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCVU>()
                    .GetAll(x => x.Id == modelQuanLyDuAn.NangLucNhaThau_DaiDienDonViNhaThau_ChucVu && !x.IsDeleted).FirstOrDefault();
                if (chucVuNhaThau != null)
                {
                    model.QuanLyDuAn.NangLucNhaThau_DaiDienDonViNhaThau_ChucVuText = chucVuNhaThau.TenChucVu;
                }

                // Lấy danh sách điều kiện triển khai
                var existNangLucNhaThau = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA>()
                    .GetAll(x => x.DuAnId == modelQuanLyDuAn.Id && !x.IsDeleted).ToList();
                model.DoiTuongKiemTra = _mapper.Map<List<MODELNangLucNhaThau_DoiTuongKiemTra>>(existNangLucNhaThau);

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELExport4_VatTuThietBiPhanMem> Export4_VATTU_THIETBI_PHANMEM(MODELQuanLyDuAn modelQuanLyDuAn)
        {
            BaseResponse<MODELExport4_VatTuThietBiPhanMem> response = new BaseResponse<MODELExport4_VatTuThietBiPhanMem>();
            try
            {
                var model = new MODELExport4_VatTuThietBiPhanMem();

                // Thông tin dự án
                model.QuanLyDuAn = modelQuanLyDuAn;

                // Lấy thông tin vật tư, thiết bị, phần mềm
                var existVatTuThietBiPhanMem = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM>()
                    .Find(x => x.DuAnId == modelQuanLyDuAn.Id && !x.IsDeleted);

                if (existVatTuThietBiPhanMem != null)
                {
                    model.QuanLyDuAn.VatTuThietBiPhanMem = _mapper.Map<MODELVatTuThietBiPhanMem>(existVatTuThietBiPhanMem);

                    var donViTuVan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_DONVI>()
                    .Find(x => x.Id == modelQuanLyDuAn.VatTuThietBiPhanMem.DonViGiamSat_DonViId && !x.IsDeleted);
                    if (donViTuVan != null)
                    {
                        model.QuanLyDuAn.VatTuThietBiPhanMem.DonViGiamSat_DonVi = donViTuVan.TenGoi;
                    }

                    var chucVuTuVan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCVU>()
                        .Find(x => x.Id == modelQuanLyDuAn.VatTuThietBiPhanMem.DonViGiamSat_ChucVuId && !x.IsDeleted);
                    if (chucVuTuVan != null)
                    {
                        model.QuanLyDuAn.VatTuThietBiPhanMem.DonViGiamSat_ChucVu = chucVuTuVan.TenChucVu;
                    }

                    var donViNhaThau = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_DONVI>()
                        .Find(x => x.Id == modelQuanLyDuAn.VatTuThietBiPhanMem.DonViNhaThau_DonViId && !x.IsDeleted);
                    if (donViNhaThau != null)
                    {
                        model.QuanLyDuAn.VatTuThietBiPhanMem.DonViNhaThau_DonVi = donViNhaThau.TenGoi;
                    }

                    var chucVuNhaThau = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCVU>()
                        .GetAll(x => x.Id == modelQuanLyDuAn.VatTuThietBiPhanMem.DonViNhaThau_ChucVuId && !x.IsDeleted).FirstOrDefault();
                    if (chucVuNhaThau != null)
                    {
                        model.QuanLyDuAn.VatTuThietBiPhanMem.DonViNhaThau_ChucVu = chucVuNhaThau.TenChucVu;
                    }
                }

                // Lấy danh sách điều kiện triển khai
                var existVatTuThietBiPhanMemDoiTuongKiemTra = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM_DOITUONGKIEMTRA>()
                    .GetAll(x => x.DuAnId == modelQuanLyDuAn.Id && !x.IsDeleted).ToList();
                model.DoiTuongKiemTra = _mapper.Map<List<MODELVatTuThietBiPhanMem_DoiTuongKiemTra>>(existVatTuThietBiPhanMemDoiTuongKiemTra);

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELExport7_BBKiemPhanMem> Export7_BB_KIEM_PHAN_MEM(MODELQuanLyDuAn modelQuanLyDuAn)
        {
            BaseResponse<MODELExport7_BBKiemPhanMem> response = new BaseResponse<MODELExport7_BBKiemPhanMem>();
            try
            {
                var model = new MODELExport7_BBKiemPhanMem();

                // Thông tin dự án
                model.QuanLyDuAn = modelQuanLyDuAn;

                // Lấy thông tin vật tư, thiết bị, phần mềm
                var existBBKiemPhanMem = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT>()
                    .Find(x => x.DuAnId == modelQuanLyDuAn.Id && !x.IsDeleted);

                if (existBBKiemPhanMem != null)
                {
                    model.QuanLyDuAn.BBKiemPhanMemNoiBo = _mapper.Map<MODELBBKiemPhanMemNoiBoTruocKhiCaiDat>(existBBKiemPhanMem);

                    var donViTuVan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_DONVI>()
                    .Find(x => x.Id == modelQuanLyDuAn.BBKiemPhanMemNoiBo.DonViGiamSat_DonViId && !x.IsDeleted);
                    if (donViTuVan != null)
                    {
                        model.QuanLyDuAn.BBKiemPhanMemNoiBo.DonViGiamSat_DonVi = donViTuVan.TenGoi;
                    }

                    var chucVuTuVan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCVU>()
                        .Find(x => x.Id == modelQuanLyDuAn.BBKiemPhanMemNoiBo.DonViGiamSat_ChucVuId && !x.IsDeleted);
                    if (chucVuTuVan != null)
                    {
                        model.QuanLyDuAn.BBKiemPhanMemNoiBo.DonViGiamSat_ChucVu = chucVuTuVan.TenChucVu;
                    }

                    var donViNhaThau = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_DONVI>()
                        .Find(x => x.Id == modelQuanLyDuAn.BBKiemPhanMemNoiBo.DonViNhaThau_DonViId && !x.IsDeleted);
                    if (donViNhaThau != null)
                    {
                        model.QuanLyDuAn.BBKiemPhanMemNoiBo.DonViNhaThau_DonVi = donViNhaThau.TenGoi;
                    }

                    var chucVuNhaThau = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCVU>()
                        .GetAll(x => x.Id == modelQuanLyDuAn.BBKiemPhanMemNoiBo.DonViNhaThau_ChucVuId && !x.IsDeleted).FirstOrDefault();
                    if (chucVuNhaThau != null)
                    {
                        model.QuanLyDuAn.BBKiemPhanMemNoiBo.DonViNhaThau_ChucVu = chucVuNhaThau.TenChucVu;
                    }
                }

                // Lấy danh sách điều kiện triển khai
                var existBBKiemPhanMemDoiTuongKiemTra = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA>()
                    .GetAll(x => x.DuAnId == modelQuanLyDuAn.Id && !x.IsDeleted).ToList();
                model.DoiTuongKiemTra = _mapper.Map<List<MODELBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTra>>(existBBKiemPhanMemDoiTuongKiemTra);

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELExport8_1_VanHanhThuNghiem> Export8_1_VAN_HANH_THU_NGHIEM(MODELQuanLyDuAn modelQuanLyDuAn)
        {
            BaseResponse<MODELExport8_1_VanHanhThuNghiem> response = new BaseResponse<MODELExport8_1_VanHanhThuNghiem>();
            try
            {
                var model = new MODELExport8_1_VanHanhThuNghiem();

                // Thông tin dự án
                model.QuanLyDuAn = modelQuanLyDuAn;

                // Lấy danh sách quyết định, nghị định
                var existQuyetDinhNghiDinh = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH>()
                    .GetAll(x => x.DuAnId == modelQuanLyDuAn.Id && !x.IsDeleted).ToList();
                model.QuyetDinhNghiDinhs = _mapper.Map<List<MODELKeHoachVanHanhThuNghiem_QuyetDinhNghiDinh>>(existQuyetDinhNghiDinh);

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELExport8_2_KichBanVanHanhThuNghiem> Export8_2_KICH_BAN_VAN_HANH_THU_NGHIEM(MODELQuanLyDuAn modelQuanLyDuAn)
        {
            BaseResponse<MODELExport8_2_KichBanVanHanhThuNghiem> response = new BaseResponse<MODELExport8_2_KichBanVanHanhThuNghiem>();
            try
            {
                var model = new MODELExport8_2_KichBanVanHanhThuNghiem();

                // Thông tin dự án
                model.QuanLyDuAn = modelQuanLyDuAn;

                // Lấy danh sách kế hoạch, hợp đồng
                var existKeHoachHopDong = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG>()
                    .GetAll(x => x.DuAnId == modelQuanLyDuAn.Id && !x.IsDeleted).ToList();
                model.KeHoachHopDongs = _mapper.Map<List<MODELKichBanVanHanhThuNghiem_KeHoachHopDong>>(existKeHoachHopDong);

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELExport8_3_BaoCaoKiemThu> Export8_3_BAO_CAO_KIEM_THU(MODELQuanLyDuAn modelQuanLyDuAn)
        {
            BaseResponse<MODELExport8_3_BaoCaoKiemThu> response = new BaseResponse<MODELExport8_3_BaoCaoKiemThu>();
            try
            {
                var model = new MODELExport8_3_BaoCaoKiemThu();

                // Thông tin dự án
                model.QuanLyDuAn = modelQuanLyDuAn;

                // Lấy danh sách phạm vi kiểm thử
                var existPhamViKiemThu = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU>()
                    .GetAll(x => x.DuAnId == modelQuanLyDuAn.Id && !x.IsDeleted).ToList();
                model.PhamViKiemThu = _mapper.Map<List<MODELBaoCaoKiemThu_PhamViKiemThu>>(existPhamViKiemThu);

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELExport9_BienBanNghiemThu> Export9_BIEN_BAN_NGHIEM_THU(MODELQuanLyDuAn modelQuanLyDuAn)
        {
            BaseResponse<MODELExport9_BienBanNghiemThu> response = new BaseResponse<MODELExport9_BienBanNghiemThu>();
            try
            {
                var model = new MODELExport9_BienBanNghiemThu();

                // Thông tin dự án
                model.QuanLyDuAn = modelQuanLyDuAn;

                // Lấy danh sách thành phần tham gia
                SqlParameter iTotalRow = new()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", modelQuanLyDuAn.Id),
                    new SqlParameter("@iIsExport", true),
                    new SqlParameter("@iTextSearch", null),
                    new SqlParameter("@iPageIndex", 1),
                    new SqlParameter("@iRowsPerPage", 1),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELBienBanNghiemThu_ThanhPhanThamGia>()
                    .ExcuteStoredProcedure("sp_QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIA_GetListPaging", parameters)
                    .ToList();

                model.ThanhPhanThamGias = result;

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELExport10_BienBanNghiemThuCaiDat> Export10_BIEN_BAN_NGHIEM_THU_CAI_DAT(MODELQuanLyDuAn modelQuanLyDuAn)
        {
            BaseResponse<MODELExport10_BienBanNghiemThuCaiDat> response = new BaseResponse<MODELExport10_BienBanNghiemThuCaiDat>();
            try
            {
                var model = new MODELExport10_BienBanNghiemThuCaiDat();

                // Thông tin dự án
                model.QuanLyDuAn = modelQuanLyDuAn;

                // Lấy danh sách thành phần tham gia
                SqlParameter iTotalRow = new()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", modelQuanLyDuAn.Id),
                    new SqlParameter("@iIsExport", true),
                    new SqlParameter("@iTextSearch", null),
                    new SqlParameter("@iPageIndex", 1),
                    new SqlParameter("@iRowsPerPage", 1),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia>()
                    .ExcuteStoredProcedure("sp_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA_GetListPaging", parameters)
                    .ToList();

                model.ThanhPhanThamGias = result;

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELExport12_BienBanXacNhanHDSD> Export12_BIEN_BAN_XAC_NHAN_HDSD(MODELQuanLyDuAn modelQuanLyDuAn)
        {
            BaseResponse<MODELExport12_BienBanXacNhanHDSD> response = new BaseResponse<MODELExport12_BienBanXacNhanHDSD>();
            try
            {
                var model = new MODELExport12_BienBanXacNhanHDSD();

                // Thông tin dự án
                model.QuanLyDuAn = modelQuanLyDuAn;

                // Lấy danh sách thành phần tham gia
                SqlParameter iTotalRow = new()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", modelQuanLyDuAn.Id),
                    new SqlParameter("@iIsExport", true),
                    new SqlParameter("@iTextSearch", null),
                    new SqlParameter("@iPageIndex", 1),
                    new SqlParameter("@iRowsPerPage", 1),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELBienBanXacNhanHDSD_ThanhPhanThamGia>()
                    .ExcuteStoredProcedure("sp_QUANLYDUAN_BIENBANXACNHANHDSD_THANHPHANTHAMGIA_GetListPaging", parameters)
                    .ToList();

                model.ThanhPhanThamGias = result;

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELExport13_BienBanBanGiaoMaNguon> Export13_BIEN_BAN_BAN_GIAO_MA_NGUON(MODELQuanLyDuAn modelQuanLyDuAn)
        {
            BaseResponse<MODELExport13_BienBanBanGiaoMaNguon> response = new BaseResponse<MODELExport13_BienBanBanGiaoMaNguon>();
            try
            {
                var model = new MODELExport13_BienBanBanGiaoMaNguon();

                // Thông tin dự án
                model.QuanLyDuAn = modelQuanLyDuAn;

                // Lấy danh sách thành phần tham gia
                SqlParameter iTotalRow = new()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", modelQuanLyDuAn.Id),
                    new SqlParameter("@iIsExport", true),
                    new SqlParameter("@iTextSearch", null),
                    new SqlParameter("@iPageIndex", 1),
                    new SqlParameter("@iRowsPerPage", 1),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELBienBanBanGiaoMaNguon_ThanhPhanThamGia>()
                    .ExcuteStoredProcedure("sp_QUANLYDUAN_BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA_GetListPaging", parameters)
                    .ToList();

                model.ThanhPhanThamGias = result;

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
    }
}
