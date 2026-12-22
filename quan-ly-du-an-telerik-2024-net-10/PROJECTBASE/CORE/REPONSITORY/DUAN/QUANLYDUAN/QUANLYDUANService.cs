using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.GIAIDOANDUAN.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.DUAN.QUANLYDUAN_BAOCAOHOANTHANHHOPDONG.Dtos;
using MODELS.DUAN.QUANLYDUAN_BAOCAOHOANTHANHHOPDONG.Requests;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU.Dtos;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT.Dtos;
using MODELS.DUAN.QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD.Requests;
using MODELS.DUAN.QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU.Dtos;
using MODELS.DUAN.QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM.Dtos;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHXAYDUNG.Dtos;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM.Dtos;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM.Requests;
using MODELS.DUAN.QUANLYDUAN_VATTUTHIETBIPHANMEM.Dtos;
using MODELS.DUAN.QUANLYDUAN_VATTUTHIETBIPHANMEM.Requests;
using MODELS.DUAN.TRANGTHAICONGVIEC.Dtos;
using MODELS.DUAN.TRANGTHAICONGVIEC.Request;

using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace REPONSITORY.DUAN.QUANLYDUAN;

[RegisterClassAsTransient]
public class QUANLYDUANService : IQUANLYDUANService
{
    private IUnitOfWork _unitOfWork;
    private IMapper _mapper;
    private IHttpContextAccessor _contextAccessor;

    public QUANLYDUANService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor)
    {
        _unitOfWork = unitOfWork;
        _mapper = mapper;
        _contextAccessor = contextAccessor;
    }

    #region Chua phan loai
    //GET LIST
    public BaseResponse<GetListPagingResponse> GetList(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            // 08/12/2026 (A2) — người gọi vào bằng NGOẠI LỆ chủ trì/chấm công (không XEM hệ thống): cờ "sb_chutri_ds_cuatoi" = UserName
            // (đặt ở BE/Helper/ChuTriQuyen.ChoPhepDanhSachCuaToi, KHOA_DS). Truyền @iChuTriCCUser → SP thu hẹp về dự án mình CHỦ TRÌ ∪ mình QUẢN LÝ CHẤM CÔNG.
            object chuTriCCUser = DBNull.Value;
            if (_contextAccessor.HttpContext?.Items != null
                && _contextAccessor.HttpContext.Items.TryGetValue("sb_chutri_ds_cuatoi", out var _ctu) && _ctu is string _un && !string.IsNullOrWhiteSpace(_un))
                chuTriCCUser = _un;

            var parameters = new[]
            {
                //new SqlParameter("@iLoaiDuAnId", request.LoaiDuAnId),
                new SqlParameter("@iGiaiDoanId", request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iChuDauTuId", request.ChuDauTuId),
                new SqlParameter("@iNguoiChuTriId", request.NguoiChuTriId),
                new SqlParameter("@iTinhThanhId", request.TinhThanhId),
                new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@TrangThaiId", request.TrangThaiId.HasValue ? request.TrangThaiId : 0),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                // 08/12/2026: lọc «dự án tôi đang quản lý chấm công» — chỉ khi có cờ + UserName (BE tự điền)
                new SqlParameter("@iQLChamCongUser", (request.ToiQuanLyChamCong == true && !string.IsNullOrWhiteSpace(request.QLChamCongUser)) ? (object)request.QLChamCongUser : DBNull.Value),
                new SqlParameter("@iChuTriCCUser", chuTriCCUser),   // 08/12/2026 (A2): thu hẹp về chủ trì ∪ chấm công khi vào bằng ngoại lệ
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyDuAn>().ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_GetListPaging", parameters).ToList();


            var responseData = new GetListPagingResponse
            {
                PageIndex = request.PageIndex,
                Data = result,
                TotalRow = Convert.ToInt32(iTotalRow.Value)
            };
            response.Data = responseData;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    #region FolderDuan
    public BaseResponse<List<MODELCombobox>> GetListFolderDuAn(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        try
        {
            SqlParameter iTotalRow = new()
            {

                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
           {
                new SqlParameter("@iGiaiDoanId", request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iCongViecTrongGiaiDoanId", request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch)
            };


            var result = _unitOfWork.GetRepository<MODELCombobox>()
             .ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_GetList_Folder", parameters)
             .ToList();


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    public BaseResponse<MODELThongKeTrangThai> GetThongKeTrangThaiDuAn(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<MODELThongKeTrangThai>();
        try
        {

            // 08/12/2026 (A2) — số đếm trạng thái KHỚP danh sách khi vào bằng ngoại lệ chủ trì/chấm công (xem GetList): truyền @iChuTriCCUser = UserName.
            object chuTriCCUser = DBNull.Value;
            if (_contextAccessor.HttpContext?.Items != null
                && _contextAccessor.HttpContext.Items.TryGetValue("sb_chutri_ds_cuatoi", out var _ctu) && _ctu is string _un && !string.IsNullOrWhiteSpace(_un))
                chuTriCCUser = _un;

            var parameters = new[]
           {

                new SqlParameter("@iGiaiDoanId", request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iChuDauTuId", request.ChuDauTuId),
                new SqlParameter("@iNguoiChuTriId", request.NguoiChuTriId),
                new SqlParameter("@iTinhThanhId", request.TinhThanhId),
                new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iChuTriCCUser", chuTriCCUser),   // 08/12/2026 (A2)


            };



            var result = _unitOfWork.GetRepository<MODELCombobox>()
             .ExcuteStoredProcedure("sp_DUAN_ThongKeTrangThaiDuAn", parameters)
             .ToList();

            response.Data = new MODELThongKeTrangThai()
            {
                TatCa = result.FirstOrDefault(m => m.TrangThaiId == 0)?.TongSo ?? 0,
                DangLapHoSo = result.FirstOrDefault(m => m.TrangThaiId == 1)?.TongSo ?? 0,
                DangThucHien = result.FirstOrDefault(m => m.TrangThaiId == 2)?.TongSo ?? 0,
                BaoHanh = result.FirstOrDefault(m => m.TrangThaiId == 3)?.TongSo ?? 0,
                DuyTri = result.FirstOrDefault(m => m.TrangThaiId == 4)?.TongSo ?? 0,
                QuaHan = result.FirstOrDefault(m => m.TrangThaiId == 5)?.TongSo ?? 0,
                KetThuc = result.FirstOrDefault(m => m.TrangThaiId == 6)?.TongSo ?? 0,
                ChuaXacDinh = result.FirstOrDefault(m => m.TrangThaiId == 7)?.TongSo ?? 0,
            };

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<MODELQuanLyDuAn>> GetListDuAn(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<List<MODELQuanLyDuAn>>();
        try
        {
            SqlParameter iTotalRow = new()
            {

                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
           {
                new SqlParameter("@iGiaiDoanId", request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iCongViecTrongGiaiDoanId", request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch)
            };


            var result = _unitOfWork.GetRepository<MODELQuanLyDuAn>()
             .ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_GetList_DuAn", parameters)
             .ToList();


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<MODELCombobox>> GetListFolderGroup(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        try
        {
            SqlParameter iTotalRow = new()
            {

                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                  new SqlParameter("@iGiaiDoanId", request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iCongViecTrongGiaiDoanId", request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch)
            };


            var result = _unitOfWork.GetRepository<MODELCombobox>()
             .ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_GetList_Folder_Group", parameters)
             .ToList();


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<MODELCombobox>> GetListFolderCongViec(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        try
        {
            SqlParameter iTotalRow = new()
            {

                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                   new SqlParameter("@iGiaiDoanId", request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iCongViecTrongGiaiDoanId", request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch)
            };


            var result = _unitOfWork.GetRepository<MODELCombobox>()
             .ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_GetList_Folder_CongViec", parameters)
             .ToList();


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<MODELCombobox>> GetListFolderFile(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        try
        {
            SqlParameter iTotalRow = new()
            {

                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                   new SqlParameter("@iGiaiDoanId", request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iCongViecTrongGiaiDoanId", request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch)
            };


            var result = _unitOfWork.GetRepository<MODELCombobox>()
             .ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_GetList_Folder_File", parameters)
             .ToList();


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    //GET BY ID
    public BaseResponse<MODELQuanLyDuAn> GetById(GetByIdRequest request)
    {
        var response = new BaseResponse<MODELQuanLyDuAn>();
        try
        {
            var result = new MODELQuanLyDuAn();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                .Find(x => x.Id == request.Id && !x.IsDeleted);

            if (data is null)
            {
                throw new Exception("Không tìm thấy thông tin");
            }
            else
            {
                result = _mapper.Map<MODELQuanLyDuAn>(data);
                result.QuyThoiGian = (data.QuyThoiGianThucHien ?? 0) + " giờ";
                result.NguoiChuTriId = data.NguoiChuTriId;

                // Lấy danh sách kế hoạch xây dựng
                var existKeHoachXayDung = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHXAYDUNG>()
                    .GetAll(x => x.DuAnId == result.Id && !x.IsDeleted).ToList();
                var modelExistKeHoachXayDung = _mapper.Map<List<MODELKeHoachXayDung>>(existKeHoachXayDung);
                if (existKeHoachXayDung.Any())
                {
                    existKeHoachXayDung = existKeHoachXayDung.OrderBy(x => x.STT).ToList();

                    var giaiDoanIds = existKeHoachXayDung.Select(x => x.GiaiDoanId).Distinct().ToList();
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
                            modelGiaiDoan.KeHoachXayDungs.AddRange(modelExistKeHoachXayDung.Where(x => x.GiaiDoanId == modelGiaiDoan.Id));

                            result.KeHoachXayDungView.Add(modelGiaiDoan);
                        }
                    }
                }

                // Lấy danh sách phân công nhân sự
                var existPhanCongNhanSu = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU>()
                    .GetAll(x => x.DuAnId == result.Id && !x.IsDeleted).ToList();
                if (existPhanCongNhanSu.Any())
                {
                    result.PhanCongNhanSu = existPhanCongNhanSu.Select(x => x.NhanSuId).ToList();
                    var idNS = result.PhanCongNhanSu; var dsNS = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => idNS.Contains(x.Id)).ToList().ToDictionary(x => x.Id);
                    result.PhanCongNhanSuCombobox = existPhanCongNhanSu.Where(x => dsNS.ContainsKey(x.NhanSuId))
                        .Select(x => new MODELCombobox { Text = dsNS[x.NhanSuId].UserName + " - " + string.Concat(dsNS[x.NhanSuId].HoLot, ' ', dsNS[x.NhanSuId].Ten), Value = x.Id.ToString() }).ToList();
                }

                // Vật tư, thiết bị, phần mềm
                var vatTuThietBiPhanMem = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (vatTuThietBiPhanMem is not null)
                {
                    result.VatTuThietBiPhanMem = _mapper.Map<MODELVatTuThietBiPhanMem>(vatTuThietBiPhanMem);
                }
                else
                {
                    result.VatTuThietBiPhanMem = new MODELVatTuThietBiPhanMem();
                }

                // CV Đề nghị triển khai kiểm thử
                var cvDeNghiTrienKhaiKiemThu = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (cvDeNghiTrienKhaiKiemThu is not null)
                {
                    result.CvDeNghiTrienKhaiKiemThu = _mapper.Map<MODELCvDeNghiTrienKhaiKiemThu>(cvDeNghiTrienKhaiKiemThu);
                }
                else
                {
                    result.CvDeNghiTrienKhaiKiemThu = new MODELCvDeNghiTrienKhaiKiemThu();
                }

                // BB Kiểm phần mềm nội bộ trước khi cài đặt
                var bbKiemPhanMemNoiBo = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (bbKiemPhanMemNoiBo is not null)
                {
                    result.BBKiemPhanMemNoiBo = _mapper.Map<MODELBBKiemPhanMemNoiBoTruocKhiCaiDat>(bbKiemPhanMemNoiBo);
                }
                else
                {
                    result.BBKiemPhanMemNoiBo = new MODELBBKiemPhanMemNoiBoTruocKhiCaiDat();
                }

                // Kế hoạch vận hành thử nghiệm
                var keHoachVanHanhThuNghiem = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (keHoachVanHanhThuNghiem is not null)
                {
                    result.KeHoachVanHanhThuNghiem = _mapper.Map<MODELKeHoachVanHanhThuNghiem>(keHoachVanHanhThuNghiem);
                }
                else
                {
                    result.KeHoachVanHanhThuNghiem = new MODELKeHoachVanHanhThuNghiem();
                }

                // Kịch bản vận hành thử nghiệm
                var kichBanVanHanhThuNghiem = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (kichBanVanHanhThuNghiem is not null)
                {
                    result.KichBanVanHanhThuNghiem = _mapper.Map<MODELKichBanVanHanhThuNghiem>(kichBanVanHanhThuNghiem);
                }
                else
                {
                    result.KichBanVanHanhThuNghiem = new MODELKichBanVanHanhThuNghiem();
                }

                // Báo cáo kiểm thử
                var baoCaoKiemThu = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (baoCaoKiemThu is not null)
                {
                    result.BaoCaoKiemThu = _mapper.Map<MODELQuanLyDuAn_BaoCaoKiemThu>(baoCaoKiemThu);
                }
                else
                {
                    result.BaoCaoKiemThu = new MODELQuanLyDuAn_BaoCaoKiemThu();
                }

                // Biên bản nghiệm thu
                var bienBanNghiemThu = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHU>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (bienBanNghiemThu is not null)
                {
                    result.BienBanNghiemThu = _mapper.Map<MODELQuanLyDuAn_BienBanNghiemThu>(bienBanNghiemThu);
                }
                else
                {
                    result.BienBanNghiemThu = new MODELQuanLyDuAn_BienBanNghiemThu();
                }

                // Biên bản nghiệm thu cài đặt
                var bienBanNghiemThuCaiDat = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (bienBanNghiemThuCaiDat is not null)
                {
                    result.BienBanNghiemThuCaiDat = _mapper.Map<MODELQuanLyDuAn_BienBanNghiemThuCaiDat>(bienBanNghiemThuCaiDat);
                }
                else
                {
                    result.BienBanNghiemThuCaiDat = new MODELQuanLyDuAn_BienBanNghiemThuCaiDat();
                }

                // Kế hoạch triển khai tập huấn
                var keHoachTrienKhaiTapHuan = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (keHoachTrienKhaiTapHuan is not null)
                {
                    result.KeHoachTrienKhaiTapHuan = _mapper.Map<MODELQuanLyDuAn_KeHoachTrienKhaiTapHuan>(keHoachTrienKhaiTapHuan);
                }
                else
                {
                    result.KeHoachTrienKhaiTapHuan = new MODELQuanLyDuAn_KeHoachTrienKhaiTapHuan();
                }

                // Biên bản xác nhận HDSD
                var bienBanXacNhanHDSD = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANXACNHANHDSD>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (bienBanXacNhanHDSD is not null)
                {
                    result.BienBanXacNhanHDSD = _mapper.Map<MODELQuanLyDuAn_BienBanXacNhanHDSD>(bienBanXacNhanHDSD);
                }
                else
                {
                    result.BienBanXacNhanHDSD = new MODELQuanLyDuAn_BienBanXacNhanHDSD();
                }

                // Biên bản bàn giao mã nguồn
                var bienBanBanGiaoMaNguon = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUON>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (bienBanBanGiaoMaNguon is not null)
                {
                    result.BienBanBanGiaoMaNguon = _mapper.Map<MODELQuanLyDuAn_BienBanBanGiaoMaNguon>(bienBanBanGiaoMaNguon);
                }
                else
                {
                    result.BienBanBanGiaoMaNguon = new MODELQuanLyDuAn_BienBanBanGiaoMaNguon();
                }

                // Báo cáo hoàn thành hợp đồng
                var baoCaoHoanThanhHopDong = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOHOANTHANHHOPDONG>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (baoCaoHoanThanhHopDong is not null)
                {
                    result.BaoCaoHoanThanhHopDong = _mapper.Map<MODELQuanLyDuAn_BaoCaoHoanThanhHopDong>(baoCaoHoanThanhHopDong);
                }
                else
                {
                    result.BaoCaoHoanThanhHopDong = new MODELQuanLyDuAn_BaoCaoHoanThanhHopDong();
                }

                result.ListChiPhiThucHien = GetListChiPhiThucHien(result.Id);
            }
            response.Data = result;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //GET BY POST (INSERT/UPDATE)
    public BaseResponse<PostQuanLyDuAnRequest> GetByPost(GetDuAnSuaRequest request)
    {
        var response = new BaseResponse<PostQuanLyDuAnRequest>();
        try
        {
            var result = new PostQuanLyDuAnRequest();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == request.Id && !x.IsDeleted);
            // Có mã mà không thấy là dự án đã bị xóa: báo rõ, không mở form trống để khỏi tạo nhầm dự án mới
            if (data is null && request.Id is Guid ma && ma != Guid.Empty) throw new Exception("Dự án không còn hoặc đã bị xóa");
            if (data is null)
            {
                result.Id = Guid.NewGuid();
                result.IsEdit = false;
                result.CvDeNghiTrienKhaiKiemThu = new POSTCvDeNghiTrienKhaiKiemThuRequest();
                result.BBKiemPhanMemNoiBo = new POSTBBKiemPhanMemNoiBoTruocKhiCaiDatRequest();
                result.KeHoachVanHanhThuNghiem = new POSTKeHoachVanHanhThuNghiemRequest();
                result.KichBanVanHanhThuNghiem = new POSTKichBanVanHanhThuNghiemRequest();
                result.BaoCaoKiemThu = new POSTQuanLyDuAn_BaoCaoKiemThuRequest();
                result.BienBanNghiemThu = new POSTQuanLyDuAn_BienBanNghiemThuRequest();
                result.BienBanNghiemThuCaiDat = new POSTQuanLyDuAn_BienBanNghiemThuCaiDatRequest();
                result.KeHoachTrienKhaiTapHuan = new POSTQuanLyDuAn_KeHoachTrienKhaiTapHuanRequest();
                result.BienBanXacNhanHDSD = new POSTQuanLyDuAn_BienBanXacNhanHDSDRequest();
                result.BienBanBanGiaoMaNguon = new POSTQuanLyDuAn_BienBanBanGiaoMaNguonRequest();
                result.BaoCaoHoanThanhHopDong = new POSTQuanLyDuAn_BaoCaoHoanThanhHopDongRequest();
                result.ListChiPhiThucHien = new List<PostChiPhiThucHienRequest>();
            }
            else
            {
                result = _mapper.Map<PostQuanLyDuAnRequest>(data);
                result.IsEdit = true;

                // Lấy danh sách kế hoạch xây dựng
                var existKeHoachXayDung = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHXAYDUNG>()
                    .GetAll(x => x.DuAnId == result.Id && !x.IsDeleted).ToList();
                var modelExistKeHoachXayDung = _mapper.Map<List<MODELKeHoachXayDung>>(existKeHoachXayDung);
                if (existKeHoachXayDung.Any())
                {
                    existKeHoachXayDung = existKeHoachXayDung.OrderBy(x => x.STT).ToList();

                    var giaiDoanIds = existKeHoachXayDung.Select(x => x.GiaiDoanId).Distinct().ToList();
                    var giaiDoans = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>().GetAll(x => giaiDoanIds.Contains(x.Id) && !x.IsDeleted && x.IsActived).ToList().ToDictionary(x => x.Id);
                    foreach (var item in giaiDoanIds)
                    {
                        if (!giaiDoans.TryGetValue(item, out var giaiDoan)) continue;
                        var modelGiaiDoan = _mapper.Map<MODELGiaiDoanDuAn>(giaiDoan);
                        modelGiaiDoan.KeHoachXayDungs.AddRange(modelExistKeHoachXayDung.Where(x => x.GiaiDoanId == modelGiaiDoan.Id));
                        result.KeHoachXayDungView.Add(modelGiaiDoan);
                    }
                }

                // Lấy danh sách phân công nhân sự
                var existPhanCongNhanSu = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU>()
                    .GetAll(x => x.DuAnId == result.Id && !x.IsDeleted).ToList();
                if (existPhanCongNhanSu.Any())
                {
                    result.PhanCongNhanSu = existPhanCongNhanSu.Select(x => x.NhanSuId).ToList();
                    var nhanSuIds = result.PhanCongNhanSu;
                    var taiKhoans = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => nhanSuIds.Contains(x.Id)).Select(x => new { x.Id, x.UserName, x.HoLot, x.Ten }).ToList().ToDictionary(x => x.Id);
                    result.PhanCongNhanSuCombobox = nhanSuIds.Where(taiKhoans.ContainsKey).Select(x => new MODELCombobox
                    {
                        Text = taiKhoans[x].UserName + " - " + string.Concat(taiKhoans[x].HoLot, ' ', taiKhoans[x].Ten),
                        Value = x.ToString()
                    }).ToList();
                }

                if (!request.Gon)
                {
                // Vật tư, thiết bị, phần mềm
                var vatTuThietBiPhanMem = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (vatTuThietBiPhanMem is not null)
                {
                    result.VatTuThietBiPhanMem = _mapper.Map<POSTVatTuThietBiPhanMemRequest>(vatTuThietBiPhanMem);
                }
                else
                {
                    result.VatTuThietBiPhanMem = new POSTVatTuThietBiPhanMemRequest();
                }

                // CV Đề nghị triển khai kiểm thử
                var cvDeNghiTrienKhaiKiemThu = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (cvDeNghiTrienKhaiKiemThu is not null)
                {
                    result.CvDeNghiTrienKhaiKiemThu = _mapper.Map<POSTCvDeNghiTrienKhaiKiemThuRequest>(cvDeNghiTrienKhaiKiemThu);
                }
                else
                {
                    result.CvDeNghiTrienKhaiKiemThu = new POSTCvDeNghiTrienKhaiKiemThuRequest();
                }

                // BB Kiểm phần mềm nội bộ trước khi cài đặt
                var bbKiemPhanMemNoiBo = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (bbKiemPhanMemNoiBo is not null)
                {
                    result.BBKiemPhanMemNoiBo = _mapper.Map<POSTBBKiemPhanMemNoiBoTruocKhiCaiDatRequest>(bbKiemPhanMemNoiBo);
                }
                else
                {
                    result.BBKiemPhanMemNoiBo = new POSTBBKiemPhanMemNoiBoTruocKhiCaiDatRequest();
                }

                // Kế hoạch vận hành thử nghiệm
                var keHoachVanHanhThuNghiem = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (keHoachVanHanhThuNghiem is not null)
                {
                    result.KeHoachVanHanhThuNghiem = _mapper.Map<POSTKeHoachVanHanhThuNghiemRequest>(keHoachVanHanhThuNghiem);
                }
                else
                {
                    result.KeHoachVanHanhThuNghiem = new POSTKeHoachVanHanhThuNghiemRequest();
                }

                // Kịch bản vận hành thử nghiệm
                var kichBanVanHanhThuNghiem = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (kichBanVanHanhThuNghiem is not null)
                {
                    result.KichBanVanHanhThuNghiem = _mapper.Map<POSTKichBanVanHanhThuNghiemRequest>(kichBanVanHanhThuNghiem);
                }
                else
                {
                    result.KichBanVanHanhThuNghiem = new POSTKichBanVanHanhThuNghiemRequest();
                }

                // Báo cáo kiểm thử
                var baoCaoKiemThu = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (baoCaoKiemThu is not null)
                {
                    result.BaoCaoKiemThu = _mapper.Map<POSTQuanLyDuAn_BaoCaoKiemThuRequest>(baoCaoKiemThu);
                }
                else
                {
                    result.BaoCaoKiemThu = new POSTQuanLyDuAn_BaoCaoKiemThuRequest();
                }

                // Biên bản nghiệm thu
                var bienBanNghiemThu = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHU>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (bienBanNghiemThu is not null)
                {
                    result.BienBanNghiemThu = _mapper.Map<POSTQuanLyDuAn_BienBanNghiemThuRequest>(bienBanNghiemThu);
                }
                else
                {
                    result.BienBanNghiemThu = new POSTQuanLyDuAn_BienBanNghiemThuRequest();
                }

                // Biên bản nghiệm thu cài đặt
                var bienBanNghiemThuCaiDat = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (bienBanNghiemThuCaiDat is not null)
                {
                    result.BienBanNghiemThuCaiDat = _mapper.Map<POSTQuanLyDuAn_BienBanNghiemThuCaiDatRequest>(bienBanNghiemThuCaiDat);
                }
                else
                {
                    result.BienBanNghiemThuCaiDat = new POSTQuanLyDuAn_BienBanNghiemThuCaiDatRequest();
                }

                // Kế hoạch triển khai tập huấn
                var keHoachTrienKhaiTapHuan = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (keHoachTrienKhaiTapHuan is not null)
                {
                    result.KeHoachTrienKhaiTapHuan = _mapper.Map<POSTQuanLyDuAn_KeHoachTrienKhaiTapHuanRequest>(keHoachTrienKhaiTapHuan);
                }
                else
                {
                    result.KeHoachTrienKhaiTapHuan = new POSTQuanLyDuAn_KeHoachTrienKhaiTapHuanRequest();
                }

                //Biên bản xác nhận HDSD
                var bienBanXacNhanHDSD = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANXACNHANHDSD>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (bienBanXacNhanHDSD is not null)
                {
                    result.BienBanXacNhanHDSD = _mapper.Map<POSTQuanLyDuAn_BienBanXacNhanHDSDRequest>(bienBanXacNhanHDSD);
                }
                else
                {
                    result.BienBanXacNhanHDSD = new POSTQuanLyDuAn_BienBanXacNhanHDSDRequest();
                }

                // Biên bản bàn giao mã nguồn
                var bienBanBanGiaoMaNguon = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUON>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (bienBanBanGiaoMaNguon is not null)
                {
                    result.BienBanBanGiaoMaNguon = _mapper.Map<POSTQuanLyDuAn_BienBanBanGiaoMaNguonRequest>(bienBanBanGiaoMaNguon);
                }
                else
                {
                    result.BienBanBanGiaoMaNguon = new POSTQuanLyDuAn_BienBanBanGiaoMaNguonRequest();
                }

                // Báo cáo hoàn thành hợp đồng
                var baoCaoHoanThanhHopDong = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOHOANTHANHHOPDONG>()
                    .Find(x => x.DuAnId == result.Id && !x.IsDeleted);
                if (baoCaoHoanThanhHopDong is not null)
                {
                    result.BaoCaoHoanThanhHopDong = _mapper.Map<POSTQuanLyDuAn_BaoCaoHoanThanhHopDongRequest>(baoCaoHoanThanhHopDong);
                }
                else
                {
                    result.BaoCaoHoanThanhHopDong = new POSTQuanLyDuAn_BaoCaoHoanThanhHopDongRequest();
                }

                result.ListChiPhiThucHien = GetListChiPhiThucHien(result.Id);
                }

            }
            response.Data = result;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    #region Thêm, sửa, xóa
    private static readonly Guid GiaiDoanHoanThanh = Guid.Parse("DCE06D7E-5DD7-4823-B8CE-37AAE3163762");
    private string NguoiDung => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "";
    private ENTITIES.DBContent.DUAN_QUANLYDUAN DuAnConDung(Guid id) => _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Dự án không còn hoặc đã bị xóa");

    // Kiểm tra trước khi ghi: mã không trùng dự án đang dùng, thời gian hợp lệ, chi phí thực hiện đủ dữ liệu
    private void KiemTraDuAn(PostQuanLyDuAnRequest request, Guid? boQua)
    {
        request.MaDuAn = request.MaDuAn?.Trim(); request.TenDuAn = request.TenDuAn?.Trim();
        if (string.IsNullOrEmpty(request.MaDuAn)) throw new Exception("Mã dự án bắt buộc nhập");
        if (string.IsNullOrEmpty(request.TenDuAn)) throw new Exception("Tên dự án bắt buộc nhập");
        var ma = request.MaDuAn;
        if (_unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetAll(x => x.MaDuAn == ma && !x.IsDeleted && x.Id != boQua).Any()) throw new Exception("Mã dự án đã tồn tại");
        if (request.ThoiGianKetThuc < request.ThoiGianBatDau) throw new Exception("Thời gian kết thúc phải từ thời gian bắt đầu trở đi");
        var chiPhi = request.ListChiPhiThucHien; if (chiPhi == null) return;
        if (chiPhi.Any(x => string.IsNullOrEmpty(x.NoiDung))) throw new Exception("Chi phí thực hiện - nội dung không được trống");
        if (chiPhi.Any(x => !x.SoLuong.HasValue)) throw new Exception("Chi phí thực hiện - số lượng không được trống");
        if (chiPhi.Any(x => !x.DonGia.HasValue)) throw new Exception("Chi phí thực hiện - đơn giá không được trống");
        if (chiPhi.GroupBy(x => new { x.ThanhPhanId, x.GiaiDoanId, x.CongViecTrongGiaiDoanId, x.NoiDung }).Any(g => g.Count() > 1)) throw new Exception("Danh sách chi phí thực hiện trùng nội dung");
    }

    // Biên bản, báo cáo đi kèm: không gửi thì tạo bản trống
    private void ThemPhu<T>(object? nguon, Guid duAnId, DateTime luc) where T : class, new()
    {
        var x = nguon == null ? new T() : _mapper.Map<T>(nguon);
        void Dat(string ten, object giaTri) => typeof(T).GetProperty(ten)!.SetValue(x, giaTri);
        Dat("Id", Guid.NewGuid()); Dat("DuAnId", duAnId); Dat("NguoiTao", NguoiDung); Dat("NgayTao", luc); Dat("NguoiSua", NguoiDung); Dat("NgaySua", luc);
        _unitOfWork.GetRepository<T>().Add(x);
    }

    // Nhân sự dự án: chỉ thêm người mới, gỡ người không còn; null là không đổi
    private void GhiNhanSu(Guid duAnId, List<Guid>? nhanSu, DateTime luc)
    {
        if (nhanSu == null) return;
        var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU>(); var moi = nhanSu.Where(x => x != Guid.Empty).ToHashSet();
        var cu = repo.GetAll(x => x.DuAnId == duAnId && !x.IsDeleted).ToList();
        foreach (var x in cu.Where(x => !moi.Contains(x.NhanSuId))) { x.IsDeleted = true; x.NgayXoa = luc; x.NguoiXoa = NguoiDung; repo.Update(x); }
        foreach (var id in moi.Except(cu.Select(x => x.NhanSuId)))
            repo.Add(new ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU { Id = Guid.NewGuid(), DuAnId = duAnId, NhanSuId = id, NguoiTao = NguoiDung, NgayTao = luc, NguoiSua = NguoiDung, NgaySua = luc });
    }

    // Kế hoạch xây dựng: dòng không đổi thì giữ nguyên; null là không đổi
    private void GhiKeHoach(Guid duAnId, List<MODELS.DUAN.QUANLYDUAN_KEHOACHXAYDUNG.Requests.POSTKeHoachXayDungRequest>? keHoach, DateTime luc)
    {
        if (keHoach == null) return;
        var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHXAYDUNG>();
        var cu = repo.GetAll(x => x.DuAnId == duAnId && !x.IsDeleted).ToList();
        foreach (var item in keHoach)
        {
            var dong = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHXAYDUNG>(item);
            var trung = cu.FirstOrDefault(x => x.GiaiDoanId == dong.GiaiDoanId && x.STT == dong.STT && x.TenCongViec == dong.TenCongViec);
            if (trung != null) { cu.Remove(trung); continue; }
            dong.Id = Guid.NewGuid(); dong.DuAnId = duAnId; dong.IsDeleted = false; dong.NguoiTao = NguoiDung; dong.NgayTao = luc; dong.NguoiSua = NguoiDung; dong.NgaySua = luc;
            repo.Add(dong);
        }
        foreach (var x in cu) { x.IsDeleted = true; x.NgayXoa = luc; x.NguoiXoa = NguoiDung; repo.Update(x); }
    }

    // Chi phí thực hiện: thêm, sửa, xóa theo danh sách gửi lên; null là không đổi
    private void GhiChiPhi(Guid duAnId, List<PostChiPhiThucHienRequest>? chiPhi)
    {
        if (chiPhi == null) return;
        var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_CHIPHITHUCHIEN>();
        var cu = repo.GetAll(x => x.DuAnId == duAnId).ToList().ToDictionary(x => x.Id); var giu = chiPhi.Select(x => x.Id).ToHashSet();
        var bo = cu.Values.Where(x => !giu.Contains(x.Id)).ToList(); if (bo.Count > 0) repo.DeleteRange(bo);
        foreach (var item in chiPhi)
        {
            var co = cu.TryGetValue(item.Id, out var dong); dong ??= new ENTITIES.DBContent.DUAN_QUANLYDUAN_CHIPHITHUCHIEN();
            _mapper.Map(item, dong);
            if (!co) dong.Id = item.Id != Guid.Empty ? item.Id : Guid.NewGuid();
            dong.DuAnId = duAnId;
            dong.ThanhTien = item.ThanhTien.GetValueOrDefault() > 0 ? item.ThanhTien : dong.DonGia.GetValueOrDefault(0) * dong.SoLuong.GetValueOrDefault(1);
            if (co) repo.Update(dong); else repo.Add(dong);
        }
    }

    // Ô form không gửi lên thì giữ giá trị đang lưu, không để giá trị mặc định đè lên
    private static List<(System.Reflection.PropertyInfo, object?)> GiaTriGiu(ENTITIES.DBContent.DUAN_QUANLYDUAN duAn, List<string>? truongGui)
    {
        if (truongGui == null) return new();
        var gui = truongGui.ToHashSet(StringComparer.OrdinalIgnoreCase); var nhan = typeof(PostQuanLyDuAnRequest).GetProperties().Select(x => x.Name).ToHashSet();
        return typeof(ENTITIES.DBContent.DUAN_QUANLYDUAN).GetProperties().Where(x => x.CanWrite && nhan.Contains(x.Name) && !gui.Contains(x.Name)).Select(x => (x, x.GetValue(duAn))).ToList();
    }

    //INSERT
    public BaseResponse<MODELQuanLyDuAn> Insert(PostQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<MODELQuanLyDuAn>();
        try
        {
            KiemTraDuAn(request, null);
            var luc = DateTime.Now; var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYDUAN>(request);
            add.NguoiTao = add.NguoiSua = NguoiDung; add.NgayTao = luc; add.NgaySua = luc; add.IsActived = true;
            if (request.IsCanhBaoHetHan != true) add.IsCanhBaoHetHan = false;
            // Nếu giai đoạn là Hoàn thành thì ngày bảo hành = ngày nghiệm thu
            if (add.GiaiDoanId == GiaiDoanHoanThanh) add.BaoHanh_TuNgay = add.HoanThanh_NgayNghiemThu;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Add(add);

            GhiKeHoach(add.Id, request.KeHoachXayDung, luc);
            GhiNhanSu(add.Id, request.PhanCongNhanSu, luc);
            ThemPhu<ENTITIES.DBContent.DUAN_QUANLYDUAN_VATTUTHIETBIPHANMEM>(request.VatTuThietBiPhanMem, add.Id, luc);
            ThemPhu<ENTITIES.DBContent.DUAN_QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU>(request.CvDeNghiTrienKhaiKiemThu, add.Id, luc);
            ThemPhu<ENTITIES.DBContent.DUAN_QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT>(request.BBKiemPhanMemNoiBo, add.Id, luc);
            ThemPhu<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM>(request.KeHoachVanHanhThuNghiem, add.Id, luc);
            ThemPhu<ENTITIES.DBContent.DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM>(request.KichBanVanHanhThuNghiem, add.Id, luc);
            ThemPhu<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU>(request.BaoCaoKiemThu, add.Id, luc);
            ThemPhu<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHU>(request.BienBanNghiemThu, add.Id, luc);
            ThemPhu<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT>(request.BienBanNghiemThuCaiDat, add.Id, luc);
            ThemPhu<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN>(request.KeHoachTrienKhaiTapHuan, add.Id, luc);
            ThemPhu<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANXACNHANHDSD>(request.BienBanXacNhanHDSD, add.Id, luc);
            ThemPhu<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUON>(request.BienBanBanGiaoMaNguon, add.Id, luc);
            ThemPhu<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOHOANTHANHHOPDONG>(request.BaoCaoHoanThanhHopDong, add.Id, luc);
            GhiChiPhi(add.Id, request.ListChiPhiThucHien);

            _unitOfWork.Commit();
            response.Data = _mapper.Map<MODELQuanLyDuAn>(add);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //UPDATE
    // Phase 21 (30/11/2026): khách hàng dùng chung DM_CHUDAUTU — dự án luôn lưu ChuDauTuId; cột chữ ChuDauTu = tên trong danh mục (báo cáo đọc cột này).
    // Chọn khách có sẵn thì dùng luôn; chỉ gõ tên thì tìm theo mã hoặc tên chuẩn hoá (bỏ dấu, hoa thường, khoảng trắng, tiền tố "MÃ - ") rồi mới tạo mới.
    private void GanChuDauTu(ENTITIES.DBContent.DUAN_QUANLYDUAN da, Guid? idChon, string? chu)
    {
        var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUDAUTU>();
        ENTITIES.DBContent.DM_CHUDAUTU? kh = idChon is Guid g && g != Guid.Empty ? repo.Find(x => x.Id == g && !x.IsDeleted) : null;
        if (kh == null && !string.IsNullOrWhiteSpace(chu))
        {
            // "Mã - Tên": chỉ tách ở dấu gạch đầu tiên, tên có dấu gạch vẫn giữ đủ
            chu = chu.Trim(); var parts = chu.Contains(" - ") ? chu.Split(" - ", 2) : new[] { chu };
            var maToChuc = parts[0].Trim(); var tenToChuc = parts[^1].Trim(); var khoa = REPONSITORY.DANHMUC.CHUDAUTU.CHUDAUTUService.KhoaTen(tenToChuc);
            kh = repo.GetAll(x => !x.IsDeleted).ToList().FirstOrDefault(x => (parts.Length > 1 && x.MaToChuc == maToChuc) || REPONSITORY.DANHMUC.CHUDAUTU.CHUDAUTUService.KhoaTen(x.TenToChuc) == khoa);
            if (kh is null)
            {
                // chỉ gõ tên (không "MÃ - Tên") → mã tự sinh KH-nnnn như dữ liệu đã thống nhất, không lấy cả tên làm mã
                if (parts.Length == 1)
                {
                    var so = repo.GetAll(x => x.MaToChuc.StartsWith("KH-")).Select(x => x.MaToChuc).ToList()
                        .Select(x => int.TryParse(x.Substring(3), out var n) ? n : 0).DefaultIfEmpty(0).Max();
                    maToChuc = "KH-" + (so + 1).ToString("0000");
                }
                kh = new ENTITIES.DBContent.DM_CHUDAUTU { Id = Guid.NewGuid(), MaToChuc = maToChuc.Length > 256 ? maToChuc[..256] : maToChuc, TenToChuc = tenToChuc, NguoiTao = NguoiDung, NgayTao = DateTime.Now, NguoiSua = NguoiDung, NgaySua = DateTime.Now, IsActived = true, IsDeleted = false };
                repo.Add(kh);
            }
        }
        if (kh == null) return;
        da.ChuDauTuId = kh.Id;
        da.ChuDauTu = kh.TenToChuc?.Length > 500 ? kh.TenToChuc[..500] : kh.TenToChuc;
    }

    // 14/12/2026 NGUYÊN TẮC CHUNG (chủ dự án): Giá trị HĐ dự án = tổng các hợp đồng trong Bảng giá hợp đồng (DOCUMENTS/DuAn/duan_giatrihd_tong_hopdong_14-12.sql).
    // Gọi sau mọi lần ghi hợp đồng / giá trị dự án; dự án chưa có hợp đồng có giá trị thì giữ số nhập tay. Lỗi đồng bộ không chặn việc lưu.
    private void DongBoGiaTriHD(Guid? duAnId)
    {
        if (duAnId == null || duAnId == Guid.Empty) return;
        try { _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().ExcuteStoredProcedure("sp_DUAN_GiaTriHD_DongBo", new Microsoft.Data.SqlClient.SqlParameter("@iDuAnId", duAnId.Value)); } catch { }
    }
    public BaseResponse<MODELQuanLyDuAn> Update(PostQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<MODELQuanLyDuAn>();
        try
        {
            var update = DuAnConDung(request.Id);
            KiemTraDuAn(request, request.Id);
            var giaiDoanCu = update.GiaiDoanId; var ttDuAnCu = update.TrangThaiDuAnId;   // 09/12: guard chặn đóng dự án còn tài sản
            var luc = DateTime.Now; var giu = GiaTriGiu(update, request.TruongGui);
            _mapper.Map(request, update);
            foreach (var (truong, giaTri) in giu) truong.SetValue(update, giaTri);
            if (ttDuAnCu != null && update.TrangThaiDuAnId == null) throw new Exception("Trạng thái dự án không được để trống");   // 15/12: chỉ dự án vốn chưa có trạng thái mới được lưu trống
            // 09/12/2026: không cho chuyển dự án sang Hoàn thành khi còn tài sản gắn dự án (DuAnHienTaiId) chưa thu hồi/thanh lý.
            bool vaoHoanThanh = (update.GiaiDoanId == GiaiDoanHoanThanh && giaiDoanCu != GiaiDoanHoanThanh)
                             || (update.TrangThaiDuAnId is 6 or 9 && ttDuAnCu is not (6 or 9));
            if (vaoHoanThanh)
            {
                var chan = _unitOfWork.GetRepository<MODELTaiSanChanDong>().ExcuteStoredProcedureFirstOrDefault(
                    "sp_TS_DuAn_ChanDong", new[] { new SqlParameter("@iDuAnId", update.Id) });
                if (chan != null && chan.So > 0)
                    throw new Exception($"Dự án còn {chan.So} tài sản chưa thu hồi / thanh lý — chưa thể chuyển sang Hoàn thành / Đã huỷ. Hãy trả tài sản về kho hoặc chuyển dự án khác trước: {chan.DanhSach}");
            }
            if (request.TruongGui == null || request.TruongGui.Any(t => t.Equals(nameof(request.ChuDauTuId), StringComparison.OrdinalIgnoreCase) || t.Equals(nameof(request.ChuDauTu), StringComparison.OrdinalIgnoreCase)))
                GanChuDauTu(update, request.ChuDauTuId, request.ChuDauTu);
            update.NguoiSua = NguoiDung; update.NgaySua = luc;
            // Nếu giai đoạn là Hoàn thành thì ngày bảo hành = ngày nghiệm thu
            if (update.GiaiDoanId == GiaiDoanHoanThanh) update.BaoHanh_TuNgay = update.HoanThanh_NgayNghiemThu;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Update(update);

            GhiKeHoach(update.Id, request.KeHoachXayDung, luc);
            GhiNhanSu(update.Id, request.PhanCongNhanSu, luc);
            GhiChiPhi(update.Id, request.ListChiPhiThucHien);

            _unitOfWork.Commit();
            DongBoGiaTriHD(update.Id);   // 14/12: dự án đã có hợp đồng → Giá trị HĐ = tổng hợp đồng (ô nhập tay không đè)
            response.Data = _mapper.Map<MODELQuanLyDuAn>(update);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<MODELQuanLyDuAn> UpdateNhanSuDuAn(PostQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<MODELQuanLyDuAn>();
        try
        {
            var update = DuAnConDung(request.Id); var luc = DateTime.Now;
            if (request.NguoiChuTriId is Guid chuTri && chuTri != Guid.Empty && (request.TruongGui == null || request.TruongGui.Contains(nameof(request.NguoiChuTriId), StringComparer.OrdinalIgnoreCase))) update.NguoiChuTriId = chuTri;
            update.NguoiSua = NguoiDung; update.NgaySua = luc;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Update(update);
            GhiNhanSu(update.Id, request.PhanCongNhanSu, luc);

            _unitOfWork.Commit();
            response.Data = _mapper.Map<MODELQuanLyDuAn>(update);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    /// <summary>Đếm dữ liệu đang gắn với các dự án để người xóa biết trước</summary>
    public BaseResponse<List<MODELKiemTraXoaDuAn>> KiemTraXoa(DeleteListRequest request)
    {
        var response = new BaseResponse<List<MODELKiemTraXoaDuAn>>();
        try
        {
            var ids = (request?.Ids ?? new()).Distinct().ToList(); const int VIEC_XONG = 6;
            var viec = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().GetAll(x => ids.Contains(x.DuAnId) && !x.IsDeleted && x.TrangThaiId != VIEC_XONG).GroupBy(x => x.DuAnId).Select(g => new { g.Key, So = g.Count() }).ToList().ToDictionary(x => x.Key, x => x.So);
            var chi = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().GetAll(x => ids.Contains(x.DuAnId) && !x.IsDeleted).GroupBy(x => x.DuAnId).Select(g => new { g.Key, So = g.Count() }).ToList().ToDictionary(x => x.Key, x => x.So);
            var thu = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().GetAll(x => ids.Contains(x.DuAnId) && !x.IsDeleted).GroupBy(x => x.DuAnId).Select(g => new { g.Key, So = g.Count() }).ToList().ToDictionary(x => x.Key, x => x.So);
            var hoSo = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>().GetAll(x => ids.Contains(x.DuAnId) && !x.IsDeleted).GroupBy(x => x.DuAnId).Select(g => new { g.Key, So = g.Count() }).ToList().ToDictionary(x => x.Key, x => x.So);
            response.Data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetAll(x => ids.Contains(x.Id) && !x.IsDeleted).Select(x => new { x.Id, x.TenDuAn }).ToList()
                .Select(x => new MODELKiemTraXoaDuAn { Id = x.Id, Ten = x.TenDuAn, ViecChuaXong = viec.GetValueOrDefault(x.Id), PhieuChi = chi.GetValueOrDefault(x.Id), PhieuThu = thu.GetValueOrDefault(x.Id), HoSo = hoSo.GetValueOrDefault(x.Id) }).ToList();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    // Đánh dấu xóa một lượt; dự án đã xóa trước đó thì bỏ qua để giữ đúng người và giờ xóa
    private void XoaDuAn(List<Guid> ids)
    {
        if (ids.Count == 0) throw new Exception("Chưa chọn dự án cần xóa");
        var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>(); var luc = DateTime.Now;
        var ds = repo.GetAll(x => ids.Contains(x.Id) && !x.IsDeleted).ToList();
        if (ds.Count == 0) throw new Exception("Dự án không còn hoặc đã bị xóa");
        foreach (var x in ds) { x.IsDeleted = true; x.NguoiXoa = NguoiDung; x.NgayXoa = luc; repo.Update(x); }
        _unitOfWork.Commit();
    }

    //DELETE
    public BaseResponse<string> Delete(DeleteRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            XoaDuAn(new List<Guid> { request.Id });
            response.Data = request.Id.ToString();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //DELETE LIST
    public BaseResponse<string> DeleteList(DeleteListRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var ids = (request?.Ids ?? new()).Distinct().ToList();
            XoaDuAn(ids);
            response.Data = string.Join(',', ids);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    public BaseResponse<List<MODELTongDuAn>> GetTongDuAnTheoTungGiaiDoan()
    {
        var response = new BaseResponse<List<MODELTongDuAn>>();
        try
        {
            var result = _unitOfWork.GetRepository<MODELTongDuAn>().ExcuteStoredProcedure("sp_DUAN_GETCOUNT_TUNGGIAIDOAN")
                .ToList();
            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    #region  
    /// <summary>
    /// GetListCongViecDuAnFromBuoc 
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    public BaseResponse<List<MODELCongViecDuAn>> GetListCongViecDuAnFromBuoc(GetByIdRequest request)
    {
        var response = new BaseResponse<List<MODELCongViecDuAn>>();
        try
        {
            var parameters = new[]
        {
                new SqlParameter("@iDuAnId",
                    request.Id)

            };
            var result = _unitOfWork.GetRepository<MODELCongViecDuAn>().ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_List", parameters).ToList();

            response.Data = result;
        }
        catch (Exception e)
        {
            response.Error = true;
            response.Message = e.Message;
        }
        return response;
    }
    /// <summary>
    /// Loc bước dự án
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    public BaseResponse<List<MODELTrangThaiBuoc>> GetAllBuocDuAn(GetByIdRequest request)
    {
        BaseResponse<List<MODELTrangThaiBuoc>> response = new BaseResponse<List<MODELTrangThaiBuoc>>();
        try
        {

            var parameters = new[]
            {
                new SqlParameter("@iDuAnId",
                    request.Id)

            };

            var result = _unitOfWork.GetRepository<MODELTrangThaiBuoc>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_List_Buoc", parameters)
                .ToList();


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    #endregion
    #region Loc du an
    /// <summary>
    /// Loc du an tu cong viec
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    public BaseResponse<List<MODELCombobox>> GetAllComboBoxNew(GetListQuanLyCongViecRequest request)
    {
        BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
        try
        {


            var parameters = new[]
            {
                new SqlParameter("@iDuAnId",
                    request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iGiaiDoanId",
                    request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iTrangThaiId", request.TrangThaiId),
                new SqlParameter("@iTuNgay",
                    request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay",
                    request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                new SqlParameter("@iCongViecTrongGiaiDoanId",
                    request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iNguoiThucHienId",
                    request.NguoiThucHienId.HasValue ? request.NguoiThucHienId : DBNull.Value),
                new SqlParameter("@iNguoiKiemTraId",
                    request.NguoiKiemTraId.HasValue ? request.NguoiKiemTraId : DBNull.Value),
                new SqlParameter("@iAssignTo",
                    request.AssignTo.HasValue ? request.AssignTo : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage)
            };

            var result = _unitOfWork.GetRepository<MODELCombobox>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetListPaging_DuAn", parameters)
                .ToList();


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    public BaseResponse<List<MODELCombobox>> GetAllComboBox(GetAllRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
            .GetAll(x => !x.IsDeleted)
            .Select(x => new { x.Id, x.MaDuAn, x.TenDuAn, x.IsActived })
            .ToList()
            .OrderBy(x => x.TenDuAn)
            .ThenByDescending(x => x.IsActived)
            .ToList();
        response.Data = data
            .Select(x => new MODELCombobox
            {
                Text = x.MaDuAn + " - " + x.TenDuAn,
                Value = x.Id.ToString()
            })
            .ToList();
        // 10/12/2026: StatusCode = "CHUAKETTHUC" → bỏ dự án đã kết thúc (TrangThaiDuAnId = 6, hoặc chưa gán trạng thái mà ngừng hoạt động — như trạng thái hiệu lực màn Quản lý dự án)
        if (string.Equals(request?.StatusCode, "CHUAKETTHUC", StringComparison.OrdinalIgnoreCase))
        {
            var ketThuc = new HashSet<string>(_unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                .GetAll(x => !x.IsDeleted && (x.TrangThaiDuAnId == 6 || x.TrangThaiDuAnId == 9 || ((x.TrangThaiDuAnId == null || x.TrangThaiDuAnId < 1 || x.TrangThaiDuAnId > 9) && !x.IsActived)))
                .Select(x => x.Id.ToString()).ToList(), StringComparer.OrdinalIgnoreCase);
            response.Data = response.Data.Where(x => x.Value == null || !ketThuc.Contains(x.Value)).ToList();
        }
        return response;
    }

    /// <summary>
    /// Lấy ra các dự án được phân công hoặc do mình tạo
    /// </summary>
    /// <returns></returns>
    public BaseResponse<List<MODELCombobox>> GetAllComboBoxByCurrentUser(GetByIdRequest param)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        // Thông tin tài khoản
        var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;
        var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == Guid.Parse(currentUserId));

        if (currentUser == null)
        {

        }
        else
        {
            // Các dự án được phân công
            var duAnDuocPhanCongs = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU>()
                .GetAll(x => x.NhanSuId == currentUser.Id && !x.IsDeleted);

            var checkExitsCV = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>()
               .Find(x => param.Id.HasValue && x.Id == param.Id && !x.IsDeleted && x.IsXacNhan);
            var duanId = checkExitsCV?.DuAnId;
            if (duAnDuocPhanCongs.Any())
            {
                var duAnDuocPhanCongIds = duAnDuocPhanCongs.Select(x => x.DuAnId).ToList();

                // Lấy ra thông tin dự án
                response.Data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                    .GetAll(x => (duAnDuocPhanCongIds.Contains(x.Id) || duanId != null && x.Id == duanId || x.NguoiTao == currentUser.UserName)
                    && !x.IsDeleted && x.IsActived && x.ThoiGianKetThuc.HasValue && x.ThoiGianKetThuc.Value >= DateTime.Now)
                    .Select(x => new MODELCombobox
                    {
                        Text = x.MaDuAn + " - " + x.TenDuAn,
                        Value = x.Id.ToString().ToLower()
                    })
                    .OrderBy(x => x.Text)
                    .ToList();
            }
            else
            {
                // Lấy ra thông tin dự án
                response.Data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                    .GetAll(x => (x.NguoiTao == currentUser.UserName || duanId != null && x.Id == duanId) && !x.IsDeleted)
                    .Select(x => new MODELCombobox
                    {
                        Text = x.MaDuAn + " - " + x.TenDuAn,
                        Value = x.Id.ToString().ToLower()
                    })
                    .OrderBy(x => x.Text)
                    .ToList();
            }
        }

        return response;
    }
    #endregion
    #region Get Trang thai du an
    /// <summary>
    /// Loc bước dự án
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    public BaseResponse<List<MODELTrangThaiBuocDuAn>> GetBuoc(GetListQuanLyDuAnRequest request)
    {
        BaseResponse<List<MODELTrangThaiBuocDuAn>> response = new BaseResponse<List<MODELTrangThaiBuocDuAn>>();
        try
        {


            var parameters = new[]
           {
                new SqlParameter("@iTrangThai",
                        request!=null&&request.TrangThai!=null ? request.TrangThai : "")

            };

            var result = _unitOfWork.GetRepository<MODELTrangThaiBuocDuAn>()
                .ExcuteStoredProcedure("sp_DUAN_List_Buoc", parameters)
                .ToList();
            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    public BaseResponse<List<MODELCombobox>> GetChuDauTu(GetListQuanLyDuAnRequest request)
    {
        BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
        try
        {


            var parameters = new[]
           {
                new SqlParameter("@iTrangThai",
                        request!=null&&request.TrangThai!=null ? request.TrangThai : ""),
                new SqlParameter("@iChuDauTu",
                        request!=null&&request.ChuDauTu!=null ? request.ChuDauTu : ""),
                 new SqlParameter("@iNguoiChuTriId",
                        request!=null&&request.NguoiChuTriId!=null ? request.NguoiChuTriId : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<MODELCombobox>()
                .ExcuteStoredProcedure("sp_DUAN_List_ChuDauTu", parameters)
                .ToList();
            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    public BaseResponse<List<MODELCombobox>> GetNguoiChuTri(GetListQuanLyDuAnRequest request)
    {
        BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
        try
        {
            var parameters = new[]
           {
                new SqlParameter("@iTrangThai",
                        request!=null&&request.TrangThai!=null ? request.TrangThai : ""),
                new SqlParameter("@iChuDauTu",
                        request!=null&&request.ChuDauTu!=null ? request.ChuDauTu : ""),
                 new SqlParameter("@iNguoiChuTriId",
                        request!=null&&request.NguoiChuTriId!=null ? request.NguoiChuTriId : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<MODELCombobox>()
                .ExcuteStoredProcedure("sp_DUAN_List_NguoiChuTri", parameters)
                .ToList();
            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<GetListPagingResponse> GetListDuAnTheoBuoc(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {

            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };


            var parameters = new[]
           {
                new SqlParameter("@iGiaiDoanId",
                        request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                  new SqlParameter("@iTextSearch", request.TextSearch),
                   new SqlParameter("@iTrangThai",
                        request!=null&&request.TrangThai!=null ? request.TrangThai : ""),
                   new SqlParameter("@iChuDauTu",
                        request!=null&&request.ChuDauTu!=null ? request.ChuDauTu : ""),
                 new SqlParameter("@iNguoiChuTriId",
                        request!=null&&request.NguoiChuTriId!=null ? request.NguoiChuTriId : DBNull.Value),


                    iTotalRow
            };


            var result = _unitOfWork.GetRepository<MODELDuAn>()
             .ExcuteStoredProcedure("sp_DUAN_DuAn_Theo_Buoc", parameters)
             .ToList();
            var responseData = new GetListPagingResponse
            {

                Data = result,
                TotalRow = Convert.ToInt32(iTotalRow.Value)
            };
            response.Data = responseData;
        }
        catch (Exception e)
        {
            response.Error = true;
            response.Message = e.Message;
        }
        return response;
    }



    #endregion

    #region thong ke gio cong theo vi tri viec lam
    public BaseResponse<List<MODELGetGioCongDuAn>> GetListGioCongTheoViTriViecLam(PostGioCongDuAnRequest request)
    {
        var response = new BaseResponse<List<MODELGetGioCongDuAn>>();
        try
        {
            var parameters = new[]
            {

                new SqlParameter("@iTuNgay",
                    request.ThoiGianBatDau.HasValue ? request.ThoiGianBatDau : DBNull.Value),
                new SqlParameter("@iDenNgay",
                    request.ThoiGianKetThuc.HasValue ? request.ThoiGianKetThuc : DBNull.Value),
                new SqlParameter("@iPhongBanId",
                    request.iPhongBanId.HasValue ? request.iPhongBanId : DBNull.Value),
                new SqlParameter("@iDonViId",
                    request.iDonViId.HasValue ? request.iDonViId : DBNull.Value)

            };
            var result = _unitOfWork.GetRepository<MODELGetGioCongDuAn>().ExcuteStoredProcedure("sp_DUAN_GET_GIO_CONG_THEO_VI_TRI_VIEC_LAM", parameters)
                .ToList();
            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion


    #region GetTimelineGiaiDoan
    public BaseResponse<List<GiaiDoanTimelineDto>> GetTimelineGiaiDoan(GetByIdRequest request)
    {
        var response = new BaseResponse<List<GiaiDoanTimelineDto>>();
        try
        {
            var parameters = new[]
            {

                new SqlParameter("@iDuAnId",
                    request.Id.HasValue ? request.Id : DBNull.Value)

            };
            var result = _unitOfWork.GetRepository<GiaiDoanTimelineDto>().ExcuteStoredProcedure("sp_GiaiDoan_MocThoiGian_ByDuAn", parameters)
                .ToList();
            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    #region TheoDoiDuAn GetProjectCardDto
    private static readonly JsonSerializerOptions _jsonOptions = new()
    {
        PropertyNameCaseInsensitive = true
    };

    private static List<MemberDto> ParseMembers(string? json)
    {
        if (string.IsNullOrWhiteSpace(json)) return new List<MemberDto>();
        try
        {
            return JsonSerializer.Deserialize<List<MemberDto>>(json, _jsonOptions) ?? new List<MemberDto>();
        }
        catch
        {
            return new List<MemberDto>();
        }
    }
    public BaseResponse<List<ProjectCardDto>> GetProjectCardDto(GetAllRequest request)
    {
        var response = new BaseResponse<List<ProjectCardDto>>();
        try
        {
            var parameters = new[]
            {
                new SqlParameter("@iTextSearch", (object?)request.TextSearch ?? DBNull.Value),
                new SqlParameter("@iTrangThaiDuAnId", System.Data.SqlDbType.Int)
                {
                    Value = (object?)request.TrangThaiDuAnId ?? DBNull.Value
                }
            };

            // 1) lấy raw từ SP
            var raw = _unitOfWork
                .GetRepository<ProjectCardDtoDb>()
                .ExcuteStoredProcedure("sp_ProjectCard_GetList", parameters)
                .ToList();

            // 2) map sang DTO đúng kiểu
            var result = raw.Select(x => new ProjectCardDto
            {
                Id = x.Id,
                TrangThaiDuAnId = x.TrangThaiDuAnId,
                Name = x.Name,
                StatusText = x.StatusText,
                StatusCode = x.StatusCode,
                StartDate = x.StartDate,
                EndDate = x.EndDate,
                TaskCount = x.TaskCount,
                UserCount = x.UserCount,
                ProgressDone = x.ProgressDone,
                ProgressTotal = x.ProgressTotal,
                ProgressPercent = x.ProgressPercent,
                Members = ParseMembers(x.Members)
            }).OrderBy(m => m.Name).ThenByDescending(m => m.StartDate).ToList();

            response.Data = result;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    /// <summary>Đếm badge từng tab trạng thái — ID theo danh mục SYS_QUANLYDUAN_TRANGTHAI, không phụ thuộc tên hoặc màu.</summary>
    private static ProjectCardCountsDto DemTheDuAn(List<ProjectCardDto> list) => new ProjectCardCountsDto
    {
        all = list.Count,
        doing = list.Count(p => p.TrangThaiDuAnId == 2),
        hoso = list.Count(p => p.TrangThaiDuAnId == 1),
        baohanh = list.Count(p => p.TrangThaiDuAnId == 3),
        duytri = list.Count(p => p.TrangThaiDuAnId == 4),
        quahan = list.Count(p => p.TrangThaiDuAnId == 5),
        done = list.Count(p => p.TrangThaiDuAnId == 6),
        unknown = list.Count(p => p.TrangThaiDuAnId == 7)
    };
    public BaseResponse<ProjectCardCountsDto> GetProjectCardCounts(GetAllRequest request, ICollection<Guid>? phamVi = null)
    {
        var response = new BaseResponse<ProjectCardCountsDto>();
        try
        {
            // Lấy tất cả trạng thái theo từ khóa để đếm badge của từng tab.
            var allReq = new GetAllRequest
            {
                TextSearch = request.TextSearch,
                TrangThaiDuAnId = null
            };

            var listResp = GetProjectCardDto(allReq);

            if (listResp.Error)
            {
                response.Error = true;
                response.Message = listResp.Message;
                return response;
            }

            var list = listResp.Data ?? new List<ProjectCardDto>();
            // 10/12: chỉ đếm dự án trong phạm vi người gọi (BE controller truyền vào; null = toàn quyền, đếm hết)
            if (phamVi != null) list = list.Where(p => phamVi.Contains(p.Id)).ToList();
            response.Data = DemTheDuAn(list);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }


    public BaseResponse<BoardResponse> GetBoardTimeline(GetByIdRequest request)
    {
        var response = new BaseResponse<BoardResponse>();
        try
        {
            var parameters = new[]
            {
             new SqlParameter("@iDuAnId",
                   request.Id.HasValue ? request.Id.Value : DBNull.Value)
        };

            // 1) lấy raw từ SP (1 resultset)
            var raw = _unitOfWork
                .GetRepository<BoardRowDb>()
                .ExcuteStoredProcedure("sp_DuAn_Board_Timeline_ByDuAn_Row", parameters)
                .ToList();

            // 2) map items
            var items = raw.Select(x => new ItemDto
            {
                ItemKey = x.ItemKey,
                LoaiNguon = x.LoaiNguon,

                DuAnId = x.DuAnId,
                CongViecId = x.CongViecId,
                ChiTietId = x.ChiTietId,
                LoiId = x.LoiId,

                GiaiDoanId = x.GiaiDoanId,
                GiaiDoanSort = x.GiaiDoanSort,
                GiaiDoan = x.GiaiDoanTen,

                NhomCongViecId = x.NhomCongViecId,
                NhomSort = x.NhomSort,
                NhomCongViec = x.NhomTen,

                Name = x.Name,
                NgayThucHien = x.NgayThucHien,
                UserName = x.UserName,

                UserId = x.UserId,
                FullName = x.FullName,
                AnhDaiDien = x.AnhDaiDien,

                Priority = x.Priority,
                Weight = x.Weight,
                IsOT = x.IsOT
            })
            .OrderBy(m => m.GiaiDoanSort)
            .ThenBy(m => m.NhomSort)
            .ThenBy(m => m.NgayThucHien)
            .ToList();

            // 3) build phases (group theo GiaiDoanId)
            var phases = items
                .Where(x => x.GiaiDoanId.HasValue)
                .GroupBy(x => new { x.GiaiDoanId, x.GiaiDoanSort, x.GiaiDoan })
                .Select(g => new PhaseDto
                {
                    GiaiDoanId = g.Key.GiaiDoanId!.Value,
                    TenGoi = g.Key.GiaiDoan ?? "",
                    Sort = g.Key.GiaiDoanSort,
                    TotalItems = g.Count(),
                    MinNgay = g.Min(z => z.NgayThucHien),
                    MaxNgay = g.Max(z => z.NgayThucHien),
                })
                .OrderBy(x => x.Sort)
                .ToList();

            // 4) build groups (group theo NhomCongViecId + GiaiDoanId)
            var groups = items
                .Where(x => x.NhomCongViecId.HasValue && x.GiaiDoanId.HasValue)
                .GroupBy(x => new { x.NhomCongViecId, x.GiaiDoanId, x.NhomSort, x.NhomCongViec })
                .Select(g => new GroupDto
                {
                    NhomCongViecId = g.Key.NhomCongViecId!.Value,
                    GiaiDoanId = g.Key.GiaiDoanId!.Value,
                    TenGoi = g.Key.NhomCongViec ?? "",
                    Sort = g.Key.NhomSort,
                    TotalItems = g.Count()
                })
                .OrderBy(x => x.GiaiDoanId)
                .ThenBy(x => x.Sort)
                .ToList();


            var da = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == request.Id);


            response.Data = new BoardResponse
            {
                phases = phases,
                groups = groups,
                items = items,
                Name = "[" + da?.MaDuAn + "]" + da?.TenDuAn,
                MaDuAn = da?.MaDuAn
            };
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    #endregion


    #region GetTimelineGroupNgay

    public BaseResponse<GetListPagingResponse> GetTimelineGroupNgay(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {

            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {

                new SqlParameter("@iPageIndex", request.PageIndex),

                 new SqlParameter("@iDuAnId",
                    request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };



            var result = _unitOfWork
                .GetRepository<MODELTimelineGroupNgayDto>()
                .ExcuteStoredProcedure("sp_DUAN_Timeline_GroupNgay_ByDuAn", parameters)
                .ToList();

            var responseData = new GetListPagingResponse
            {
                PageIndex = request.PageIndex,
                Data = result,
                TotalRow = Convert.ToInt32(iTotalRow.Value)
            };
            response.Data = responseData;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    #region GetTimelineGroupNgayDetail

    public BaseResponse<GetListPagingResponse> GetTimelineGroupNgayDetail(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {

            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {

                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iCongViecId",
                    request.CongViecId.HasValue ? request.CongViecId : DBNull.Value),
                 new SqlParameter("@iNgayHoanThanh",
                    request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDuAnId",
                    request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };



            var result = _unitOfWork
                .GetRepository<MODELTimelineGroupNgayDto>()
                .ExcuteStoredProcedure("sp_DUAN_Timeline_Detail_ByDuAn_Ngay_CongViec_Paging", parameters)
                .ToList();

            var responseData = new GetListPagingResponse
            {
                PageIndex = request.PageIndex,
                Data = result,
                TotalRow = Convert.ToInt32(iTotalRow.Value)
            };
            response.Data = responseData;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion


    #region GetTimelineGroupNgayDetail lấy tất cả công việc liên quan trong năm

    public BaseResponse<List<MODELTimelineGroupNgayDto>> GetTimelineGroupNgayAllDetail(GetAllRequest request)
    {
        var response = new BaseResponse<List<MODELTimelineGroupNgayDto>>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }
            var parameters = new[]
        {
                new SqlParameter("@iUserName",userName)
            };
            var result = _unitOfWork
                .GetRepository<MODELTimelineGroupNgayDto>()
                .ExcuteStoredProcedure("sp_DUAN_Timeline_Detail_Ngay_CongViec_Paging", parameters)
                .ToList();


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion



    #region GetCongViecStatusOptionsDuAn :: Loc danh sách công việc the Du an
    //        WHEN 1 THEN N'Dự án chủ trì'
    //        WHEN 2 THEN N'Dự án có tham gia'
    //        WHEN 3 THEN N'Chưa xác định thời gian'
    //        WHEN 4 THEN N'Kết thúc'
    //        WHEN 5 THEN N'Đang bảo hành'
    //        WHEN 6 THEN N'Đang duy trì'
    //        WHEN 7 THEN N'Quá hạn'
    //        WHEN 8 THEN N'Đang thực hiện'
    public BaseResponse<List<MODELTrangThaiCongViec>> GetCongViecStatusOptionsDuAn(GetAllRequest request)
    {
        var response = new BaseResponse<List<MODELTrangThaiCongViec>>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                response.Data = new List<MODELTrangThaiCongViec>();
                return response;
            }


            var parameters = new[]
            {


                new SqlParameter("@iNguoiThucHienId",me.Id)

            };



            var result = _unitOfWork
                .GetRepository<MODELTrangThaiCongViec>()
                .ExcuteStoredProcedure("sp_DUAN_StatusOptions_GetByNguoi", parameters)
                .ToList();


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    public static void ParseDanhSachUser(MODELTimelineGroupNgayDto x)
    {
        x.DanhSachUser ??= new List<MODELUserMiniDto>();

        var json = x.DanhSachUserJson?.Trim();
        if (string.IsNullOrWhiteSpace(json))
        {
            x.DanhSachUser = new List<MODELUserMiniDto>();
            return;
        }

        try
        {
            x.DanhSachUser = JsonSerializer.Deserialize<List<MODELUserMiniDto>>(json)
                             ?? new List<MODELUserMiniDto>();
        }
        catch
        {
            x.DanhSachUser = new List<MODELUserMiniDto>();
        }
    }

    public BaseResponse<List<MODELTimelineGroupNgayDto>> GetCongViecStatusOptionsDuAnListCongViec(PostTrangThaiCongViecGetListPagingRequest request)
    {
        var response = new BaseResponse<List<MODELTimelineGroupNgayDto>>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                response.Data = new List<MODELTimelineGroupNgayDto>();
                return response;
            }

            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };
            var parameters = new[]
            {


                new SqlParameter("@iNguoiThucHienId",me.Id),
                 new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow

            };



            var result = _unitOfWork
                .GetRepository<MODELTimelineGroupNgayDto>()
                .ExcuteStoredProcedure("sp_DUAN_StatusOptions_GetByNguoi_Paging", parameters)
                .ToList();

            foreach (var item in result)
            {
                ParseDanhSachUser(item);

                // ✅ đảm bảo client luôn có json để JSON.parse()
                item.DanhSachUserJson = JsonSerializer.Serialize(item.DanhSachUser ?? new List<MODELUserMiniDto>());

                item.TenCongViec ??= string.Empty;
                item.NguoiThucHien ??= string.Empty;
                item.MaDuAn ??= string.Empty;
            }


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion


    #region GetListLapKeHoach
    public BaseResponse<GetListPagingResponse> GetListLapKeHoach(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {

                return response;
            }
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                new SqlParameter("@iTextSearch", request.TextSearch),
                 new SqlParameter("@iUserName", userName),
                new SqlParameter("@iNguoiChuTriId", request.NguoiChuTriId),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iNam", request.Nam.HasValue ? request.Nam.Value : 0),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyDuAn>().ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_GetListPagingLapKeHoach", parameters).ToList();


            var responseData = new GetListPagingResponse
            {
                PageIndex = request.PageIndex,
                Data = result,
                TotalRow = Convert.ToInt32(iTotalRow.Value)
            };
            response.Data = responseData;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;


    }


    public BaseResponse<List<MODELCombobox>> GetAllNamDuAn()
    {
        BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
        try
        {

            var result = _unitOfWork.GetRepository<MODELCombobox>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_ListNam")
                .ToList();


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<MODELCombobox>> GetAllNguoiChuTri()
    {
        BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
        try
        {

            var result = _unitOfWork.GetRepository<MODELCombobox>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_ListNguoiChuTri")
                .ToList();


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion


    #region GetLisUserThamGiaDuAn
    public BaseResponse<List<MODELCombobox>> GetLisUserThamGiaDuAn(GetByIdRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {

                return response;
            }

            var parameters = new[]
            {

                 new SqlParameter("@iUserName", userName),
                new SqlParameter("@iDuAnId", request.Id)

            };

            var result = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_GetListUserThamGiaFromDuAn", parameters).ToList();



            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;


    }
    #endregion




    #region DuAnTrackingPage
    /// <summary>
    /// GetProjectInfoAsync
    /// </summary>
    /// <param name="param"></param>
    /// <returns></returns>
    public BaseResponse<ProjectInfoVm> GetProjectInfoAsync(GetByIdRequest param)
    {

        BaseResponse<ProjectInfoVm> response = new BaseResponse<ProjectInfoVm>();
        try
        {

            var parameters = new[]
            {

                  new SqlParameter("@DuAnId",
                    param.Id.HasValue ? param.Id : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<ProjectInfoVm>()
                .ExcuteStoredProcedure("sp_DUAN_TRACKING_GetProjectInfo", parameters)
                .ToList();



            response.Data = result?.FirstOrDefault() ?? new ProjectInfoVm();


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    /// <summary>
    /// GetProjectInfoTracking
    /// </summary>
    /// <param name="param"></param>
    /// <returns></returns>
    public BaseResponse<ProjectSummaryVm> GetSummaryAsync(GetByIdRequest param)
    {

        BaseResponse<ProjectSummaryVm> response = new BaseResponse<ProjectSummaryVm>();
        try
        {


            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);

            var parameters = new[]
            {

                  new SqlParameter("@DuAnId",
                    param.Id.HasValue ? param.Id : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<ProjectSummaryVm>()
                .ExcuteStoredProcedure("sp_DUAN_TRACKING_GetSummary", parameters)
                .ToList();




            response.Data = result?.FirstOrDefault() ?? new ProjectSummaryVm();


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    /// <summary>
    /// GetChiTietHoatDongDuAn
    /// </summary>
    /// <param name="param"></param>
    /// <returns></returns>

    public BaseResponse<List<ProjectStageVm>> GetStageKpisAsync(GetByIdRequest param)
    {

        BaseResponse<List<ProjectStageVm>> response = new BaseResponse<List<ProjectStageVm>>();
        try
        {


            var parameters = new[]
            {

                  new SqlParameter("@DuAnId",
                    param.Id.HasValue ? param.Id : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<ProjectStageVm>()
                .ExcuteStoredProcedure("sp_DUAN_TRACKING_GetStageKpi", parameters)
                .ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }



    /// <summary>
    /// GetTaskListAsync
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    public BaseResponse<GetListPagingResponse> GetTaskListAsync(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };
            var parameters = new[]
           {

                new SqlParameter("@DuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@GiaiDoanId", request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@TrangThaiId", request.TrangThaiId),
                new SqlParameter("@NguoiThucHienId", request.NguoiThucHienId.HasValue ? request.NguoiThucHienId : DBNull.Value),
                new SqlParameter("@OnlyTreHan", request.OnlyTreHan),
                new SqlParameter("@TextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow

            };

            var result = _unitOfWork.GetRepository<ProjectTaskVm>()
             .ExcuteStoredProcedure("sp_DUAN_TRACKING_GetTaskList", parameters)
             .ToList();


            var responseData = new GetListPagingResponse
            {
                PageIndex = request.PageIndex,
                Data = result,
                TotalRow = Convert.ToInt32(iTotalRow.Value)
            };
            response.Data = responseData;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }


    /// <summary>
    /// GetTaskDetailsAsync
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    public BaseResponse<List<ProjectTaskDetailVm>> GetTaskDetailsAsync(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<List<ProjectTaskDetailVm>>();
        try
        {

            var parameters = new[]
           {

                new SqlParameter("@DuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@CongViecId", request.CongViecId.HasValue ? request.CongViecId : DBNull.Value)
            };

            var result = _unitOfWork.GetRepository<ProjectTaskDetailVm>()
             .ExcuteStoredProcedure("sp_DUAN_TRACKING_GetTaskDetail", parameters)
             .ToList();


            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }


    public BaseResponse<DuAnTrackingDashboardVm> GetDashboardAsync(GetByIdRequest request)
    {
        var response = new BaseResponse<DuAnTrackingDashboardVm>();
        try
        {

            var projectTask = GetProjectInfoAsync(request);
            var summaryTask = GetSummaryAsync(request);
            var stagesTask = GetStageKpisAsync(request);
            var tasksTask = GetTaskListAsync(new GetListQuanLyDuAnRequest
            {
                DuAnId = request.Id
            });

            var taskList = new List<ProjectTaskVm>();

            if (tasksTask.Data != null && tasksTask.Data.Data != null)
            {
                if (tasksTask.Data.Data is List<ProjectTaskVm> typedList)
                {
                    taskList = typedList;
                }
                else
                {
                    taskList = Newtonsoft.Json.JsonConvert.DeserializeObject<List<ProjectTaskVm>>(
                        Newtonsoft.Json.JsonConvert.SerializeObject(tasksTask.Data.Data)
                    ) ?? new List<ProjectTaskVm>();
                }
            }

            var result = new DuAnTrackingDashboardVm
            {
                Project = projectTask.Data ?? new ProjectInfoVm(),
                Summary = summaryTask.Data ?? new ProjectSummaryVm(),
                Stages = stagesTask.Data ?? new List<ProjectStageVm>(),
                Tasks = taskList
            };

            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }



    public BaseResponse<ProjectAnalyticsDashboardVm> GetAnalyticsDashboardAsync(GetByIdRequest param)
    {
        var response = new BaseResponse<ProjectAnalyticsDashboardVm>();

        try
        {
            var parameters = new[]
            {
            new SqlParameter("@DuAnId", param.Id)
        };

            var result = new ProjectAnalyticsDashboardVm
            {
                Project = sp_DUAN_ANALYTICS_GetProject(param).Data,

                Summary = sp_DUAN_ANALYTICS_GetSummary(param).Data,

                EmployeeWorkloads = sp_DUAN_ANALYTICS_GetEmployeeWorkloads(param).Data,

                StatusCounts = sp_DUAN_ANALYTICS_GetStatusCounts(param).Data,

                StageAnalytics = sp_DUAN_ANALYTICS_GetStageAnalytics(param).Data,


                TopHeavyTasks = sp_DUAN_ANALYTICS_GetTopHeavyTasks(param).Data,


                DepartmentWorkloads = sp_DUAN_ANALYTICS_GetDepartmentWorkloads(param).Data,


                DeadlineStats = sp_DUAN_ANALYTICS_GetDeadlineStats(param).Data

            };

            response.Data = result;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }



    public BaseResponse<ProjectInfoVm> sp_DUAN_ANALYTICS_GetProject(GetByIdRequest param)
    {

        BaseResponse<ProjectInfoVm> response = new BaseResponse<ProjectInfoVm>();
        try
        {


            var parameters = new[]
            {

                  new SqlParameter("@DuAnId",
                    param.Id.HasValue ? param.Id : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<ProjectInfoVm>()
                .ExcuteStoredProcedure("sp_DUAN_ANALYTICS_GetProject", parameters)
                 .FirstOrDefault() ?? new ProjectInfoVm();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<ProjectSummaryVm> sp_DUAN_ANALYTICS_GetSummary(GetByIdRequest param)
    {

        BaseResponse<ProjectSummaryVm> response = new BaseResponse<ProjectSummaryVm>();
        try
        {


            var parameters = new[]
            {

                  new SqlParameter("@DuAnId",
                    param.Id.HasValue ? param.Id : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<ProjectSummaryVm>()
                .ExcuteStoredProcedure("sp_DUAN_ANALYTICS_GetSummary", parameters)
                 .FirstOrDefault() ?? new ProjectSummaryVm();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<EmployeeWorkloadVm>> sp_DUAN_ANALYTICS_GetEmployeeWorkloads(GetByIdRequest param)
    {

        BaseResponse<List<EmployeeWorkloadVm>> response = new BaseResponse<List<EmployeeWorkloadVm>>();
        try
        {


            var parameters = new[]
            {

                  new SqlParameter("@DuAnId",
                    param.Id.HasValue ? param.Id : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<EmployeeWorkloadVm>()
                .ExcuteStoredProcedure("sp_DUAN_ANALYTICS_GetEmployeeWorkloads", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<StatusCountVm>> sp_DUAN_ANALYTICS_GetStatusCounts(GetByIdRequest param)
    {

        BaseResponse<List<StatusCountVm>> response = new BaseResponse<List<StatusCountVm>>();
        try
        {


            var parameters = new[]
            {

                  new SqlParameter("@DuAnId",
                    param.Id.HasValue ? param.Id : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<StatusCountVm>()
                .ExcuteStoredProcedure("sp_DUAN_ANALYTICS_GetStatusCounts", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<ProjectStageAnalyticsVm>> sp_DUAN_ANALYTICS_GetStageAnalytics(GetByIdRequest param)
    {

        BaseResponse<List<ProjectStageAnalyticsVm>> response = new BaseResponse<List<ProjectStageAnalyticsVm>>();
        try
        {


            var parameters = new[]
            {

                  new SqlParameter("@DuAnId",
                    param.Id.HasValue ? param.Id : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<ProjectStageAnalyticsVm>()
                .ExcuteStoredProcedure("sp_DUAN_ANALYTICS_GetStageAnalytics", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }


    public BaseResponse<List<ProjectTaskVolumeVm>> sp_DUAN_ANALYTICS_GetTopHeavyTasks(GetByIdRequest param)
    {

        BaseResponse<List<ProjectTaskVolumeVm>> response = new BaseResponse<List<ProjectTaskVolumeVm>>();
        try
        {


            var parameters = new[]
            {

                  new SqlParameter("@DuAnId",
                    param.Id.HasValue ? param.Id : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<ProjectTaskVolumeVm>()
                .ExcuteStoredProcedure("sp_DUAN_ANALYTICS_GetTopHeavyTasks", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<DepartmentWorkloadVm>> sp_DUAN_ANALYTICS_GetDepartmentWorkloads(GetByIdRequest param)
    {

        BaseResponse<List<DepartmentWorkloadVm>> response = new BaseResponse<List<DepartmentWorkloadVm>>();
        try
        {


            var parameters = new[]
            {

                  new SqlParameter("@DuAnId",
                    param.Id.HasValue ? param.Id : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<DepartmentWorkloadVm>()
                .ExcuteStoredProcedure("sp_DUAN_ANALYTICS_GetDepartmentWorkloads", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<DeadlineStatsVm>> sp_DUAN_ANALYTICS_GetDeadlineStats(GetByIdRequest param)
    {

        BaseResponse<List<DeadlineStatsVm>> response = new BaseResponse<List<DeadlineStatsVm>>();
        try
        {


            var parameters = new[]
            {

                  new SqlParameter("@DuAnId",
                    param.Id.HasValue ? param.Id : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<DeadlineStatsVm>()
                .ExcuteStoredProcedure("sp_DUAN_ANALYTICS_GetDeadlineStats", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion


    #region Dashboard du an
    public BaseResponse<CompanyDashboardOverviewVm> GetOverviewAsync(DateTime? tuNgay, DateTime? denNgay)
    {

        BaseResponse<CompanyDashboardOverviewVm> response = new BaseResponse<CompanyDashboardOverviewVm>();
        try
        {


            var parameters = new[]
            {

                   new SqlParameter("@TuNgay", (object?)tuNgay ?? DBNull.Value),
                new SqlParameter("@DenNgay", (object?)denNgay ?? DBNull.Value),
            };
            var result = _unitOfWork.GetRepository<CompanyDashboardOverviewVm>()
              .ExcuteStoredProcedure("sp_DUAN_EXEC_Overview", parameters)
               .FirstOrDefault() ?? new CompanyDashboardOverviewVm();

            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<CompanyDashboardProjectVm>> GetProjectsAsync(DateTime? tuNgay, DateTime? denNgay, int top = 20)
    {

        BaseResponse<List<CompanyDashboardProjectVm>> response = new BaseResponse<List<CompanyDashboardProjectVm>>();
        try
        {


            var parameters = new[]
            {

                   new SqlParameter("@TuNgay", (object?)tuNgay ?? DBNull.Value),
                new SqlParameter("@DenNgay", (object?)denNgay ?? DBNull.Value),
                new SqlParameter("@Top",top),
            };
            var result = _unitOfWork.GetRepository<CompanyDashboardProjectVm>()
              .ExcuteStoredProcedure("sp_DUAN_EXEC_ProjectList", parameters).ToList();

            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<CompanyDashboardStageVm>> GetStagesAsync(DateTime? tuNgay, DateTime? denNgay)
    {

        BaseResponse<List<CompanyDashboardStageVm>> response = new BaseResponse<List<CompanyDashboardStageVm>>();
        try
        {


            var parameters = new[]
            {

                   new SqlParameter("@TuNgay", (object?)tuNgay ?? DBNull.Value),
                new SqlParameter("@DenNgay", (object?)denNgay ?? DBNull.Value)

            };
            var result = _unitOfWork.GetRepository<CompanyDashboardStageVm>()
              .ExcuteStoredProcedure("sp_DUAN_EXEC_StageList", parameters).ToList();

            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<CompanyDashboardMemberVm>> GetMembersAsync(DateTime? tuNgay, DateTime? denNgay, int top = 50)
    {

        BaseResponse<List<CompanyDashboardMemberVm>> response = new BaseResponse<List<CompanyDashboardMemberVm>>();
        try
        {
            var parameters = new[]
            {
                new SqlParameter("@TuNgay", (object?)tuNgay ?? DBNull.Value),
                new SqlParameter("@DenNgay", (object?)denNgay ?? DBNull.Value),
                new SqlParameter("@Top",top),
            };
            var result = _unitOfWork.GetRepository<CompanyDashboardMemberVm>()
              .ExcuteStoredProcedure("sp_DUAN_EXEC_MemberList", parameters).ToList();

            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<CompanyDashboardRiskVm>> GetRisksAsync(int top = 20)
    {

        BaseResponse<List<CompanyDashboardRiskVm>> response = new BaseResponse<List<CompanyDashboardRiskVm>>();
        try
        {
            var parameters = new[]
            {

                new SqlParameter("@Top",top),
            };
            var result = _unitOfWork.GetRepository<CompanyDashboardRiskVm>()
              .ExcuteStoredProcedure("sp_DUAN_EXEC_RiskList", parameters).ToList();

            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }


    public BaseResponse<List<CompanyDashboardTrendVm>> GetTrendsAsync(DateTime? tuNgay, DateTime? denNgay)
    {

        BaseResponse<List<CompanyDashboardTrendVm>> response = new BaseResponse<List<CompanyDashboardTrendVm>>();
        try
        {


            var parameters = new[]
            {

                   new SqlParameter("@TuNgay", (object?)tuNgay ?? DBNull.Value),
                new SqlParameter("@DenNgay", (object?)denNgay ?? DBNull.Value)

            };
            var result = _unitOfWork.GetRepository<CompanyDashboardTrendVm>()
              .ExcuteStoredProcedure("sp_DUAN_EXEC_TrendList", parameters).ToList();

            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    #region InsertAddNew
    public BaseResponse<bool> InsertAddNew(PostQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<bool>();
        response.Data = false;
        try
        {
            KiemTraDuAn(request, null);
            var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYDUAN>(request);
            add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgayTao = DateTime.Now;
            add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgaySua = DateTime.Now;
            add.IsActived = true;
            add.IsDeleted = false;

            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Add(add);

            GanChuDauTu(add, request.ChuDauTuId, request.ChuDauTu);

            _unitOfWork.Commit();
            response.Data = true;
            // Dự án đã lưu xong mới thêm quy trình; không thêm được thì dự án vẫn giữ, áp dụng lại ở màn hình quy trình
            if (request.ApDungQuyTrinh)
            {
                var ap = ApDungQuyTrinh(new ApDungQuyTrinhRequest { DuAnIds = new List<Guid> { add.Id }, ChiaNgay = true });
                if (ap.Error) response.Message = ap.Message;
            }
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion
    #region Bo sung
    private string CurrentUser =>
        _contextAccessor.HttpContext?.User?.Identity?.Name ?? "";

    private bool IsCeo =>
        string.Equals(CurrentUser, "ceo", StringComparison.OrdinalIgnoreCase);



    private static string ExpectedPasswordHash => MODELS.COMMON.SysRuntime.Signature;

    private const int Pbkdf2Iterations = 150000;
    private const int EncryptionKeySize = 32;
    private const int SaltSize = 32;
    private const int NonceSize = 12;
    private const int TagSize = 16;

    /// <summary>
    /// Mã hóa một đối tượng thành CipherText, Salt, Nonce và Tag.
    /// Chỉ chấp nhận mật khẩu có hash đúng với ExpectedPasswordHash.
    /// </summary>
    public static (
        byte[] v1,
        byte[] v2,
        byte[] v3,
        byte[] v4
    ) Pack(
        object data,
        string keyText)
    {
        if (data == null)
        {
            throw new ArgumentNullException(nameof(data));
        }

        ValidatePassword(keyText);

        byte[]? plainBytes = null;
        byte[]? encryptionKey = null;

        try
        {
            var json = JsonSerializer.Serialize(data);
            plainBytes = Encoding.UTF8.GetBytes(json);

            // v1: CipherText
            var v1 = new byte[plainBytes.Length];

            // v2: Salt ngẫu nhiên dùng để sinh khóa AES
            var v2 = RandomNumberGenerator.GetBytes(SaltSize);

            // v3: Nonce của AES-GCM
            var v3 = RandomNumberGenerator.GetBytes(NonceSize);

            // v4: Authentication Tag
            var v4 = new byte[TagSize];

            encryptionKey = DeriveEncryptionKey(
                keyText,
                v2
            );

            using var aes = new AesGcm(
                encryptionKey,
                TagSize
            );

            aes.Encrypt(
                nonce: v3,
                plaintext: plainBytes,
                ciphertext: v1,
                tag: v4
            );

            return (
                v1,
                v2,
                v3,
                v4
            );
        }
        finally
        {
            if (encryptionKey != null)
            {
                CryptographicOperations.ZeroMemory(
                    encryptionKey
                );
            }

            if (plainBytes != null)
            {
                CryptographicOperations.ZeroMemory(
                    plainBytes
                );
            }
        }
    }

    /// <summary>
    /// Giải mã dữ liệu từ CipherText, Salt, Nonce và Tag.
    /// Chỉ chấp nhận mật khẩu có hash đúng với ExpectedPasswordHash.
    /// </summary>
    public static T Unpack<T>(
        byte[] v1,
        byte[] v2,
        byte[] v3,
        byte[] v4,
        string keyText)
    {
        ValidateEncryptedData(
            v1,
            v2,
            v3,
            v4
        );

        ValidatePassword(keyText);

        var plainBytes = new byte[v1.Length];
        byte[]? encryptionKey = null;

        try
        {
            encryptionKey = DeriveEncryptionKey(
                keyText,
                v2
            );

            using var aes = new AesGcm(
                encryptionKey,
                TagSize
            );

            aes.Decrypt(
                nonce: v3,
                ciphertext: v1,
                tag: v4,
                plaintext: plainBytes
            );

            var json = Encoding.UTF8.GetString(
                plainBytes
            );

            var result = JsonSerializer.Deserialize<T>(
                json
            );

            if (result == null)
            {
                throw new InvalidOperationException(
                    "Không thể chuyển dữ liệu giải mã về kiểu yêu cầu."
                );
            }

            return result;
        }
        catch (AuthenticationTagMismatchException ex)
        {
            throw new CryptographicException(
                "Mật khẩu không đúng hoặc dữ liệu mã hóa đã bị thay đổi.",
                ex
            );
        }
        catch (JsonException ex)
        {
            throw new InvalidOperationException(
                "Dữ liệu sau khi giải mã không đúng định dạng JSON.",
                ex
            );
        }
        finally
        {
            if (encryptionKey != null)
            {
                CryptographicOperations.ZeroMemory(
                    encryptionKey
                );
            }

            CryptographicOperations.ZeroMemory(
                plainBytes
            );
        }
    }

    /// <summary>
    /// Kiểm tra mật khẩu người dùng nhập.
    /// Mật khẩu chỉ hợp lệ khi EncodePassword trả về đúng hash đã lưu.
    /// </summary>
    private static void ValidatePassword(
        string keyText)
    {
        if (string.IsNullOrWhiteSpace(keyText))
        {
            throw new ArgumentException(
                "Mật khẩu không được để trống.",
                nameof(keyText)
            );
        }

        string actualPasswordHash;

        try
        {
            actualPasswordHash =
                Encrypt_Decrypt.EncodePassword(
                    keyText,
                    "KV5vTZrqPYzAfEDDgi3qJQ=="
                );
        }
        catch (Exception ex)
        {
            throw new CryptographicException(
                "Không thể kiểm tra mật khẩu.",
                ex
            );
        }

        if (!FixedTimeEquals(
                actualPasswordHash,
                ExpectedPasswordHash))
        {
            throw new CryptographicException(
                "Mật khẩu không chính xác."
            );
        }
    }

    /// <summary>
    /// Sinh khóa AES 256-bit từ mật khẩu và Salt riêng của từng dữ liệu.
    /// </summary>
    private static byte[] DeriveEncryptionKey(
        string keyText,
        byte[] salt)
    {
        return Rfc2898DeriveBytes.Pbkdf2(
            password: keyText,
            salt: salt,
            iterations: Pbkdf2Iterations,
            hashAlgorithm:
                HashAlgorithmName.SHA256,
            outputLength: EncryptionKeySize
        );
    }

    /// <summary>
    /// Kiểm tra cấu trúc dữ liệu mã hóa.
    /// </summary>
    private static void ValidateEncryptedData(
        byte[] v1,
        byte[] v2,
        byte[] v3,
        byte[] v4)
    {
        if (v1 == null || v1.Length == 0)
        {
            throw new ArgumentException(
                "Dữ liệu mã hóa v1 không hợp lệ.",
                nameof(v1)
            );
        }

        if (v2 == null || v2.Length != SaltSize)
        {
            throw new ArgumentException(
                $"Salt v2 phải có độ dài {SaltSize} byte.",
                nameof(v2)
            );
        }

        if (v3 == null || v3.Length != NonceSize)
        {
            throw new ArgumentException(
                $"Nonce v3 phải có độ dài {NonceSize} byte.",
                nameof(v3)
            );
        }

        if (v4 == null || v4.Length != TagSize)
        {
            throw new ArgumentException(
                $"Authentication tag v4 phải có độ dài {TagSize} byte.",
                nameof(v4)
            );
        }
    }

    /// <summary>
    /// So sánh hai chuỗi hash theo thời gian cố định.
    /// </summary>
    private static bool FixedTimeEquals(
        string value1,
        string value2)
    {
        if (string.IsNullOrEmpty(value1) ||
            string.IsNullOrEmpty(value2))
        {
            return false;
        }

        byte[]? bytes1 = null;
        byte[]? bytes2 = null;

        try
        {
            bytes1 = Convert.FromBase64String(
                value1
            );

            bytes2 = Convert.FromBase64String(
                value2
            );

            return bytes1.Length == bytes2.Length &&
                   CryptographicOperations.FixedTimeEquals(
                       bytes1,
                       bytes2
                   );
        }
        catch (FormatException)
        {
            return false;
        }
        finally
        {
            if (bytes1 != null)
            {
                CryptographicOperations.ZeroMemory(
                    bytes1
                );
            }

            if (bytes2 != null)
            {
                CryptographicOperations.ZeroMemory(
                    bytes2
                );
            }
        }
    }


    private void NormalizeProjectExtraRows(
    List<ProjectExtraRowModel> rows,
    bool isSaving)
    {
        if (rows == null)
        {
            return;
        }

        foreach (var row in rows)
        {
            if (row.RowId == Guid.Empty)
            {
                row.RowId = Guid.NewGuid();
            }

            row.NoiDung = row.NoiDung?.Trim();
            row.GhiChu = row.GhiChu?.Trim();

            if (isSaving &&
                string.IsNullOrWhiteSpace(row.NoiDung))
            {
                throw new ArgumentException(
                    "Nội dung khoản chi không được để trống."
                );
            }

            if (row.TongHanMuc < 0)
            {
                if (isSaving)
                {
                    throw new ArgumentException(
                        $"Tổng hạn mức của nội dung \"{row.NoiDung}\" không được nhỏ hơn 0."
                    );
                }

                row.TongHanMuc = 0;
            }

            row.CacLanChi ??=
                new List<ProjectExtraPaymentModel>();

            foreach (var payment in row.CacLanChi)
            {
                if (payment.PaymentId == Guid.Empty)
                {
                    payment.PaymentId = Guid.NewGuid();
                }

                if (payment.NgayChi == default)
                {
                    payment.NgayChi = DateTime.Now;
                }

                payment.NoiDungChi =
                    payment.NoiDungChi?.Trim();

                payment.NguoiNhan =
                    payment.NguoiNhan?.Trim();

                payment.GhiChu =
                    payment.GhiChu?.Trim();

                if (isSaving &&
                    string.IsNullOrWhiteSpace(
                        payment.NoiDungChi))
                {
                    throw new ArgumentException(
                        $"Có lần chi chưa nhập nội dung trong mục \"{row.NoiDung}\"."
                    );
                }

                if (payment.SoTien < 0)
                {
                    if (isSaving)
                    {
                        throw new ArgumentException(
                            $"Số tiền của lần chi trong mục \"{row.NoiDung}\" không được nhỏ hơn 0."
                        );
                    }

                    payment.SoTien = 0;
                }

                if (isSaving)
                {
                    payment.NgayTao ??=
                        DateTime.Now;

                    if (string.IsNullOrWhiteSpace(
                        payment.NguoiTao))
                    {
                        payment.NguoiTao =
                            CurrentUser;
                    }
                }
            }

            // Đã chi = tổng tất cả các lần chi.
            row.DaChi =
                row.CacLanChi.Sum(x => x.SoTien);

            // Còn lại = Tổng hạn mức - Đã chi.
            row.ConLai =
                row.TongHanMuc -
                row.DaChi;

            /*
             * Khi mở dữ liệu:
             * vẫn cho phép trả về số âm để nhận biết dữ liệu cũ bị vượt.
             *
             * Khi lưu:
             * bắt buộc tổng hạn mức phải >= đã chi.
             */
            if (isSaving && row.ConLai < 0)
            {
                throw new ArgumentException(
                    $"Nội dung \"{row.NoiDung}\" đã chi vượt tổng hạn mức " +
                    $"{Math.Abs(row.ConLai):N0} đồng."
                );
            }
        }
    }

    public BaseResponse<List<ProjectExtraRowModel>> GetExt(
    ProjectExtraOpenRequest request)
    {
        var response =
            new BaseResponse<List<ProjectExtraRowModel>>
            {
                Data = new List<ProjectExtraRowModel>()
            };

        try
        {
            if (!IsCeo)
            {
                response.Error = true;
                response.Message = "Không có dữ liệu.";
                return response;
            }

            if (request == null ||
                request.DuAnId == Guid.Empty)
            {
                response.Error = true;
                response.Message =
                    "Thiếu thông tin dự án.";

                return response;
            }

            var key =
                request.Key?.Trim();

            if (string.IsNullOrWhiteSpace(key))
            {
                response.Error = true;
                response.Message =
                    "Vui lòng nhập mã xác thực.";

                return response;
            }

            var entity = _unitOfWork
                .GetRepository<DUAN_QUANLYDUAN_EXT>()
                .Find(x =>
                    x.DuAnId == request.DuAnId &&
                    !x.IsDeleted
                );

            if (entity == null)
            {
                // Vẫn kiểm tra mật khẩu kể cả chưa có dữ liệu.
                ValidatePassword(key);

                response.Data =
                    new List<ProjectExtraRowModel>();

                return response;
            }

            var rows =
                Unpack<List<ProjectExtraRowModel>>(
                    entity.Ext1,
                    entity.Ext2,
                    entity.Ext3,
                    entity.Ext4,
                    key
                ) ?? new List<ProjectExtraRowModel>();

            /*
             * Chỉ chuẩn hóa và tính lại.
             * Không chặn dữ liệu cũ vượt hạn mức khi mở.
             */
            NormalizeProjectExtraRows(
                rows,
                isSaving: false
            );

            response.Data = rows;
            response.Message =
                "Mở dữ liệu thành công.";
        }
        catch (CryptographicException)
        {
            response.Error = true;
            response.Message =
                "Mã xác thực không đúng hoặc dữ liệu đã bị thay đổi.";
        }
        catch (JsonException)
        {
            response.Error = true;
            response.Message =
                "Dữ liệu bảo mật không đúng định dạng.";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    public BaseResponse<bool> SaveExt(
     ProjectExtraSaveRequest request)
    {
        var response =
            new BaseResponse<bool>();

        try
        {
            if (!IsCeo)
            {
                response.Error = true;
                response.Message =
                    "Không có quyền thực hiện.";

                return response;
            }

            if (request == null ||
                request.DuAnId == Guid.Empty)
            {
                response.Error = true;
                response.Message =
                    "Thiếu thông tin dự án.";

                return response;
            }

            var key =
                request.Key?.Trim();

            if (string.IsNullOrWhiteSpace(key))
            {
                response.Error = true;
                response.Message =
                    "Vui lòng nhập mã xác thực.";

                return response;
            }

            request.Rows ??=
                new List<ProjectExtraRowModel>();

            /*
             * Tính lại phía server:
             *
             * DaChi = tổng các lần chi.
             * ConLai = TongHanMuc - DaChi.
             *
             * Đồng thời chặn:
             * - Nội dung trống.
             * - Số tiền âm.
             * - Chi vượt hạn mức.
             */
            NormalizeProjectExtraRows(
                request.Rows,
                isSaving: true
            );

            var encryptedData = Pack(
                request.Rows,
                key
            );

            var repo = _unitOfWork
                .GetRepository<DUAN_QUANLYDUAN_EXT>();

            var entity = repo.Find(x =>
                x.DuAnId == request.DuAnId &&
                !x.IsDeleted
            );

            var isNew = entity == null;

            if (isNew)
            {
                entity = new DUAN_QUANLYDUAN_EXT
                {
                    Id = Guid.NewGuid(),
                    DuAnId = request.DuAnId,

                    NgayTao = DateTime.Now,
                    NguoiTao = CurrentUser,

                    IsDeleted = false
                };
            }

            entity.TieuDe =
                string.IsNullOrWhiteSpace(
                    request.TieuDe)
                    ? "Báo cáo chi dự án"
                    : request.TieuDe.Trim();

            entity.Ext1 = encryptedData.v1;
            entity.Ext2 = encryptedData.v2;
            entity.Ext3 = encryptedData.v3;
            entity.Ext4 = encryptedData.v4;

            entity.NgaySua = DateTime.Now;
            entity.NguoiSua = CurrentUser;
            entity.IsDeleted = false;

            if (isNew)
            {
                repo.Add(entity);
            }
            else
            {
                /*
                 * Giữ dòng này nếu repository không tự tracking.
                 * Nếu Find() trả entity đã được EF tracking thì Update vẫn an toàn.
                 */
                repo.Update(entity);
            }

            _unitOfWork.Commit();

            response.Data = true;
            response.Message =
                "Đã lưu báo cáo chi dự án.";
        }
        catch (ArgumentException ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        catch (CryptographicException)
        {
            response.Error = true;
            response.Message =
                "Mã xác thực không đúng hoặc không thể mã hóa dữ liệu.";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<bool> DeleteExt(ProjectExtraOpenRequest request)
    {
        var response = new BaseResponse<bool>();

        try
        {
            if (!IsCeo)
            {
                response.Error = true;
                response.Message = "Không có quyền thực hiện.";
                return response;
            }

            if (request.DuAnId == Guid.Empty)
            {
                response.Error = true;
                response.Message = "Thiếu thông tin dự án.";
                return response;
            }

            var repo = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_EXT>();

            var entity = repo.Find(x =>
                x.DuAnId == request.DuAnId &&
                !x.IsDeleted
            );

            if (entity == null)
            {
                response.Data = true;
                response.Message = "Không có dữ liệu cần xoá.";
                return response;
            }

            entity.IsDeleted = true;
            entity.NgaySua = DateTime.Now;
            entity.NguoiSua = CurrentUser;

            repo.Update(entity);
            _unitOfWork.Commit();

            response.Data = true;
            response.Message = "Đã xoá thông tin.";



        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    private bool IsValidProjectExtraKey(string key)
    {
        if (string.IsNullOrWhiteSpace(key))
        {
            return false;
        }

        var passwordEncoded =
            Encrypt_Decrypt.EncodePassword(
                key.Trim(),
               "KV5vTZrqPYzAfEDDgi3qJQ=="
            );

        return string.Equals(
            passwordEncoded,
            MODELS.COMMON.SysRuntime.Signature,
            StringComparison.Ordinal
        );
    }

    public BaseResponse<bool> VerifyProjectExtraKey(ProjectExtraVerifyRequest request)
    {
        var response = new BaseResponse<bool>();

        try
        {
            if (!IsCeo)
            {
                response.Error = true;
                response.Message = "Không có quyền thực hiện.";
                return response;
            }

            if (request == null ||
                string.IsNullOrWhiteSpace(request.Key))
            {
                response.Error = true;
                response.Message = "Vui lòng nhập mật khẩu xác thực.";
                return response;
            }

            if (!IsValidProjectExtraKey(request.Key))
            {
                response.Error = true;
                response.Message = "Mật khẩu xác thực không chính xác.";
                return response;
            }

            response.Data = true;
            response.Message = "Xác thực thành công.";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion


    #region dashboard
    public BaseResponse<List<MODELProjectWorkforceDashboard>> GetDashboardNhanSu(GetProjectWorkforceDashboardRequest request)
    {
        var response = new BaseResponse<List<MODELProjectWorkforceDashboard>>();
        try
        {
            var parameters = new[]
            {
            new SqlParameter("@iCurrentUserId", request.CurrentUserId),
            new SqlParameter("@iDuAnId", (object?)request.DuAnId ?? DBNull.Value),
            new SqlParameter("@iNhanSuId", (object?)request.NhanSuId ?? DBNull.Value),
            new SqlParameter("@iLoaiDuAnId", request.LoaiDuAnId > 0 ? request.LoaiDuAnId : DBNull.Value),
            new SqlParameter("@iGiaiDoanId", (object?)request.GiaiDoanId ?? DBNull.Value),
            new SqlParameter("@iChuDauTuId", (object?)request.ChuDauTuId ?? DBNull.Value),
            new SqlParameter("@iNguoiChuTriId", (object?)request.NguoiChuTriId ?? DBNull.Value),
            new SqlParameter("@iTinhThanhId", (object?)request.TinhThanhId ?? DBNull.Value),
            new SqlParameter("@iTuNgay", (object?)request.TuNgay ?? DBNull.Value),
            new SqlParameter("@iDenNgay", (object?)request.DenNgay ?? DBNull.Value),
            new SqlParameter("@iTextSearch", (object?)request.TextSearch ?? DBNull.Value),
            new SqlParameter("@iTrangThaiId", request.TrangThaiId ?? 0)
        };

            response.Data = _unitOfWork
                .GetRepository<MODELProjectWorkforceDashboard>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_GetDashboardNhanSu", parameters)
                .ToList();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }
    #endregion

    private List<PostChiPhiThucHienRequest> GetListChiPhiThucHien(Guid duAnId)
    {
        var result = _unitOfWork.GetRepository<PostChiPhiThucHienRequest>().ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_CHIPHITHUCHIEN_GetListByDuAnId", new[]
        {
            new SqlParameter("@iDuAnId", duAnId)
        }).Select(x =>
        {
            x.ClientGiaiDoan = new MODELCombobox()
            {
                Value = x.GiaiDoanId.ToString(),
                Text = x.GiaiDoan
            };
            x.ClientCongViecTrongGiaiDoan = new MODELCombobox()
            {
                Value = x.CongViecTrongGiaiDoanId.ToString(),
                Text = x.CongViecTrongGiaiDoan
            };
            return x;
        }).ToList();
        return result;
    }

    #region Quy trình dự án – dùng chung cho mọi loại hợp đồng, giai đoạn và đầu việc nhiều cấp, nằm trên công việc sẵn có
    private const int VIEC_MOI = 1, VIEC_DAGIAO = 2, VIEC_XONG = 6, CAP_TOI_DA = 5;
    private const string CHUA_XEP = "Chưa xếp giai đoạn";
    private static readonly System.Text.RegularExpressions.Regex DongQuyTrinh = new(@"<p data-qt=""(mota|dauvao|donvi|tt)""[^>]*>(.*?)</p>", System.Text.RegularExpressions.RegexOptions.Singleline);
    private static readonly System.Text.RegularExpressions.Regex ViTriQuyTrinh = new(@"data-tt=""(\d+)\.(\d+)""");

    #region Quy trình chung theo loại hợp đồng
    // Mỗi dòng: "# Giai đoạn", "Đầu việc | mô tả | hồ sơ đầu vào", "+ Việc con | mô tả | hồ sơ đầu vào"
    private const string QT_MO_DAU = """
# Tiếp nhận và khởi động
Tiếp nhận hợp đồng, hồ sơ dự án | Đọc hợp đồng, phụ lục; ghi lại phạm vi, sản phẩm, mốc thời gian, điều kiện thanh toán | Hợp đồng, phụ lục, hồ sơ trúng thầu hoặc báo giá được chấp thuận
Lập phương án tài chính, kế hoạch chi phí | Xác định doanh thu cơ sở, ngân sách từng nhóm theo quy chế trước khi cam kết chi | Hợp đồng, quy chế tài chính
Lập kế hoạch thực hiện, phân công | Chốt tiến độ, người phụ trách, nguồn lực thuê ngoài nếu có | Hợp đồng, danh sách nhân sự
+ Lập tiến độ chi tiết theo mốc hợp đồng
+ Phân công người phụ trách từng đầu việc
Họp khởi động với chủ đầu tư | Thống nhất đầu mối, cách trao đổi, lịch báo cáo; lập biên bản | Kế hoạch thực hiện, danh sách đầu mối hai bên
""";
    private const string QT_KET = """
# Nghiệm thu và bàn giao
Chuẩn bị hồ sơ nghiệm thu | Soát đủ sản phẩm, tài liệu theo hợp đồng | Hợp đồng, sản phẩm đã hoàn thành
+ Biên bản nghiệm thu
+ Biên bản bàn giao sản phẩm, tài liệu
Nghiệm thu với chủ đầu tư | Trình bày, tiếp thu ý kiến, ký biên bản | Hồ sơ nghiệm thu
Bàn giao sản phẩm, tài liệu | Bàn giao đủ số lượng bản giấy, bản điện tử | Biên bản bàn giao
# Thanh toán và kết thúc
Lập hồ sơ thanh toán, xuất hóa đơn | Theo từng đợt của hợp đồng | Biên bản nghiệm thu, đề nghị thanh toán
Theo dõi thu tiền, công nợ | Nhắc hạn, đối chiếu công nợ đến khi thu đủ | Hóa đơn, hồ sơ thanh toán
Thanh lý hợp đồng | Lập và ký biên bản thanh lý | Hợp đồng, biên bản nghiệm thu
Lưu hồ sơ, rút kinh nghiệm | Lưu đủ hồ sơ dự án, đối chiếu chi phí thực tế với phương án | Toàn bộ hồ sơ dự án
""";
    private const string QT_BAO_HANH = """
# Bảo hành, hỗ trợ
Tiếp nhận, xử lý yêu cầu trong bảo hành | Ghi nhận, phân loại, xử lý đúng thời hạn cam kết | Biên bản bàn giao, điều khoản bảo hành
Kiểm tra định kỳ, báo cáo bảo hành | Kiểm tra vận hành, sao lưu, an toàn thông tin | Kế hoạch bảo hành
Kết thúc bảo hành, đề nghị hoàn trả bảo lãnh | Lập biên bản hết bảo hành | Biên bản bàn giao, chứng thư bảo lãnh
""";
    private static readonly (string Ma, string Ten, string Than, bool BaoHanh)[] QT_LOAI =
    {
        ("TUVAN", "Tư vấn", """
# Chuẩn bị và khảo sát
Nghiên cứu hồ sơ, tài liệu liên quan | Tổng hợp quy định, đề án, báo cáo đã có | Đề cương, văn bản pháp lý, báo cáo hiện có
Lập kế hoạch và phương án khảo sát | Xác định đơn vị, đối tượng, thời gian, cách thu thập | Đề cương được duyệt
+ Thiết kế phiếu khảo sát, bảng câu hỏi
+ Thống nhất lịch làm việc với các đơn vị
Khảo sát, thu thập số liệu | Làm việc tại chỗ hoặc trực tuyến, lập biên bản từng buổi | Kế hoạch khảo sát, phiếu khảo sát
# Đánh giá hiện trạng
Phân tích hiện trạng nghiệp vụ, quy trình | Nêu rõ vấn đề, nguyên nhân, mức ưu tiên | Kết quả khảo sát
Phân tích hiện trạng hạ tầng, dữ liệu, an toàn thông tin | Đối chiếu với yêu cầu và quy định | Kết quả khảo sát, danh mục hệ thống
Báo cáo đánh giá hiện trạng | Lấy ý kiến chủ đầu tư trước khi sang bước giải pháp | Kết quả phân tích
# Xây dựng giải pháp
Đề xuất mô hình, giải pháp tổng thể | Nêu các phương án, so sánh, khuyến nghị | Báo cáo hiện trạng
Giải pháp chi tiết theo từng lĩnh vực | Nghiệp vụ, công nghệ, dữ liệu, tổ chức thực hiện | Giải pháp tổng thể
Khái toán kinh phí, lộ trình thực hiện | Phân kỳ, nguồn vốn, hiệu quả | Giải pháp chi tiết, định mức, báo giá
# Hoàn thiện sản phẩm tư vấn
Dự thảo báo cáo, hồ sơ | Soạn đủ các sản phẩm theo hợp đồng | Giải pháp, khái toán
Lấy ý kiến, giải trình, chỉnh sửa | Tổng hợp góp ý, giải trình từng ý kiến | Dự thảo, văn bản góp ý
Thẩm định, trình duyệt | Bảo vệ trước hội đồng, hoàn thiện theo kết luận | Hồ sơ trình, kết luận thẩm định
""", false),
        ("COSAN", "Phần mềm có sẵn", """
# Khảo sát và xác nhận yêu cầu
Khảo sát nghiệp vụ, người dùng | Xác định phần dùng ngay và phần phải chỉnh | Tài liệu sản phẩm, quy trình của khách hàng
Chốt phạm vi cấu hình, tùy chỉnh | Lập biên bản xác nhận yêu cầu | Kết quả khảo sát
# Cấu hình và tùy chỉnh
Cấu hình, khai báo tham số | Danh mục, phân quyền, quy trình, biểu mẫu | Biên bản xác nhận yêu cầu
Tùy chỉnh chức năng, báo cáo | Chỉ làm phần đã xác nhận | Biên bản xác nhận yêu cầu
Tích hợp, chuyển đổi dữ liệu | Làm sạch, nhập thử, đối chiếu | Dữ liệu gốc, tài liệu kết nối
+ Nhập thử và đối chiếu số liệu
+ Nhập chính thức
# Kiểm thử và cài đặt
Kiểm thử nội bộ, sửa lỗi | Kiểm đủ chức năng và dữ liệu | Danh sách yêu cầu, dữ liệu thử
Cài đặt môi trường vận hành | Máy chủ, tên miền, chứng thư, sao lưu | Thông tin hạ tầng
Vận hành thử cùng người dùng | Ghi nhận góp ý, hiệu chỉnh | Hệ thống đã cài đặt
# Đào tạo, chuyển giao
Soạn tài liệu hướng dẫn | Hướng dẫn sử dụng, quản trị | Hệ thống đã hiệu chỉnh
Đào tạo người dùng, quản trị | Lập biên bản, danh sách tham dự | Tài liệu hướng dẫn, lịch đào tạo
""", true),
        ("MOI", "Phần mềm mới", """
# Khảo sát và phân tích
Khảo sát nghiệp vụ, thu thập yêu cầu | Làm việc với từng nhóm người dùng, lập biên bản | Hợp đồng, quy trình nghiệp vụ
Phân tích, viết tài liệu đặc tả | Chức năng, phi chức năng, phân quyền, kết nối | Kết quả khảo sát
Xác nhận yêu cầu với chủ đầu tư | Ký biên bản chốt phạm vi | Tài liệu đặc tả
# Thiết kế
Thiết kế kiến trúc, cơ sở dữ liệu | Kiến trúc, mô hình dữ liệu, an toàn thông tin | Tài liệu đặc tả
Thiết kế giao diện | Bản mẫu màn hình, duyệt với người dùng | Tài liệu đặc tả
# Lập trình
Dựng khung, môi trường phát triển | Mã nguồn, quy ước, môi trường thử | Tài liệu thiết kế
Lập trình chức năng | Chia theo phân hệ, bàn giao từng đợt | Tài liệu thiết kế, bản mẫu
Tích hợp hệ thống liên quan | Kết nối, đối chiếu dữ liệu | Tài liệu kết nối
# Kiểm thử
Viết kịch bản, dữ liệu kiểm thử | Phủ đủ yêu cầu đã chốt | Tài liệu đặc tả
Kiểm thử nội bộ, sửa lỗi | Chức năng, hiệu năng, an toàn | Kịch bản kiểm thử
Kiểm thử cùng người dùng | Lập biên bản kiểm thử | Bản chạy thử, kịch bản
# Triển khai
Cài đặt, chuyển dữ liệu | Môi trường chính thức, sao lưu | Biên bản kiểm thử, thông tin hạ tầng
Vận hành thử nghiệm | Theo dõi, hiệu chỉnh | Hệ thống đã cài đặt
Đào tạo, chuyển giao | Người dùng, quản trị, mã nguồn nếu có | Tài liệu hướng dẫn
""", true),
        ("KIEMTHU", "Kiểm thử", """
# Lập kế hoạch kiểm thử
Nghiên cứu hồ sơ, phạm vi kiểm thử | Xác định chức năng, tiêu chí đạt, rủi ro | Hợp đồng, tài liệu thiết kế, đặc tả
Lập kế hoạch, chiến lược kiểm thử | Nhân sự, thời gian, công cụ, tiêu chí dừng | Tài liệu đặc tả
# Chuẩn bị kiểm thử
Viết kịch bản, trường hợp kiểm thử | Phủ đủ yêu cầu, có kết quả mong đợi | Kế hoạch kiểm thử
Chuẩn bị dữ liệu, môi trường, công cụ | Tách khỏi môi trường vận hành | Kịch bản, thông tin hạ tầng
# Thực hiện kiểm thử
Kiểm thử chức năng, tích hợp | Ghi nhận kết quả, bằng chứng | Kịch bản, môi trường thử
Kiểm thử hiệu năng, bảo mật, tương thích | Theo tiêu chí của hợp đồng | Kịch bản, công cụ
Ghi nhận, theo dõi lỗi | Phân mức, chuyển đơn vị phát triển xử lý | Kết quả kiểm thử
# Kiểm thử lại và báo cáo
Xác nhận lỗi, kiểm thử lại, hồi quy | Đóng lỗi khi đạt | Danh sách lỗi đã sửa
Báo cáo kết quả kiểm thử | Kết luận, khuyến nghị, phụ lục bằng chứng | Kết quả kiểm thử
Giải trình, hoàn thiện báo cáo | Theo ý kiến chủ đầu tư | Báo cáo, văn bản góp ý
""", false),
        ("SOHOA", "Số hóa, chỉnh lý", """
# Khảo sát và chuẩn bị
Khảo sát khối lượng, tình trạng tài liệu | Đo khối lượng, mức độ hư hỏng, phân loại | Hợp đồng, danh mục tài liệu
Lập phương án, hướng dẫn nghiệp vụ | Phân loại, biên mục, tiêu chuẩn ảnh và dữ liệu | Kết quả khảo sát, quy định lưu trữ
Giao nhận tài liệu đầu vào | Đếm, niêm phong, lập biên bản | Danh mục tài liệu
# Chỉnh lý tài liệu
Phân loại, lập hồ sơ | Theo phương án phân loại | Phương án chỉnh lý
Biên mục, đánh số, sắp xếp | Ghi bìa, đánh số tờ, vào hộp | Hồ sơ đã lập
# Số hóa và nhập liệu
Quét tài liệu | Đúng độ phân giải, định dạng | Tài liệu đã chỉnh lý
Nhập dữ liệu, gắn ảnh | Theo trường dữ liệu đã chốt | Ảnh quét, mẫu nhập
Kiểm tra chất lượng | Kiểm tỷ lệ mẫu, trả lại phần lỗi | Ảnh, dữ liệu đã nhập
+ Kiểm tra lần 1
+ Kiểm tra lần 2, chốt số liệu
# Bàn giao dữ liệu
Nhập vào phần mềm, đối chiếu | Đối chiếu số lượng, tra cứu thử | Dữ liệu đã kiểm
Hoàn trả tài liệu gốc | Đếm lại, ký biên bản | Biên bản giao nhận
""", false),
        ("CHUNG", "Dự án chung", """
# Chuẩn bị
Khảo sát, xác nhận yêu cầu | Làm rõ phạm vi, sản phẩm, tiêu chí nghiệm thu | Hợp đồng, yêu cầu của khách hàng
Chuẩn bị nguồn lực, vật tư, thiết bị | Theo kế hoạch và ngân sách | Kế hoạch thực hiện
# Thực hiện
Thực hiện các hạng mục theo hợp đồng | Tách thành đầu việc theo từng hạng mục | Kế hoạch, yêu cầu đã chốt
Kiểm tra chất lượng nội bộ | Kiểm trước khi giao khách hàng | Sản phẩm từng hạng mục
Báo cáo tiến độ định kỳ | Tiến độ, vướng mắc, đề xuất | Kết quả thực hiện
# Hoàn thiện
Lấy ý kiến, chỉnh sửa | Tổng hợp và xử lý góp ý | Sản phẩm, văn bản góp ý
""", false)
    };

    public static string LoaiQuyTrinh(string? ma, string? ten)
    {
        var qc = REPONSITORY.DANHMUC.QUANLYCHIService.QuyCheTheoLoai(ma, ten);
        if (qc != null) return qc.Ma;
        var t = REPONSITORY.DANHMUC.QUANLYCHIService.KhongDau(ten);
        return (ma ?? "").Trim().ToLower() is "sh" or "clsh" || t.Contains("so hoa") || t.Contains("chinh ly") ? "SOHOA" : "CHUNG";
    }

    public static List<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELMaTen> TenQuyTrinhChung() => QT_LOAI.Select(x => new MODELS.TAICHINH.QUANLYCHI.Dtos.MODELMaTen { Ma = "L:" + x.Ma, Ten = "Quy trình chung: " + x.Ten }).ToList();

    public static List<MODELQuyTrinhGiaiDoan> QuyTrinhChung(string? ma)
    {
        var l = QT_LOAI.FirstOrDefault(x => x.Ma == ma);
        if (l.Ma == null) l = QT_LOAI[^1];
        var kq = new List<MODELQuyTrinhGiaiDoan>();
        foreach (var dong in (QT_MO_DAU + "\n" + l.Than + "\n" + QT_KET + (l.BaoHanh ? "\n" + QT_BAO_HANH : "")).Split('\n').Select(x => x.Trim()).Where(x => x.Length > 0))
        {
            if (dong.StartsWith('#')) { kq.Add(new MODELQuyTrinhGiaiDoan { Ten = dong[1..].Trim() }); continue; }
            var con = dong.StartsWith('+');
            var o = (con ? dong[1..] : dong).Split('|').Select(x => x.Trim()).ToArray();
            var v = new MODELQuyTrinhViec { Ten = o[0], MoTa = o.Length > 1 ? o[1] : null, DauVao = o.Length > 2 ? o[2] : null, TrangThaiId = VIEC_MOI };
            var gd = kq[^1];
            if (con && gd.Viec.Count > 0) gd.Viec[^1].Con.Add(v); else gd.Viec.Add(v);
        }
        return kq;
    }

    private static IEnumerable<MODELQuyTrinhViec> Trai(IEnumerable<MODELQuyTrinhViec> ds) => ds.SelectMany(x => new[] { x }.Concat(Trai(x.Con)));
    private static IEnumerable<MODELQuyTrinhViec> LaViec(IEnumerable<MODELQuyTrinhViec> ds) => ds.SelectMany(x => x.Con.Count == 0 ? new[] { x } : LaViec(x.Con));
    private static List<MODELQuyTrinhLoai> DsLoaiQuyTrinh() => QT_LOAI.Select(x => { var g = QuyTrinhChung(x.Ma); return new MODELQuyTrinhLoai { Ma = x.Ma, Ten = x.Ten, SoGiaiDoan = g.Count, SoViec = g.Sum(v => Trai(v.Viec).Count()) }; }).ToList();

    // Chia đều thời gian dự án cho các việc cuối cùng của cây, việc cha lấy theo việc con
    private static void ChiaNgay(List<MODELQuyTrinhGiaiDoan> ds, DateTime? tu, DateTime? den)
    {
        if (tu is not DateTime a || den is not DateTime b || a.Year < 2000 || b.Date < a.Date) return;
        var la = ds.SelectMany(g => LaViec(g.Viec)).ToList();
        var ngay = (b.Date - a.Date).Days + 1;
        for (var i = 0; i < la.Count; i++)
        {
            la[i].TuNgay = a.Date.AddDays(i * ngay / la.Count);
            la[i].DenNgay = a.Date.AddDays(Math.Max(i * ngay / la.Count, (i + 1) * ngay / la.Count - 1));
        }
        void Cha(MODELQuyTrinhViec v) { if (v.Con.Count == 0) return; v.Con.ForEach(Cha); v.TuNgay = v.Con.Min(x => x.TuNgay); v.DenNgay = v.Con.Max(x => x.DenNgay); }
        ds.ForEach(g => g.Viec.ForEach(Cha));
    }
    #endregion

    // Mô tả, hồ sơ đầu vào, đơn vị, vị trí nằm trong ghi chú của công việc, có nhãn để đọc lại
    private static string GhiQuyTrinh(string? cu, MODELQuyTrinhViec v, string? viTri)
    {
        string Dong(string ma, string nhan, string? t) => string.IsNullOrWhiteSpace(t) ? "" : $"<p data-qt=\"{ma}\"><b>{nhan}:</b> {System.Net.WebUtility.HtmlEncode(t.Trim()).Replace("\r", "").Replace("\n", "<br>")}</p>";
        var m = ViTriQuyTrinh.Match(cu ?? "");
        viTri ??= m.Success ? m.Groups[1].Value + "." + m.Groups[2].Value : null;
        var khac = DongQuyTrinh.Replace(cu ?? "", "").Trim();
        return Dong("mota", "Mô tả", v.MoTa) + Dong("dauvao", "Hồ sơ, dữ liệu đầu vào", v.DauVao) + Dong("donvi", "Đơn vị thực hiện", v.DonVi) + (viTri == null ? "" : $"<p data-qt=\"tt\" data-tt=\"{viTri}\" style=\"display:none\"></p>") + khac;
    }

    private static void DocQuyTrinh(string? ghiChu, MODELQuyTrinhViec v)
    {
        foreach (System.Text.RegularExpressions.Match m in DongQuyTrinh.Matches(ghiChu ?? ""))
        {
            var t = System.Net.WebUtility.HtmlDecode(System.Text.RegularExpressions.Regex.Replace(System.Text.RegularExpressions.Regex.Replace(m.Groups[2].Value, @"^\s*<b>.*?</b>\s*", ""), @"<br\s*/?>", "\n"));
            if (m.Groups[1].Value == "mota") v.MoTa = t; else if (m.Groups[1].Value == "dauvao") v.DauVao = t; else if (m.Groups[1].Value == "donvi") v.DonVi = t;
        }
    }

    // Vị trí đã ghi: số giai đoạn và số thứ tự trong cùng cấp; chưa ghi thì xếp sau, theo lúc tạo
    private static (int GiaiDoan, int ThuTu) ViTri(string? ghiChu)
    {
        var m = ViTriQuyTrinh.Match(ghiChu ?? "");
        return m.Success && int.TryParse(m.Groups[1].Value, out var g) && int.TryParse(m.Groups[2].Value, out var t) ? (g, t) : (int.MaxValue, int.MaxValue);
    }

    // Đọc cây giai đoạn, đầu việc, việc con của một dự án
    private List<MODELQuyTrinhGiaiDoan> DocCay(Guid duAnId, Guid? keHoachMauId)
    {
        var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.DuAnId == duAnId && x.CongViecLienQuanId == null)
            .Select(x => new { x.Id, x.ParentId, x.TenCongViec, x.GiaiDoanId, x.GhiChu, x.NguoiThucHienId, x.DuKienTuNgay, x.DuKienDenNgay, x.TrangThaiId, x.TienDo, x.NgayHoanThanh, x.NgayTao }).ToList()
            .Select(x => new { V = x, T = ViTri(x.GhiChu) }).ToList();
        var giaiDoan = _unitOfWork.GetRepository<DM_GIAIDOANDUAN>().GetAll(x => !x.IsDeleted).ToList().ToDictionary(x => x.Id);
        var thuTuMau = keHoachMauId is Guid mau ? _unitOfWork.GetRepository<DM_KEHOACHMAU_CHITIET>().GetAll(x => !x.IsDeleted && x.KeHoachMauId == mau).Select(x => new { x.GiaiDoanId, x.Sort }).ToList().GroupBy(x => x.GiaiDoanId).ToDictionary(g => g.Key, g => g.Min(x => x.Sort)) : new Dictionary<Guid, int>();
        var con = viec.Where(x => x.V.ParentId.HasValue).ToLookup(x => x.V.ParentId!.Value);
        MODELQuyTrinhViec Doc(Guid id, int cap)
        {
            var x = viec.First(y => y.V.Id == id).V;
            var v = new MODELQuyTrinhViec { Id = x.Id, Ten = x.TenCongViec, NguoiThucHienId = x.NguoiThucHienId, TuNgay = x.DuKienTuNgay, DenNgay = x.DuKienDenNgay, TrangThaiId = x.TrangThaiId, TienDo = x.TienDo ?? 0, NgayHoanThanh = x.NgayHoanThanh };
            DocQuyTrinh(x.GhiChu, v);
            if (cap < 12) v.Con = con[id].OrderBy(y => y.T.ThuTu).ThenBy(y => y.V.NgayTao).Select(y => Doc(y.V.Id, cap + 1)).ToList();
            return v;
        }
        return viec.Where(x => x.V.ParentId == null).GroupBy(x => x.V.GiaiDoanId ?? Guid.Empty)
            .OrderBy(g => g.Min(x => x.T.GiaiDoan)).ThenBy(g => thuTuMau.GetValueOrDefault(g.Key, int.MaxValue)).ThenBy(g => g.Min(x => x.V.NgayTao))
            .Select(g => new MODELQuyTrinhGiaiDoan { Id = g.Key == Guid.Empty ? null : g.Key, Ten = giaiDoan.TryGetValue(g.Key, out var d) ? d.TenGoi : CHUA_XEP, Viec = g.OrderBy(x => x.T.ThuTu).ThenBy(x => x.V.NgayTao).Select(x => Doc(x.V.Id, 1)).ToList() }).ToList();
    }

    private Dictionary<Guid, (string? Ma, string Ten)> LoaiDuAnTheoId() => _unitOfWork.GetRepository<DM_LOAIDUAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.Ma, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => ((string?)x.Ma, x.TenGoi));
    private REPONSITORY.DANHMUC.QUANLYCHIService.BoCauHinh CauHinh() => REPONSITORY.DANHMUC.QUANLYCHIService.DocCauHinh(_unitOfWork);
    // Loại quy trình chung của dự án: xét loại hợp đồng trước, không nhận ra mới xét loại dự án
    private static string LoaiCua(Guid? loaiHopDongId, Guid? loaiDuAnId, Dictionary<Guid, (string? Ma, string Ten)> ds, REPONSITORY.DANHMUC.QUANLYCHIService.BoCauHinh ch)
    {
        var dat = ch.QuyTrinh(loaiHopDongId);
        if (dat?.StartsWith("L:") == true && QT_LOAI.Any(x => x.Ma == dat[2..])) return dat[2..];
        var hd = ch.LoaiHopDong(loaiHopDongId);
        var ma = hd == null ? "CHUNG" : LoaiQuyTrinh(hd.Ma, hd.TenGoi);
        return ma == "CHUNG" && loaiDuAnId is Guid l && ds.TryGetValue(l, out var x) ? LoaiQuyTrinh(x.Ma, x.Ten) : ma;
    }
    // Mẫu đã lưu được gắn cho loại hợp đồng
    private Guid? MauCua(Guid? loaiHopDongId, REPONSITORY.DANHMUC.QUANLYCHIService.BoCauHinh ch)
    {
        var dat = ch.QuyTrinh(loaiHopDongId);
        return dat?.StartsWith("M:") == true && Guid.TryParse(dat[2..], out var id) && _unitOfWork.GetRepository<DM_KEHOACHMAU>().GetAll(x => x.Id == id && !x.IsDeleted && x.IsActived).Any() ? id : null;
    }

    public BaseResponse<MODELQuyTrinhDuAn> QuyTrinh(Guid duAnId)
    {
        var response = new BaseResponse<MODELQuyTrinhDuAn>();
        try
        {
            var duAn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == duAnId && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dự án");
            var ch = CauHinh();
            var coQuyTrinh = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.GiaiDoanId != null && x.ParentId == null && x.CongViecLienQuanId == null && x.DuAnId != duAnId).Select(x => x.DuAnId).Distinct().ToList().ToHashSet();
            response.Data = new MODELQuyTrinhDuAn
            {
                DuAnId = duAnId, MaDuAn = duAn.MaDuAn, TenDuAn = duAn.TenDuAn, TuNgay = duAn.ThoiGianBatDau, DenNgay = duAn.ThoiGianKetThuc,
                MaLoai = LoaiCua(duAn.LoaiHopDongId, duAn.LoaiDuAnId, LoaiDuAnTheoId(), ch), MauId = MauCua(duAn.LoaiHopDongId, ch), LoaiHopDong = ch.TenLoai(duAn.LoaiHopDongId), Loai = DsLoaiQuyTrinh(), GiaiDoan = DocCay(duAnId, duAn.KeHoachMauId),
                Nguoi = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && x.IsActived).Select(x => new { x.Id, x.HoLot, x.Ten }).ToList()
                    .Select(x => new MODELQuyTrinhNguoi { Id = x.Id, Ten = (x.HoLot + " " + x.Ten).Trim() }).OrderBy(x => x.Ten, StringComparer.CurrentCulture).ToList(),
                Mau = DsMauQuyTrinh(),
                DuAnCo = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted && x.Id != duAnId).OrderByDescending(x => x.NgayTao).Select(x => new { x.Id, x.MaDuAn, x.TenDuAn }).ToList()
                    .Where(x => coQuyTrinh.Contains(x.Id)).Select(x => new MODELQuyTrinhNguoi { Id = x.Id, Ten = string.IsNullOrWhiteSpace(x.MaDuAn) ? x.TenDuAn : x.MaDuAn + ". " + x.TenDuAn }).ToList()
            };
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    private List<MODELQuyTrinhNguoi> DsMauQuyTrinh() => _unitOfWork.GetRepository<DM_KEHOACHMAU>().GetAll(x => !x.IsDeleted && x.IsActived).OrderBy(x => x.Sort).Select(x => new MODELQuyTrinhNguoi { Id = x.Id, Ten = x.TenGoi }).ToList();

    public BaseResponse<MODELQuyTrinhDuAn> QuyTrinhMau(LayMauQuyTrinhRequest request)
    {
        var response = new BaseResponse<MODELQuyTrinhDuAn>();
        try
        {
            var kq = new MODELQuyTrinhDuAn();
            if (request.DuAnId is Guid duAnId && duAnId != Guid.Empty)
            {
                // Chép từ dự án khác: giữ cây, mô tả, hồ sơ; bỏ người, ngày, trạng thái. Việc chưa xếp giai đoạn không thuộc quy trình
                kq.GiaiDoan = DocCay(duAnId, null).Where(x => x.Id.HasValue && x.Ten != CHUA_XEP).ToList();
                foreach (var v in kq.GiaiDoan.SelectMany(g => Trai(g.Viec))) { v.Id = null; v.NguoiThucHienId = null; v.TuNgay = v.DenNgay = v.NgayHoanThanh = null; v.TrangThaiId = VIEC_MOI; v.TienDo = 0; }
            }
            else if (request.KeHoachMauId is Guid mauId && mauId != Guid.Empty)
            {
                var ten = _unitOfWork.GetRepository<DM_KEHOACHMAU>().Find(x => x.Id == mauId)?.TenGoi;
                var gd = _unitOfWork.GetRepository<DM_GIAIDOANDUAN>().GetAll(x => !x.IsDeleted).ToList().ToDictionary(x => x.Id);
                var viec = _unitOfWork.GetRepository<DM_CONGVIECTRONGGIAIDOAN>().GetAll(x => !x.IsDeleted && x.IsActived).ToList().ToLookup(x => x.GiaiDoanId);
                foreach (var x in _unitOfWork.GetRepository<DM_KEHOACHMAU_CHITIET>().GetAll(x => !x.IsDeleted && x.KeHoachMauId == mauId).ToList().Where(x => gd.ContainsKey(x.GiaiDoanId)).OrderBy(x => x.Sort))
                {
                    var t = gd[x.GiaiDoanId].TenGoi; var rieng = " [" + ten + "]";
                    var g = new MODELQuyTrinhGiaiDoan { Id = x.GiaiDoanId, Ten = t.EndsWith(rieng) ? t[..^rieng.Length] : t };
                    if (g.Ten != t) g.Id = null;
                    // Dấu – đầu tên là cấp của việc con trong mẫu
                    var chuoi = new List<MODELQuyTrinhViec>();
                    foreach (var v in viec[x.GiaiDoanId].OrderBy(v => v.Sort))
                    {
                        var cap = v.TenGoi.TakeWhile(ch => ch == '–').Count();
                        var moi = new MODELQuyTrinhViec { Ten = v.TenGoi[cap..].Trim(), TrangThaiId = VIEC_MOI };
                        cap = Math.Min(cap, chuoi.Count);
                        chuoi.RemoveRange(cap, chuoi.Count - cap);
                        if (cap == 0) g.Viec.Add(moi); else chuoi[^1].Con.Add(moi);
                        chuoi.Add(moi);
                    }
                    kq.GiaiDoan.Add(g);
                }
            }
            else kq.GiaiDoan = QuyTrinhChung(request.Loai);
            response.Data = kq;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<string> LuuQuyTrinh(MODELQuyTrinhDuAn request)
    {
        var response = new BaseResponse<string>();
        try
        {
            if (!_unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetAll(x => x.Id == request.DuAnId && !x.IsDeleted).Any()) throw new Exception("Không tìm thấy dự án");
            var user = CurrentUser; var now = DateTime.Now;
            var nguoiGiao = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == user && !x.IsDeleted)?.Id;
            var repo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>();
            var cu = repo.GetAll(x => !x.IsDeleted && x.DuAnId == request.DuAnId).ToList().ToDictionary(x => x.Id);
            var giaiDoan = _unitOfWork.GetRepository<DM_GIAIDOANDUAN>().GetAll(x => !x.IsDeleted).ToList();
            var sortGd = giaiDoan.Count == 0 ? 0 : giaiDoan.Max(x => x.Sort);
            int them = 0, sua = 0, stt = 0;
            var daGap = new HashSet<Guid>(); var xoa = request.XoaIds.Where(cu.ContainsKey).Distinct().ToList();
            static string Chuan(string? t) => System.Text.RegularExpressions.Regex.Replace((t ?? "").Trim().ToLower(), @"\s+", " ");

            // Kiểm hết trước khi ghi để một lỗi không để lại đầu việc dở dang
            void Kiem(MODELQuyTrinhViec v, int cap, string tenGd)
            {
                var tenViec = (v.Ten ?? "").Trim();
                if (tenViec.Length == 0) throw new Exception($"Giai đoạn {tenGd} có đầu việc chưa nhập tên.");
                if (tenViec.Length > 500) throw new Exception($"Tên đầu việc quá 500 ký tự: {tenViec[..40]}...");
                if (cap > CAP_TOI_DA) throw new Exception($"{tenViec}: quy trình sâu quá {CAP_TOI_DA} cấp.");
                if (v.TuNgay.HasValue && v.DenNgay.HasValue && v.DenNgay.Value.Date < v.TuNgay.Value.Date) throw new Exception($"{tenViec}: ngày kết thúc trước ngày bắt đầu.");
                if (v.Id is Guid cuId && cu.ContainsKey(cuId) && (!daGap.Add(cuId) || xoa.Contains(cuId))) throw new Exception($"{tenViec}: đầu việc bị lặp trong quy trình.");
                v.Con.ForEach(x => Kiem(x, cap + 1, tenGd));
            }
            foreach (var g in request.GiaiDoan.Where(x => x.Viec.Count > 0))
            {
                var ten = (g.Ten ?? "").Trim();
                if (ten.Length == 0) throw new Exception("Giai đoạn chưa có tên.");
                if (ten.Length > 250) throw new Exception($"Tên giai đoạn quá dài: {ten[..40]}...");
                g.Viec.ForEach(x => Kiem(x, 1, ten));
            }

            void Luu(MODELQuyTrinhViec v, Guid? chaId, Guid? gdId, bool chuaXep, string viTri)
            {
                var tenViec = v.Ten.Trim();
                Guid id;
                if (v.Id is Guid cuId && cu.TryGetValue(cuId, out var e))
                {
                    id = cuId;
                    var ghiChu = GhiQuyTrinh(e.GhiChu, v, request.SapXep ? viTri : null);
                    // Việc chưa xếp giai đoạn: giữ như cũ, trừ khi vừa được chuyển ra khỏi một giai đoạn
                    var gdMoi = !chuaXep ? gdId : giaiDoan.Any(x => x.Id == e.GiaiDoanId) ? null : e.GiaiDoanId;
                    // Việc đã xong: giữ người và hạn, chỉ cho sửa chữ và vị trí
                    var khoa = e.TrangThaiId == VIEC_XONG;
                    var nguoi = khoa ? e.NguoiThucHienId : v.NguoiThucHienId; var tu = khoa ? e.DuKienTuNgay : v.TuNgay; var den = khoa ? e.DuKienDenNgay : v.DenNgay;
                    if (e.TenCongViec != tenViec || (e.GhiChu ?? "") != ghiChu || e.GiaiDoanId != gdMoi || e.ParentId != chaId || e.NguoiThucHienId != nguoi || e.DuKienTuNgay?.Date != tu?.Date || e.DuKienDenNgay?.Date != den?.Date)
                    {
                        e.TenCongViec = tenViec; e.GhiChu = ghiChu; e.GiaiDoanId = gdMoi; e.ParentId = chaId;
                        if (e.DuKienTuNgay?.Date != tu?.Date) e.DuKienTuNgay = tu;
                        if (e.DuKienDenNgay?.Date != den?.Date) e.DuKienDenNgay = den;
                        if (e.NguoiThucHienId != nguoi)
                        {
                            e.NguoiThucHienId = nguoi; e.AssignTo = nguoi;
                            if (e.TrangThaiId <= VIEC_DAGIAO) e.TrangThaiId = nguoi.HasValue ? VIEC_DAGIAO : VIEC_MOI;
                        }
                        e.NguoiSua = user; e.NgaySua = now; repo.Update(e); sua++;
                    }
                }
                else
                {
                    // Ngày tạo lệch nhau một chút để giữ đúng thứ tự trong quy trình
                    var tao = now.AddMilliseconds(10 * ++stt);
                    id = Guid.NewGuid();
                    repo.Add(new DUAN_QUANLYCONGVIEC
                    {
                        Id = id, ParentId = chaId, DuAnId = request.DuAnId, TenCongViec = tenViec, GiaiDoanId = gdId, GhiChu = GhiQuyTrinh(null, v, request.SapXep ? viTri : null), NguoiThucHienId = v.NguoiThucHienId, AssignTo = v.NguoiThucHienId, SenderId = nguoiGiao,
                        TrangThaiId = v.NguoiThucHienId.HasValue ? VIEC_DAGIAO : VIEC_MOI, DuKienTuNgay = v.TuNgay, DuKienDenNgay = v.DenNgay, TienDo = 0, SoGioThucTe = 0, IsXacNhan = false,
                        NgayTao = tao, NguoiTao = user, NgaySua = tao, NguoiSua = user, IsActived = true, IsDeleted = false
                    });
                    them++;
                }
                for (var i = 0; i < v.Con.Count; i++) Luu(v.Con[i], id, gdId, chuaXep, viTri.Split('.')[0] + "." + (i + 1));
            }

            for (var gi = 0; gi < request.GiaiDoan.Count; gi++)
            {
                var g = request.GiaiDoan[gi]; var ten = (g.Ten ?? "").Trim();
                if (g.Viec.Count == 0) continue;
                var chuaXep = ten == CHUA_XEP;
                // Trùng tên thì dùng giai đoạn có sẵn trong danh mục, chưa có thì thêm
                var gd = chuaXep ? null : giaiDoan.FirstOrDefault(x => x.Id == g.Id && Chuan(x.TenGoi) == Chuan(ten)) ?? giaiDoan.FirstOrDefault(x => x.IsActived && Chuan(x.TenGoi) == Chuan(ten)) ?? giaiDoan.FirstOrDefault(x => Chuan(x.TenGoi) == Chuan(ten));
                if (gd == null && !chuaXep)
                {
                    gd = new DM_GIAIDOANDUAN { Id = Guid.NewGuid(), Ma = "GD" + now.ToString("yyMMddHHmmss") + (++stt).ToString("00"), TenGoi = ten, Sort = ++sortGd, NgayTao = now, NguoiTao = user, NgaySua = now, NguoiSua = user, IsActived = true, IsDeleted = false, IsThuyetTrinh = false };
                    _unitOfWork.GetRepository<DM_GIAIDOANDUAN>().Add(gd); giaiDoan.Add(gd);
                }
                for (var i = 0; i < g.Viec.Count; i++) Luu(g.Viec[i], null, gd?.Id, chuaXep, (gi + 1) + "." + (i + 1));
            }
            if (xoa.Count > 0)
            {
                var coGio = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.IsDeleted != true && xoa.Contains(x.CongViecId)).Select(x => x.CongViecId).ToList().ToHashSet();
                foreach (var id in xoa)
                {
                    var e = cu[id];
                    if (e.TrangThaiId > VIEC_DAGIAO || coGio.Contains(id)) throw new Exception($"Không bỏ được \"{e.TenCongViec}\" vì đã có người làm.");
                    if (cu.Values.Any(x => !xoa.Contains(x.Id) && (x.ParentId == id || x.CongViecLienQuanId == id))) throw new Exception($"Không bỏ được \"{e.TenCongViec}\" vì còn việc con hoặc việc liên quan.");
                    e.IsDeleted = true; e.NguoiXoa = user; e.NgayXoa = now; repo.Update(e);
                }
            }
            _unitOfWork.Commit();
            response.Data = $"Đã thêm {them}, sửa {sua}, bỏ {xoa.Count} đầu việc";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<string> LuuMauQuyTrinh(LuuMauQuyTrinhRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var ten = (request.Ten ?? "").Trim();
            if (ten.Length == 0) throw new Exception("Nhập tên mẫu.");
            if (ten.Length > 200) throw new Exception("Tên mẫu quá dài.");
            if (_unitOfWork.GetRepository<DM_KEHOACHMAU>().GetAll(x => !x.IsDeleted && x.TenGoi == ten).Any()) throw new Exception("Đã có mẫu trùng tên này.");
            var gd = DocCay(request.DuAnId, null).Where(x => x.Id.HasValue && x.Ten != CHUA_XEP).ToList();
            if (gd.Count == 0) throw new Exception("Dự án chưa có giai đoạn nào để lưu mẫu.");
            var user = CurrentUser; var now = DateTime.Now;
            var sort = _unitOfWork.GetRepository<DM_KEHOACHMAU>().GetAll(x => !x.IsDeleted).Select(x => x.Sort).ToList().DefaultIfEmpty(0).Max();
            var mau = new DM_KEHOACHMAU { Id = Guid.NewGuid(), Ma = "KHM" + now.ToString("yyMMddHHmmss"), TenGoi = ten, Sort = sort + 1, NgayTao = now, NguoiTao = user, NgaySua = now, NguoiSua = user, IsActived = true, IsDeleted = false };
            _unitOfWork.GetRepository<DM_KEHOACHMAU>().Add(mau);
            var ids = gd.Select(x => x.Id!.Value).ToList();
            var daCo = _unitOfWork.GetRepository<DM_CONGVIECTRONGGIAIDOAN>().GetAll(x => !x.IsDeleted && x.IsActived && ids.Contains(x.GiaiDoanId)).ToList().ToLookup(x => x.GiaiDoanId);
            var sortGd = _unitOfWork.GetRepository<DM_GIAIDOANDUAN>().GetAll(x => !x.IsDeleted).Select(x => x.Sort).ToList().DefaultIfEmpty(0).Max();
            static IEnumerable<string> Ten(IEnumerable<MODELQuyTrinhViec> ds, int cap) => ds.SelectMany(v => new[] { (cap > 0 ? new string('–', cap) + " " : "") + v.Ten.Trim() }.Concat(Ten(v.Con, cap + 1)));
            for (var i = 0; i < gd.Count; i++)
            {
                var gdId = ids[i]; var moi = Ten(gd[i].Viec, 0).ToList(); var co = daCo[gdId].OrderBy(x => x.Sort).Select(x => x.TenGoi.Trim()).ToList();
                var giong = co.Count == moi.Count && co.Zip(moi).All(x => string.Equals(x.First, x.Second, StringComparison.OrdinalIgnoreCase));
                if (co.Count > 0 && !giong)
                {
                    // Giai đoạn này đã có bộ việc khác: mẫu dùng giai đoạn riêng để không trộn việc của mẫu khác
                    gdId = Guid.NewGuid();
                    _unitOfWork.GetRepository<DM_GIAIDOANDUAN>().Add(new DM_GIAIDOANDUAN { Id = gdId, Ma = "GDM" + now.ToString("yyMMddHHmmss") + i.ToString("00"), TenGoi = gd[i].Ten + " [" + ten + "]", Sort = ++sortGd, NgayTao = now, NguoiTao = user, NgaySua = now, NguoiSua = user, IsActived = false, IsDeleted = false, IsThuyetTrinh = false });
                }
                _unitOfWork.GetRepository<DM_KEHOACHMAU_CHITIET>().Add(new DM_KEHOACHMAU_CHITIET { Id = Guid.NewGuid(), KeHoachMauId = mau.Id, GiaiDoanId = gdId, Sort = i + 1, NgayTao = now, NguoiTao = user, NgaySua = now, NguoiSua = user, IsActived = true, IsDeleted = false });
                if (giong) continue;
                for (var j = 0; j < moi.Count; j++)
                    _unitOfWork.GetRepository<DM_CONGVIECTRONGGIAIDOAN>().Add(new DM_CONGVIECTRONGGIAIDOAN { Id = Guid.NewGuid(), Ma = "CV" + now.ToString("yyMMddHHmmss") + i.ToString("00") + (j + 1).ToString("000"), TenGoi = moi[j], GiaiDoanId = gdId, Sort = j + 1, NgayTao = now, NguoiTao = user, NgaySua = now, NguoiSua = user, IsActived = true, IsDeleted = false });
            }
            _unitOfWork.Commit();
            response.Data = "Đã lưu mẫu " + ten;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<MODELQuyTrinhTongHop> QuyTrinhTongHop()
    {
        var response = new BaseResponse<MODELQuyTrinhTongHop>();
        try
        {
            var nay = DateTime.Today; var loai = LoaiDuAnTheoId();
            var duAn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted).OrderByDescending(x => x.NgayTao).Select(x => new { x.Id, x.MaDuAn, x.TenDuAn, x.ChuDauTu, x.ChuDauTuId, x.LoaiDuAnId, x.LoaiHopDongId, x.ThoiGianBatDau, x.ThoiGianKetThuc, x.KeHoachMauId }).ToList();
            var cdt = _unitOfWork.GetRepository<DM_CHUDAUTU>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenToChuc }).ToList().ToDictionary(x => x.Id, x => x.TenToChuc);
            var giaiDoan = _unitOfWork.GetRepository<DM_GIAIDOANDUAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
            var mau = _unitOfWork.GetRepository<DM_KEHOACHMAU_CHITIET>().GetAll(x => !x.IsDeleted).Select(x => new { x.KeHoachMauId, x.GiaiDoanId, x.Sort }).ToList().ToLookup(x => x.KeHoachMauId);
            var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.CongViecLienQuanId == null && x.GiaiDoanId != null)
                .Select(x => new { x.Id, x.ParentId, x.DuAnId, x.GiaiDoanId, x.TrangThaiId, x.TienDo, x.NguoiThucHienId, x.DuKienDenNgay, x.NgayTao, GhiChu = x.GhiChu != null && x.GhiChu.Contains("data-tt=") ? x.GhiChu : null }).ToList();
            var laCha = viec.Where(x => x.ParentId.HasValue).Select(x => x.ParentId!.Value).ToHashSet();
            var theoDuAn = viec.Where(x => giaiDoan.ContainsKey(x.GiaiDoanId!.Value)).ToLookup(x => x.DuAnId);
            var ch = CauHinh();
            var kq = new MODELQuyTrinhTongHop { Loai = DsLoaiQuyTrinh(), Mau = DsMauQuyTrinh() };
            foreach (var x in duAn)
            {
                var ma = LoaiCua(x.LoaiHopDongId, x.LoaiDuAnId, loai, ch); var la = theoDuAn[x.Id].Where(v => !laCha.Contains(v.Id)).ToList();
                var thuTu = x.KeHoachMauId is Guid m ? mau[m].GroupBy(v => v.GiaiDoanId).ToDictionary(g => g.Key, g => g.Min(v => v.Sort)) : new Dictionary<Guid, int>();
                var d = new MODELQuyTrinhDong
                {
                    DuAnId = x.Id, MaDuAn = x.MaDuAn, TenDuAn = x.TenDuAn, ChuDauTu = x.ChuDauTuId is Guid c ? cdt.GetValueOrDefault(c, x.ChuDauTu ?? "") : x.ChuDauTu, MaLoai = ma, Loai = ch.TenLoai(x.LoaiHopDongId) ?? QT_LOAI.First(l => l.Ma == ma).Ten, TuNgay = x.ThoiGianBatDau, DenNgay = x.ThoiGianKetThuc,
                    SoViec = la.Count, Xong = la.Count(v => v.TrangThaiId == VIEC_XONG), Tre = la.Count(v => v.TrangThaiId != VIEC_XONG && v.DuKienDenNgay.HasValue && v.DuKienDenNgay.Value.Date < nay), ChuaGiao = la.Count(v => v.TrangThaiId != VIEC_XONG && v.NguoiThucHienId == null)
                };
                foreach (var g in la.GroupBy(v => v.GiaiDoanId!.Value).OrderBy(g => g.Min(v => ViTri(v.GhiChu).GiaiDoan)).ThenBy(g => thuTu.GetValueOrDefault(g.Key, int.MaxValue)).ThenBy(g => g.Min(v => v.NgayTao)))
                    d.GiaiDoan.Add(new MODELQuyTrinhDongGiaiDoan
                    {
                        Ten = giaiDoan[g.Key], SoViec = g.Count(), Xong = g.Count(v => v.TrangThaiId == VIEC_XONG), Tre = g.Count(v => v.TrangThaiId != VIEC_XONG && v.DuKienDenNgay.HasValue && v.DuKienDenNgay.Value.Date < nay),
                        TienDo = Math.Round(g.Average(v => v.TrangThaiId == VIEC_XONG ? 100 : Math.Min(99, v.TienDo ?? 0)), 1)
                    });
                if (la.Count > 0) d.TienDo = Math.Round(la.Average(v => v.TrangThaiId == VIEC_XONG ? 100 : Math.Min(99, v.TienDo ?? 0)), 1);
                d.DangO = d.GiaiDoan.FirstOrDefault(g => g.Xong < g.SoViec)?.Ten;
                d.TrangThai = d.SoViec == 0 ? "CHUA" : d.Xong == d.SoViec ? "XONG" : d.Tre > 0 ? "TRE" : "DANG";
                kq.DuAn.Add(d);
            }
            response.Data = kq;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<string> ApDungQuyTrinh(ApDungQuyTrinhRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var ids = request.DuAnIds.Distinct().ToList();
            if (ids.Count == 0) throw new Exception("Chưa chọn dự án.");
            if (ids.Count > 100) throw new Exception("Mỗi lần áp dụng tối đa 100 dự án.");
            if (!string.IsNullOrEmpty(request.Loai) && QT_LOAI.All(x => x.Ma != request.Loai)) throw new Exception("Không có quy trình của loại này.");
            var loai = LoaiDuAnTheoId(); var ch = CauHinh(); int xong = 0, boQua = 0; var loi = new List<string>();
            var duAn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted && ids.Contains(x.Id)).Select(x => new { x.Id, x.TenDuAn, x.LoaiDuAnId, x.LoaiHopDongId, x.ThoiGianBatDau, x.ThoiGianKetThuc }).ToList();
            var daCo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.GiaiDoanId != null && x.ParentId == null && x.CongViecLienQuanId == null && ids.Contains(x.DuAnId)).Select(x => x.DuAnId).Distinct().ToList().ToHashSet();
            foreach (var x in duAn)
            {
                // Dự án đã có quy trình thì để nguyên
                if (daCo.Contains(x.Id)) { boQua++; continue; }
                var mau = QuyTrinhMau(new LayMauQuyTrinhRequest { KeHoachMauId = request.KeHoachMauId ?? (string.IsNullOrEmpty(request.Loai) ? MauCua(x.LoaiHopDongId, ch) : null), Loai = string.IsNullOrEmpty(request.Loai) ? LoaiCua(x.LoaiHopDongId, x.LoaiDuAnId, loai, ch) : request.Loai });
                if (mau.Error) throw new Exception(mau.Message);
                if (request.ChiaNgay) ChiaNgay(mau.Data.GiaiDoan, x.ThoiGianBatDau, x.ThoiGianKetThuc);
                var luu = LuuQuyTrinh(new MODELQuyTrinhDuAn { DuAnId = x.Id, GiaiDoan = mau.Data.GiaiDoan });
                if (luu.Error) loi.Add(x.TenDuAn + ": " + luu.Message); else xong++;
            }
            if (xong == 0 && loi.Count > 0) throw new Exception(string.Join("; ", loi.Take(3)));
            response.Data = $"Đã áp dụng cho {xong} dự án" + (boQua > 0 ? $", bỏ qua {boQua} dự án đã có quy trình" : "") + (loi.Count > 0 ? $", lỗi {loi.Count}: " + string.Join("; ", loi.Take(3)) : "");
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }
    #endregion

    #region Lập kế hoạch công việc từ tệp hoặc tự nhập
    private const int KH_TOI_DA = 2000;
    private static string KhChuan(string? t) => System.Text.RegularExpressions.Regex.Replace((t ?? "").Trim().ToLower(), @"\s+", " ");

    /// <summary>Dữ liệu để lập kế hoạch: giai đoạn, người, việc đang có, ngày lễ</summary>
    // Mình và nhân viên dưới quyền mọi cấp
    private HashSet<Guid> CapDuoi(Guid? toi)
    {
        var kq = new HashSet<Guid>(); if (toi is not Guid t) return kq;
        var theoSep = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && x.NguoiQuanLyId != null).Select(x => new { x.Id, x.NguoiQuanLyId }).ToList().ToLookup(x => x.NguoiQuanLyId!.Value, x => x.Id);
        var cho = new Queue<Guid>(new[] { t });
        while (cho.Count > 0) { var i = cho.Dequeue(); if (kq.Add(i)) foreach (var x in theoSep[i]) cho.Enqueue(x); }
        return kq;
    }

    private const int VT_TOI_DA = 5000;

    /// <summary>Bản đồ vị trí làm việc, chấm công. Người quản lý chấm công xem tất cả; còn lại xem của mình, nhân viên dưới quyền, dự án mình chủ trì</summary>
    public BaseResponse<MODELViTriThongKe> ViTriThongKe(ViTriRequest request, Func<string, bool> xem, Guid? toi)
    {
        var response = new BaseResponse<MODELViTriThongKe> { Data = new() };
        try
        {
            bool Co(params string[] c) => c.Any(x => xem(x + "controller"));
            static bool Dung(decimal? lat, decimal? lon) => lat is >= -90 and <= 90 && lon is >= -180 and <= 180 && !(lat == 0 && lon == 0);
            var tu = (request.TuNgay ?? DateTime.Today.AddDays(-29)).Date; var het = (request.DenNgay ?? DateTime.Today).Date.AddDays(1);
            if (tu >= het) throw new Exception("Từ ngày phải trước đến ngày.");
            if ((het - tu).TotalDays > 400) throw new Exception("Mỗi lần xem tối đa 400 ngày.");
            var tatCa = Co("quanlychamcong", "dulieuchamcong"); var duoi = tatCa ? new HashSet<Guid>() : CapDuoi(toi);
            response.Data.PhamVi = tatCa ? "TATCA" : "CAPDUOI";
            // sb-bando-canhan: bản đồ chấm công cá nhân — chỉ vị trí của chính mình, ai cũng xem được
            var caNhan = request.CaNhan && request.Loai == "CHAMCONG" && toi != null; var toiId = toi ?? Guid.Empty;
            if (caNhan) response.Data.PhamVi = "CANHAN";
            var ten = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.UserName, x.HoLot, x.Ten }).ToList();
            var theoId = ten.GroupBy(x => x.Id).ToDictionary(g => g.Key, g => (g.First().HoLot + " " + g.First().Ten).Trim());
            var theoUser = ten.Where(x => !string.IsNullOrEmpty(x.UserName)).GroupBy(x => x.UserName.ToLower()).ToDictionary(g => g.Key, g => g.First().Id);
            if (request.Loai == "CHAMCONG")
            {
                if (!caNhan && !tatCa && !Co("chamcongtaihientruong", "chamcong")) throw new Exception("Bạn chưa được cấp quyền xem chấm công.");
                foreach (var c in _unitOfWork.GetRepository<CHAMCONG>().GetAll(x => !x.IsDeleted && x.NgayThang >= tu && x.NgayThang < het && (x.LAT != null || x.LAT_RA != null) && (!caNhan || x.NhanVienId == toiId)).ToList())
                {
                    if (!caNhan && !tatCa && !duoi.Contains(c.NhanVienId)) continue;
                    MODELViTri D(string loai, string nhan, decimal lat, decimal lon, DateTime? luc) => new() { Loai = loai, Ten = nhan, Nguoi = theoId.GetValueOrDefault(c.NhanVienId), NguoiId = c.NhanVienId, Luc = luc ?? c.NgayThang, Lat = lat, Lon = lon, MaId = c.Id };
                    if (Dung(c.LAT, c.LON)) response.Data.Diem.Add(D("VAO", "Chấm vào", c.LAT!.Value, c.LON!.Value, c.GioVao));
                    if (Dung(c.LAT_RA, c.LON_RA)) response.Data.Diem.Add(D("RA", "Chấm ra", c.LAT_RA!.Value, c.LON_RA!.Value, c.GioRa));
                }
            }
            else if (request.Loai == "VIEC")
            {
                if (!Co("quanlycongviec", "quanlycongviecpro", "trangthaicongviec")) throw new Exception("Bạn chưa được cấp quyền xem công việc.");
                var duAn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenDuAn, x.NguoiChuTriId }).ToList().ToDictionary(x => x.Id);
                var rViec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>();
                var chiTiet = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.IsDeleted != true && x.LAT != null && x.LON != null && (x.NgayTao ?? x.NgayHoanThanh) >= tu && (x.NgayTao ?? x.NgayHoanThanh) < het)
                    .Select(x => new { x.CongViecId, x.TenCongViecCon, x.NguoiTao, Luc = x.NgayTao ?? x.NgayHoanThanh, x.LAT, x.LON }).ToList();
                var ids = chiTiet.Select(x => x.CongViecId).Distinct().ToList();
                var viec = rViec.GetAll(x => !x.IsDeleted && (ids.Contains(x.Id) || (x.NgayTao >= tu && x.NgayTao < het)))   /* 01/12/2026: gồm cả việc chưa lưu vị trí (mặc định vị trí công ty) */.Select(x => new { x.Id, x.TenCongViec, x.DuAnId, x.NguoiTao, x.NguoiThucHienId, x.NgayTao, x.LAT, x.LON }).ToList().ToDictionary(x => x.Id);
                void Them(string loai, Guid viecId, string tenDiem, string? nguoiTao, DateTime luc, decimal? lat, decimal? lon)
                {
                    if (!Dung(lat, lon) || !viec.TryGetValue(viecId, out var v)) return;
                    duAn.TryGetValue(v.DuAnId, out var da); var ai = !string.IsNullOrEmpty(nguoiTao) && theoUser.TryGetValue(nguoiTao.ToLower(), out var u) ? u : (Guid?)null;
                    if (!tatCa && !(ai is Guid i && duoi.Contains(i)) && !(v.NguoiThucHienId is Guid n && duoi.Contains(n)) && !(toi != null && da?.NguoiChuTriId == toi)) return;
                    response.Data.Diem.Add(new MODELViTri { Loai = loai, Ten = tenDiem, Thuoc = loai == "CHITIET" ? v.TenCongViec : null, Nguoi = ai is Guid k ? theoId.GetValueOrDefault(k) : nguoiTao, NguoiId = ai, Luc = luc, Lat = lat!.Value, Lon = lon!.Value, MaId = v.Id, DuAn = da?.TenDuAn });
                }
                var coChiTiet = new HashSet<Guid>(ids); var congTy = ViTriCongTy();
                foreach (var x in viec.Values.Where(x => x.NgayTao >= tu && x.NgayTao < het))
                {
                    if (Dung(x.LAT, x.LON)) Them("VIEC", x.Id, x.TenCongViec, x.NguoiTao, x.NgayTao, x.LAT, x.LON);
                    // 01/12/2026: việc chưa lưu vị trí (cả việc lẫn chi tiết) → đặt ở vị trí công ty, đánh dấu "CONGTY" (mặc định)
                    else if (!coChiTiet.Contains(x.Id) && congTy is (string _, decimal latCt, decimal lonCt)) Them("CONGTY", x.Id, x.TenCongViec, x.NguoiTao, x.NgayTao, latCt, lonCt);
                }
                foreach (var x in chiTiet) Them("CHITIET", x.CongViecId, x.TenCongViecCon, x.NguoiTao, x.Luc, x.LAT, x.LON);
            }
            else throw new Exception("Loại vị trí không hợp lệ.");
            response.Data.CatBot = response.Data.Diem.Count > VT_TOI_DA;
            response.Data.Diem = response.Data.Diem.OrderByDescending(x => x.Luc).Take(VT_TOI_DA).ToList();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    // 17/12/2026: vị trí ghim chủ đầu tư lưu ở sổ toạ độ chung HT_VITRI_MACDINH Loai KHACHHANG (RefId = khoá chủ đầu tư) — thay LoaiNhac TOADOCDT cũ
    // Chủ đầu tư chưa gắn danh mục thì lấy khóa theo tên
    private static Guid KhoaChuDauTu(Guid? id, string ten) => id ?? new Guid(System.Security.Cryptography.MD5.HashData(System.Text.Encoding.UTF8.GetBytes("CDT:" + KhChuan(ten))));
    private static decimal TrungVi(IEnumerable<decimal> ds) { var l = ds.OrderBy(x => x).ToList(); return l[l.Count / 2]; }

    /// <summary>Chủ đầu tư của các dự án, tọa độ lấy theo thứ tự: người dùng ghim, vị trí làm việc đã lưu trong dự án</summary>
    public BaseResponse<List<MODELChuDauTuBanDo>> BanDoChuDauTu()
    {
        var response = new BaseResponse<List<MODELChuDauTuBanDo>> { Data = new() };
        try
        {
            static bool Dung(decimal? lat, decimal? lon) => lat is >= -90 and <= 90 && lon is >= -180 and <= 180 && !(lat == 0 && lon == 0);
            var nay = DateTime.Today;
            var cdt = _unitOfWork.GetRepository<DM_CHUDAUTU>().GetAll(x => !x.IsDeleted).ToList().ToDictionary(x => x.Id);
            var tinh = _unitOfWork.GetRepository<SYS_TINHTHANH>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.Ten }).ToList().ToDictionary(x => x.Id, x => x.Ten);
            var ten = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.UserName, x.HoLot, x.Ten }).ToList();
            var theoId = ten.GroupBy(x => x.Id).ToDictionary(g => g.Key, g => (g.First().HoLot + " " + g.First().Ten).Trim());
            var duAn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted)
                .Select(x => new { x.Id, x.MaDuAn, x.TenDuAn, x.ChuDauTu, x.ChuDauTuId, x.TinhThanhId, x.NguoiChuTriId, x.ThoiGianBatDau, x.ThoiGianKetThuc, x.BaoHanh_DenNgay, x.HoanThanh_NgayNghiemThu, x.TienDo, x.DieuKienTrienKhai_DiaChi }).ToList();
            var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.CongViecLienQuanId == null)
                .Select(x => new { x.Id, x.DuAnId, x.TrangThaiId, x.DuKienDenNgay, x.LAT, x.LON }).ToList();
            var viecDuAn = viec.GroupBy(x => x.Id).ToDictionary(g => g.Key, g => g.First().DuAnId);
            var diem = viec.Where(x => Dung(x.LAT, x.LON)).Select(x => (x.DuAnId, Lat: x.LAT!.Value, Lon: x.LON!.Value)).ToList();
            diem.AddRange(_unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.IsDeleted != true && x.LAT != null && x.LON != null).Select(x => new { x.CongViecId, x.LAT, x.LON }).ToList()
                .Where(x => Dung(x.LAT, x.LON) && viecDuAn.ContainsKey(x.CongViecId)).Select(x => (viecDuAn[x.CongViecId], x.LAT!.Value, x.LON!.Value)));
            var diemTheo = diem.ToLookup(x => x.DuAnId); var viecTheo = viec.ToLookup(x => x.DuAnId);
            var ghim = REPONSITORY.HETHONG.ViTriDiemSo.DanhSach(_unitOfWork, REPONSITORY.HETHONG.ViTriDiemSo.KHACHHANG).Where(x => x.RefId != null && x.Lat != null && x.Lon != null)
                .GroupBy(x => x.RefId!.Value).ToDictionary(g => g.Key, g => g.First());
            string Ten(Guid? id, string? chu) => id is Guid i && cdt.TryGetValue(i, out var y) ? y.TenToChuc : string.IsNullOrWhiteSpace(chu) ? "Chưa rõ chủ đầu tư" : chu.Trim();
            foreach (var g in duAn.GroupBy(x => KhoaChuDauTu(x.ChuDauTuId is Guid i && cdt.ContainsKey(i) ? i : null, Ten(x.ChuDauTuId, x.ChuDauTu))))
            {
                var d = g.First(); cdt.TryGetValue(g.Key, out var dm);
                var m = new MODELChuDauTuBanDo
                {
                    Khoa = g.Key, Ten = Ten(d.ChuDauTuId, d.ChuDauTu), DiaChi = dm?.DiaChi, LienHe = dm?.NguoiLienHe, DienThoai = dm?.SoLienHe, Email = dm?.Email,
                    Tinh = (dm?.TinhThanhId ?? g.Select(x => x.TinhThanhId).FirstOrDefault(x => x != null)) is Guid t ? tinh.GetValueOrDefault(t) : null
                };
                var l = g.SelectMany(x => diemTheo[x.Id]).ToList(); m.SoViTri = l.Count;
                if (ghim.TryGetValue(g.Key, out var gh))
                {
                    m.Lat = gh.Lat; m.Lon = gh.Lon; m.Nguon = "GHIM";
                    m.NguoiGhim = ten.Where(x => string.Equals(x.UserName, gh.NguoiSua, StringComparison.OrdinalIgnoreCase)).Select(x => (x.HoLot + " " + x.Ten).Trim()).FirstOrDefault() ?? gh.NguoiSua;
                }
                else if (l.Count > 0) { m.Lat = TrungVi(l.Select(x => x.Lat)); m.Lon = TrungVi(l.Select(x => x.Lon)); m.Nguon = "VIEC"; }
                foreach (var x in g)
                {
                    var v = viecTheo[x.Id].ToList();
                    m.DuAn.Add(new MODELChuDauTuBanDo_DuAn
                    {
                        Id = x.Id, Ma = x.MaDuAn, Ten = x.TenDuAn, DiaChi = x.DieuKienTrienKhai_DiaChi, ChuTri = x.NguoiChuTriId is Guid n ? theoId.GetValueOrDefault(n) : null, TuNgay = x.ThoiGianBatDau, DenNgay = x.ThoiGianKetThuc, BaoHanhDen = x.BaoHanh_DenNgay,
                        DaNghiemThu = x.HoanThanh_NgayNghiemThu != null, SoViec = v.Count, Xong = v.Count(y => y.TrangThaiId == VIEC_XONG), Tre = v.Count(y => y.TrangThaiId != VIEC_XONG && y.DuKienDenNgay < nay),
                        TienDo = x.TienDo is double td && td > 0 ? Math.Min(100, Math.Round(td, 1)) : v.Count == 0 ? 0 : Math.Round(v.Count(y => y.TrangThaiId == VIEC_XONG) * 100d / v.Count, 1)
                    });
                }
                response.Data.Add(m);
            }
            response.Data = response.Data.OrderBy(x => x.Ten).ToList();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    private static (decimal, decimal)? JsonDocToaDo(string? t)
    {
        try { var o = Newtonsoft.Json.Linq.JObject.Parse(t ?? ""); return ((decimal)o["Lat"]!, (decimal)o["Lon"]!); } catch (Exception) { return null; }
    }

    /// <summary>Ghim hoặc bỏ ghim vị trí chủ đầu tư; mọi người xem chung một vị trí</summary>
    public BaseResponse<string> LuuToaDoChuDauTu(LuuToaDoChuDauTuRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            if (request.Khoa == Guid.Empty) throw new Exception("Chưa chọn chủ đầu tư.");
            if (!request.Xoa && !(request.Lat is >= -90 and <= 90 && request.Lon is >= -180 and <= 180)) throw new Exception("Tọa độ không hợp lệ.");
            var user = _contextAccessor.HttpContext?.User?.Identity?.Name; var toi = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == user && !x.IsDeleted) ?? throw new Exception("Không tìm thấy tài khoản.");
            var bang = BanDoChuDauTu(); if (bang.Error) throw new Exception(bang.Message);
            var cdt = bang.Data.FirstOrDefault(x => x.Khoa == request.Khoa) ?? throw new Exception("Không tìm thấy chủ đầu tư.");
            // 17/12/2026: ghi sổ toạ độ chung (HT_VITRI_MACDINH Loai KHACHHANG, có lịch sử _LS) — cùng chỗ với Danh mục › Vị trí bản đồ
            if (request.Xoa) REPONSITORY.HETHONG.ViTriDiemSo.Xoa(_unitOfWork, REPONSITORY.HETHONG.ViTriDiemSo.KHACHHANG, request.Khoa, toi.UserName);
            else REPONSITORY.HETHONG.ViTriDiemSo.Luu(_unitOfWork, REPONSITORY.HETHONG.ViTriDiemSo.KHACHHANG, request.Khoa, cdt.Ten.Length > 400 ? cdt.Ten[..400] : cdt.Ten,
                cdt.DiaChi, null, Math.Round(request.Lat!.Value, 6), Math.Round(request.Lon!.Value, 6), toi.UserName);
            response.Data = request.Xoa ? "Đã bỏ ghim" : "Đã ghim vị trí " + cdt.Ten;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    /// <summary>Vị trí đã lưu; chấm công của người khác chỉ người quản lý chấm công mới xem được</summary>
    // 01/12/2026: công việc chưa lưu vị trí → mặc định là vị trí CÔNG TY (Loai = "CONGTY" để giao diện ghi rõ "mặc định")
    private (string Ten, decimal Lat, decimal Lon)? ViTriCongTy() =>
        _contextAccessor.HttpContext?.RequestServices?.GetService(typeof(REPONSITORY.DUAN.QUANLYCONGVIEC.IQcvViTriDuyetService)) is REPONSITORY.DUAN.QUANLYCONGVIEC.IQcvViTriDuyetService s ? s.ViTriCongTyMacDinh() : null;

    public BaseResponse<List<MODELViTri>> ViTri(ViTriRequest request, Func<string, bool> xem, Guid? toi)
    {
        var response = new BaseResponse<List<MODELViTri>> { Data = new() };
        try
        {
            bool Co(params string[] c) => c.Any(x => xem(x + "controller"));
            static bool Dung(decimal? lat, decimal? lon) => lat is >= -90 and <= 90 && lon is >= -180 and <= 180 && !(lat == 0 && lon == 0);
            var ten = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.UserName, x.HoLot, x.Ten }).ToList();
            string? TheoId(Guid? id) => ten.Where(x => x.Id == id).Select(x => (x.HoLot + " " + x.Ten).Trim()).FirstOrDefault();
            string? TheoUser(string? u) => string.IsNullOrEmpty(u) ? null : ten.Where(x => string.Equals(x.UserName, u, StringComparison.OrdinalIgnoreCase)).Select(x => (x.HoLot + " " + x.Ten).Trim()).FirstOrDefault() ?? u;
            if (request.Loai == "CHAMCONG")
            {
                var quanLy = Co("quanlychamcong", "dulieuchamcong");
                if (!quanLy && !Co("chamcongtaihientruong", "chamcong")) throw new Exception("Bạn chưa được cấp quyền xem chấm công.");
                var c = _unitOfWork.GetRepository<CHAMCONG>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (c == null) return response;
                if (!quanLy && !CapDuoi(toi).Contains(c.NhanVienId)) throw new Exception("Bạn chỉ xem được vị trí chấm công của mình và nhân viên dưới quyền.");
                var nguoi = TheoId(c.NhanVienId);
                void Them(string loai, string nhan, decimal? lat, decimal? lon, DateTime? luc, string? ai)
                {
                    if (!Dung(lat, lon) || response.Data.Any(x => x.Lat == lat && x.Lon == lon && x.Luc == luc)) return;
                    response.Data.Add(new MODELViTri { Loai = loai, Ten = nhan, Nguoi = ai, Luc = luc, Lat = lat!.Value, Lon = lon!.Value });
                }
                Them("VAO", "Chấm vào", c.LAT, c.LON, c.GioVao, nguoi); Them("RA", "Chấm ra", c.LAT_RA, c.LON_RA, c.GioRa, nguoi);
                foreach (var x in _unitOfWork.GetRepository<CHAMCONG_LICHSU>().GetAll(x => x.LienKetId == c.Id).OrderBy(x => x.NgayTao).ToList())
                    if (!response.Data.Any(v => v.Lat == x.LAT && v.Lon == x.LON)) Them("LICHSU", "Lịch sử chấm công", x.LAT, x.LON, x.GioRa ?? x.GioVao ?? x.NgayTao, nguoi);
                return response;
            }
            if (request.Loai is not ("VIEC" or "DUAN")) throw new Exception("Loại vị trí không hợp lệ.");
            if (request.Loai == "DUAN" ? !Co("quanlyduan", "theodoiduan", "phancongduan") : !Co("quanlycongviec", "quanlycongviecpro", "trangthaicongviec", "theodoiduan")) throw new Exception("Bạn chưa được cấp quyền xem công việc.");
            var rViec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>(); var rCt = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>();
            var ids = request.Loai == "DUAN" ? rViec.GetAll(x => !x.IsDeleted && x.DuAnId == request.Id).Select(x => x.Id).ToList() : new List<Guid> { request.Id };
            // Cửa sổ chi tiết gửi mã của dòng chi tiết
            if (request.Loai == "VIEC" && !rViec.GetAll(x => x.Id == request.Id).Any() && rCt.Find(x => x.Id == request.Id) is { } ctt) ids = new List<Guid> { ctt.CongViecId };
            var viec = rViec.GetAll(x => !x.IsDeleted && ids.Contains(x.Id)).Select(x => new { x.Id, x.TenCongViec, x.NguoiTao, x.NgayTao, x.LAT, x.LON }).ToList();
            var tenViec = viec.ToDictionary(x => x.Id, x => x.TenCongViec);
            response.Data.AddRange(viec.Where(x => Dung(x.LAT, x.LON)).Select(x => new MODELViTri { Loai = "VIEC", Ten = request.Loai == "DUAN" ? x.TenCongViec : "Tạo công việc", Nguoi = TheoUser(x.NguoiTao), Luc = x.NgayTao, Lat = x.LAT!.Value, Lon = x.LON!.Value }));
            var chiTiet = rCt.GetAll(x => x.IsDeleted != true && ids.Contains(x.CongViecId) && x.LAT != null && x.LON != null).Select(x => new { x.CongViecId, x.TenCongViecCon, x.NguoiTao, x.NgayTao, x.NgayHoanThanh, x.LAT, x.LON }).ToList();
            response.Data.AddRange(chiTiet.Where(x => Dung(x.LAT, x.LON) && tenViec.ContainsKey(x.CongViecId)).Select(x => new MODELViTri { Loai = "CHITIET", Ten = x.TenCongViecCon, Thuoc = request.Loai == "DUAN" ? tenViec[x.CongViecId] : null, Nguoi = TheoUser(x.NguoiTao), Luc = x.NgayTao ?? x.NgayHoanThanh, Lat = x.LAT!.Value, Lon = x.LON!.Value }));
            response.Data = response.Data.OrderByDescending(x => x.Luc).Take(300).ToList();
            if (response.Data.Count == 0 && viec.Count > 0 && ViTriCongTy() is (string tenCt, decimal latCt, decimal lonCt))
                response.Data.Add(new MODELViTri { Loai = "CONGTY", Ten = "Vị trí công ty (mặc định — công việc chưa lưu vị trí)", Thuoc = tenCt, Nguoi = TheoUser(viec[0].NguoiTao), Luc = viec[0].NgayTao, Lat = latCt, Lon = lonCt, MaId = request.Loai == "VIEC" ? viec[0].Id : null });
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<MODELSoDoDuAn> SoDoDuAn(Guid duAnId)
    {
        var response = new BaseResponse<MODELSoDoDuAn>();
        try
        {
            var nay = DateTime.Today;
            var da = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == duAnId && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dự án");
            var taiKhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.HoLot, x.Ten, x.PhongBanId }).ToList().GroupBy(x => x.Id).ToDictionary(g => g.Key, g => g.First());
            string? TenNguoi(Guid? id) => id is Guid i && taiKhoan.TryGetValue(i, out var t) ? (t.HoLot + " " + t.Ten).Trim() : null;
            var kq = new MODELSoDoDuAn
            {
                DuAnId = duAnId, MaDuAn = da.MaDuAn, TenDuAn = da.TenDuAn, SoHopDong = string.IsNullOrWhiteSpace(da.SoHopDong) ? da.HopDongSo : da.SoHopDong, ChuTri = TenNguoi(da.NguoiChuTriId), KhoKhan = da.KhoKhanVuongMac,
                ChuDauTu = da.ChuDauTuId is Guid c ? _unitOfWork.GetRepository<DM_CHUDAUTU>().Find(x => x.Id == c)?.TenToChuc ?? da.ChuDauTu : da.ChuDauTu,
                LoaiHopDong = da.LoaiHopDongId is Guid lh ? _unitOfWork.GetRepository<DM_LOAIHOPDONG>().Find(x => x.Id == lh)?.TenGoi : null,
                TuNgay = da.ThoiGianBatDau ?? da.NgayBatDau, DenNgay = da.ThoiGianKetThuc
            };
            void Moc(string ten, DateTime? ngay) { if (ngay is DateTime n && n.Year > 1990) kq.Moc.Add(new MODELSoDoMoc { Ten = ten, Ngay = n.Date }); }
            Moc("Ký hợp đồng", da.KyNgay); Moc("Bắt đầu", kq.TuNgay); Moc("Bàn giao", da.NgayBanGiao); Moc("Nghiệm thu", da.HoanThanh_NgayNghiemThu); Moc("Hạn hợp đồng", kq.DenNgay); Moc("Bảo hành từ", da.BaoHanh_TuNgay); Moc("Bảo hành đến", da.BaoHanh_DenNgay);
            kq.Moc = kq.Moc.OrderBy(x => x.Ngay).ToList();

            // ----- Công việc
            var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.DuAnId == duAnId && x.CongViecLienQuanId == null)
                .Select(x => new { x.Id, x.ParentId, x.GiaiDoanId, x.TenCongViec, x.TrangThaiId, x.TienDo, x.DuKienTuNgay, x.DuKienDenNgay, x.NgayHoanThanh, x.ThucTeDenNgay, x.NguoiThucHienId, x.NguoiKiemTraId, x.GioCongDuKien, x.NgayTao }).ToList();
            var ids = viec.Select(x => x.Id).ToHashSet();
            var laCha = viec.Where(x => x.ParentId is Guid p && ids.Contains(p)).Select(x => x.ParentId!.Value).ToHashSet();
            var chiTiet = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.IsDeleted != true && ids.Contains(x.CongViecId)).Select(x => new { x.CongViecId, x.SoGioCong, x.NgayHoanThanh }).ToList().ToLookup(x => x.CongViecId);
            var loi = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LOI>().GetAll(x => !x.IsDeleted && x.IsCoLoi && ids.Contains(x.CongViecId)).Select(x => new { x.CongViecId, x.TenGoi, x.NgayTao, x.HanXuLy, x.NgayFix, x.NgayHoanTat, x.TrangThaiId }).ToList();
            kq.Loi = loi.Select(x => new MODELSoDoLoi { CongViecId = x.CongViecId, Ten = x.TenGoi, NgayTao = x.NgayTao, Han = x.HanXuLy, DaXong = x.NgayFix.HasValue || x.NgayHoanTat.HasValue || x.TrangThaiId == true }).OrderBy(x => x.DaXong).ThenByDescending(x => x.NgayTao).ToList();
            var loiMo = kq.Loi.Where(x => !x.DaXong).GroupBy(x => x.CongViecId).ToDictionary(g => g.Key, g => g.Count());
            foreach (var x in viec.OrderBy(x => x.DuKienTuNgay ?? DateTime.MaxValue).ThenBy(x => x.NgayTao))
            {
                var xong = x.TrangThaiId == VIEC_XONG; var ngayXong = xong ? x.NgayHoanThanh ?? x.ThucTeDenNgay : null; var han = x.DuKienDenNgay?.Date;
                var v = new MODELSoDoViec
                {
                    Id = x.Id, ChaId = x.ParentId is Guid p && ids.Contains(p) && p != x.Id ? p : null, GiaiDoanId = x.GiaiDoanId, Ten = x.TenCongViec, TrangThaiId = x.TrangThaiId, TienDo = xong ? 100 : Math.Round(Math.Min(99, Math.Max(0, x.TienDo ?? 0)), 1),
                    TuNgay = x.DuKienTuNgay, DenNgay = x.DuKienDenNgay, NgayXong = ngayXong, NguoiId = x.NguoiThucHienId, KiemTraId = x.NguoiKiemTraId, GioDuKien = x.GioCongDuKien, LaCha = laCha.Contains(x.Id), LoiMo = loiMo.GetValueOrDefault(x.Id),
                    Gio = Math.Round(chiTiet[x.Id].Sum(t => t.SoGioCong ?? 0), 2), LanCuoi = chiTiet[x.Id].Select(t => (DateTime?)t.NgayHoanThanh).Max()
                };
                v.NgayTre = han is not DateTime h ? 0 : Math.Max(0, ((xong ? ngayXong?.Date ?? h : nay) - h).Days);
                v.Muc = xong ? v.NgayTre > 0 ? "XONGTRE" : "XONG" : han == null ? "KHONGHAN" : v.NgayTre > 0 ? "TRE" : (han.Value - nay).Days <= 3 ? "SAP" : "DUNG";
                kq.Viec.Add(v);
            }
            var la = kq.Viec.Where(x => !x.LaCha).ToList();
            var gdIds = kq.Viec.Where(x => x.GiaiDoanId.HasValue).Select(x => x.GiaiDoanId!.Value).ToHashSet();
            kq.GiaiDoan = _unitOfWork.GetRepository<DM_GIAIDOANDUAN>().GetAll(x => gdIds.Contains(x.Id)).OrderBy(x => x.Sort).ToList().Select(x => new MODELSoDoGiaiDoan { Id = x.Id, Ten = System.Text.RegularExpressions.Regex.Replace(x.TenGoi ?? "", @"\s*\[[^\]]*\]$", "") }).ToList();

            // ----- Tiến độ
            if (la.Count > 0) kq.TienDo = Math.Round(la.Average(x => x.TienDo), 1);
            else kq.TienDo = Math.Round(Math.Clamp(da.TienDo ?? 0, 0, 100), 1);
            if (kq.TuNgay is DateTime tu && kq.DenNgay is DateTime den && den.Date > tu.Date)
            {
                kq.ThoiGianQua = Math.Round(Math.Clamp((nay - tu.Date).TotalDays / (den.Date - tu.Date).TotalDays * 100, 0, 100), 1);
                var ngayQua = (nay - tu.Date).TotalDays;
                if (kq.TienDo is >= 10 and < 100 && ngayQua >= 7 && ngayQua / kq.TienDo * 100 < 3650) kq.DuBaoXong = tu.Date.AddDays(Math.Ceiling(ngayQua / kq.TienDo * 100));
            }
            if (kq.DenNgay is DateTime d2) kq.ConLai = (d2.Date - nay).Days;
            kq.TinhTrang = la.Count > 0 && la.All(x => x.TrangThaiId == VIEC_XONG) || kq.TienDo >= 100 ? "XONG" : la.Count == 0 && kq.TienDo == 0 ? "CHUA" : kq.ConLai < 0 ? "QUAHAN" : kq.ThoiGianQua - kq.TienDo >= 15 || la.Any(x => x.Muc == "TRE") ? "CHAM" : "DUNG";
            kq.CapNhat = kq.Viec.Select(x => x.LanCuoi).Max();

            // ----- Người tham gia
            var phong = _unitOfWork.GetRepository<DM_PHONGBAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenGoi }).ToList().GroupBy(x => x.Id).ToDictionary(g => g.Key, g => g.First().TenGoi);
            var nguoi = new Dictionary<Guid, MODELSoDoNguoi>();
            void Vai(Guid? id, string vai)
            {
                if (id is not Guid i || !taiKhoan.TryGetValue(i, out var t)) return;
                if (!nguoi.TryGetValue(i, out var n)) nguoi[i] = n = new MODELSoDoNguoi { Id = i, Ten = TenNguoi(i) ?? "", PhongBan = t.PhongBanId is Guid p ? phong.GetValueOrDefault(p) : null };
                if (!n.VaiTro.Contains(vai)) n.VaiTro.Add(vai);
            }
            Vai(da.NguoiChuTriId, "Chủ trì");
            var phanCong = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_PHANCONGNHANSU>().GetAll(x => !x.IsDeleted && x.DuAnId == duAnId).Select(x => x.NhanSuId).ToList().ToHashSet();
            var quaHoSo = _unitOfWork.GetRepository<V_TAIKHOAN_NHANSU>().GetAll(x => phanCong.Contains(x.NhanSuId)).Select(x => new { x.NhanSuId, x.TaiKhoanId }).ToList();
            foreach (var i in phanCong.Where(taiKhoan.ContainsKey)) Vai(i, "Thành viên");
            foreach (var x in quaHoSo) Vai(x.TaiKhoanId, "Thành viên");
            foreach (var x in la) { Vai(x.NguoiId, "Thực hiện"); Vai(x.KiemTraId, "Kiểm tra"); }
            foreach (var n in nguoi.Values)
            {
                var cua = la.Where(x => x.NguoiId == n.Id).ToList();
                n.SoViec = cua.Count; n.Xong = cua.Count(x => x.TrangThaiId == VIEC_XONG); n.Tre = cua.Count(x => x.Muc == "TRE"); n.Gio = Math.Round(kq.Viec.Where(x => x.NguoiId == n.Id).Sum(x => x.Gio), 2);
            }
            kq.Nguoi = nguoi.Values.OrderByDescending(x => x.VaiTro.Contains("Chủ trì")).ThenByDescending(x => x.Tre).ThenByDescending(x => x.SoViec).ThenBy(x => x.Ten).ToList();

            kq.YeuCau = _unitOfWork.GetRepository<DUAN_NOIDUNGYEUCAU>().GetAll(x => !x.IsDeleted && x.DuAnId == duAnId).Select(x => new { x.PhanHe, x.NoiDung, x.NgayYeuCau, x.NgayXuLy, x.NguoiXuLyId }).ToList()
                .Select(x => new MODELSoDoYeuCau { PhanHe = x.PhanHe, NoiDung = System.Text.RegularExpressions.Regex.Replace(x.NoiDung ?? "", "<[^>]+>", " ").Trim(), Ngay = x.NgayYeuCau, NgayXuLy = x.NgayXuLy, NguoiXuLy = TenNguoi(x.NguoiXuLyId) }).OrderBy(x => x.NgayXuLy.HasValue).ThenByDescending(x => x.Ngay).ToList();
            response.Data = kq;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<MODELKeHoachDuLieu> KeHoachDuLieu(Guid duAnId)
    {
        var response = new BaseResponse<MODELKeHoachDuLieu>();
        try
        {
            var duAn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == duAnId && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dự án");
            var kq = new MODELKeHoachDuLieu { DuAnId = duAnId, TenDuAn = duAn.TenDuAn, MaDuAn = duAn.MaDuAn, TuNgay = duAn.ThoiGianBatDau, DenNgay = duAn.ThoiGianKetThuc };
            kq.GiaiDoan = _unitOfWork.GetRepository<DM_GIAIDOANDUAN>().GetAll(x => !x.IsDeleted && x.IsActived).OrderBy(x => x.Sort).ToList().Select(x => new MODELKeHoachMuc { Id = x.Id, Ten = x.TenGoi }).ToList();
            var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>();
            kq.TenViec = viec.GetAll(x => !x.IsDeleted && x.DuAnId == duAnId).Select(x => x.TenCongViec).ToList();
            var nguoi = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && x.IsActived).Select(x => new { x.Id, x.UserName, x.HoLot, x.Ten, x.PhongBanId }).ToList();
            var phong = _unitOfWork.GetRepository<DM_PHONGBAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
            var ns = _unitOfWork.GetRepository<V_TAIKHOAN_NHANSU>().GetAll(x => true).Select(x => new { x.NhanSuId, x.TaiKhoanId }).ToList();
            var tv = _unitOfWork.GetRepository<DUAN_QUANLYDUAN_PHANCONGNHANSU>().GetAll(x => !x.IsDeleted && x.DuAnId == duAnId).Select(x => x.NhanSuId).ToList().ToHashSet();
            // Việc đang mở của từng người ở mọi dự án để chia việc cho đều
            var dangMo = viec.GetAll(x => !x.IsDeleted && x.TrangThaiId != VIEC_XONG && x.NguoiThucHienId != null && (x.DuKienDenNgay == null || x.DuKienDenNgay >= DateTime.Today.AddDays(-60))).GroupBy(x => x.NguoiThucHienId!.Value).Select(g => new { g.Key, So = g.Count(), Gio = g.Sum(x => x.GioCongDuKien ?? 0) }).ToList().ToDictionary(x => x.Key);
            kq.Nguoi = nguoi.Select(x => { dangMo.TryGetValue(x.Id, out var m); return new MODELKeHoachNguoi { Id = x.Id, UserName = x.UserName, Ten = (x.HoLot + " " + x.Ten).Trim(), PhongBan = x.PhongBanId is Guid p ? phong.GetValueOrDefault(p) : null, ThanhVien = x.Id == duAn.NguoiChuTriId || tv.Contains(x.Id) || ns.Any(n => n.TaiKhoanId == x.Id && tv.Contains(n.NhanSuId)), SoViec = m?.So ?? 0, Gio = m?.Gio ?? 0 }; }).OrderByDescending(x => x.ThanhVien).ThenBy(x => x.Ten).ToList();
            var dauLe = DateOnly.FromDateTime(DateTime.Today.AddDays(-30));
            kq.NgayLe = _unitOfWork.GetRepository<HR_DM_NGAYNGHI_LE>().GetAll(x => !x.IsDeleted && x.IsActived && x.Ngay >= dauLe).Select(x => x.Ngay).ToList().Select(x => x.ToString("yyyy-MM-dd")).Distinct().ToList();
            response.Data = kq;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    /// <summary>Ghi kế hoạch thành công việc của dự án; kiểm hết trước khi ghi, việc trùng tên trong cùng nhóm thì bỏ qua</summary>
    public BaseResponse<MODELKeHoachKetQua> LuuKeHoach(LuuKeHoachRequest request)
    {
        var response = new BaseResponse<MODELKeHoachKetQua>();
        try
        {
            if (!_unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().GetAll(x => x.Id == request.DuAnId && !x.IsDeleted).Any()) throw new Exception("Chưa chọn dự án.");
            if (request.GiaiDoanId is Guid gd && !_unitOfWork.GetRepository<DM_GIAIDOANDUAN>().GetAll(x => x.Id == gd && !x.IsDeleted).Any()) throw new Exception("Giai đoạn không còn dùng.");
            var muc = request.Muc ?? new(); if (muc.Count == 0) throw new Exception("Kế hoạch chưa có việc nào."); if (muc.Sum(x => 1 + (request.TachBuoc ? x.Buoc.Count : 0)) > KH_TOI_DA) throw new Exception($"Mỗi lần giao tối đa {KH_TOI_DA} việc.");
            var nguoiIds = muc.SelectMany(x => new[] { x.NguoiThucHienId, x.NguoiKiemTraId }).Where(x => x.HasValue).Select(x => x!.Value).Distinct().ToList();
            var coNguoi = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && x.IsActived && nguoiIds.Contains(x.Id)).Select(x => new { x.Id, x.UserName }).ToList();
            for (var i = 0; i < muc.Count; i++)
            {
                var x = muc[i]; var dong = $"Dòng {i + 1}"; x.Ten = (x.Ten ?? "").Trim();
                if (x.Ten.Length == 0) throw new Exception(dong + ": chưa nhập tên công việc.");
                if (x.Ten.Length > 500) throw new Exception(dong + ": tên công việc quá 500 ký tự.");
                if (x.TuNgay.HasValue && x.DenNgay.HasValue && x.DenNgay.Value.Date < x.TuNgay.Value.Date) throw new Exception($"{dong}, {x.Ten}: hạn trước ngày bắt đầu.");
                if (x.Gio is < 0 or > 5000) throw new Exception($"{dong}, {x.Ten}: số giờ không hợp lệ.");
                if (x.NguoiThucHienId is Guid t && coNguoi.All(n => n.Id != t)) throw new Exception($"{dong}, {x.Ten}: người làm không còn hoạt động.");
                if (x.NguoiKiemTraId is Guid k && coNguoi.All(n => n.Id != k)) throw new Exception($"{dong}, {x.Ten}: người kiểm tra không còn hoạt động.");
                x.Buoc = x.Buoc.Select(b => (b ?? "").Trim()).Where(b => b.Length > 0).ToList();
            }

            var repo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>(); var user = CurrentUser; var now = DateTime.Now; var toi = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == user && !x.IsDeleted)?.Id;
            var cu = repo.GetAll(x => !x.IsDeleted && x.DuAnId == request.DuAnId).Select(x => new { x.Id, x.TenCongViec, x.ParentId }).ToList();
            var tenCha = cu.ToDictionary(x => x.Id, x => KhChuan(x.TenCongViec));
            var daCo = cu.Select(x => (x.ParentId is Guid p ? tenCha.GetValueOrDefault(p, "") : "") + "|" + KhChuan(x.TenCongViec)).ToHashSet();
            var nhomCu = cu.Where(x => x.ParentId == null).GroupBy(x => KhChuan(x.TenCongViec)).ToDictionary(g => g.Key, g => g.First().Id);
            var kq = new MODELKeHoachKetQua(); var stt = 0; var nhom = new Dictionary<string, (Guid Id, DUAN_QUANLYCONGVIEC? E)>();
            static string Html(string t) => System.Net.WebUtility.HtmlEncode(t).Replace("\n", "<br>");
            DUAN_QUANLYCONGVIEC Tao(string ten, Guid? cha, MODELKeHoachViec? x, string? ghiChu)
            {
                // Ngày tạo lệch nhau một chút để giữ đúng thứ tự trong kế hoạch
                var tao = now.AddMilliseconds(10 * ++stt); var nguoi = x?.NguoiThucHienId;
                var e = new DUAN_QUANLYCONGVIEC { Id = Guid.NewGuid(), DuAnId = request.DuAnId, GiaiDoanId = request.GiaiDoanId, ParentId = cha, TenCongViec = ten.Length > 500 ? ten[..497] + "..." : ten, GhiChu = ghiChu, NguoiThucHienId = nguoi, NguoiKiemTraId = x?.NguoiKiemTraId, AssignTo = x?.NguoiKiemTraId ?? nguoi, SenderId = toi, TrangThaiId = nguoi.HasValue ? VIEC_DAGIAO : VIEC_MOI, DuKienTuNgay = x?.TuNgay?.Date, DuKienDenNgay = x?.DenNgay?.Date, GioCongDuKien = x?.Gio, TienDo = 0, SoGioThucTe = 0, IsKeHoach = 1, IsXacNhan = false, NgayTao = tao, NguoiTao = user, NgaySua = tao, NguoiSua = user, IsActived = true, IsDeleted = false };
                repo.Add(e); return e;
            }
            foreach (var x in muc)
            {
                var tenNhom = request.NhomLaCha ? (x.Nhom ?? "").Trim() : ""; var khoaNhom = KhChuan(tenNhom);
                if (!daCo.Add(khoaNhom + "|" + KhChuan(x.Ten))) { kq.BoQua.Add(x.Ten); continue; }
                Guid? cha = null;
                if (khoaNhom.Length > 0)
                {
                    if (!nhom.TryGetValue(khoaNhom, out var n)) { if (nhomCu.TryGetValue(khoaNhom, out var idCu)) n = (idCu, null); else { var e = Tao(tenNhom, null, null, null); n = (e.Id, e); kq.SoNhom++; } nhom[khoaNhom] = n; }
                    cha = n.Id;
                    // Nhóm mới lấy khoảng ngày bao trùm các việc bên trong
                    if (n.E != null) { if (x.TuNgay?.Date < (n.E.DuKienTuNgay ?? DateTime.MaxValue)) n.E.DuKienTuNgay = x.TuNgay!.Value.Date; if (x.DenNgay?.Date > (n.E.DuKienDenNgay ?? DateTime.MinValue)) n.E.DuKienDenNgay = x.DenNgay!.Value.Date; }
                }
                var gc = string.Join("", new[] { !request.NhomLaCha && !string.IsNullOrWhiteSpace(x.Nhom) ? "<p><b>" + Html(x.Nhom.Trim()) + "</b></p>" : null, string.IsNullOrWhiteSpace(x.TacNhan) ? null : "<p>Tác nhân: " + Html(x.TacNhan.Trim()) + "</p>", string.IsNullOrWhiteSpace(x.MucDo) ? null : "<p>Mức độ: " + Html(x.MucDo.Trim()) + "</p>", string.IsNullOrWhiteSpace(x.MoTa) ? null : "<p>" + Html(x.MoTa.Trim()) + "</p>", !request.TachBuoc && x.Buoc.Count > 0 ? "<ol>" + string.Concat(x.Buoc.Select(b => "<li>" + Html(b) + "</li>")) + "</ol>" : null }.Where(t => t != null));
                var v = Tao(x.Ten, cha, x, gc.Length == 0 ? null : gc); kq.Them++;
                if (request.TachBuoc) foreach (var b in x.Buoc) { Tao(b, v.Id, new MODELKeHoachViec { NguoiThucHienId = x.NguoiThucHienId, NguoiKiemTraId = x.NguoiKiemTraId, TuNgay = x.TuNgay, DenNgay = x.DenNgay, Gio = x.Gio is double gg && gg > 0 ? Math.Round(gg / x.Buoc.Count, 2) : null }, b.Length > 500 ? "<p>" + Html(b) + "</p>" : null); kq.SoBuoc++; }
                if (x.NguoiThucHienId is Guid ai) kq.Giao[ai] = kq.Giao.GetValueOrDefault(ai) + 1;
            }
            _unitOfWork.Commit();
            response.Data = kq;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }
    #endregion

    public BaseResponse<List<MODELCombobox>> GetAllTrangThaiComboBox(GetAllRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_QUANLYDUAN_TRANGTHAI>()
            .GetAll()
            .OrderBy(x => x.Id);

        response.Data = data
            .Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString()
            })
            .ToList();

        return response;
    }
}
