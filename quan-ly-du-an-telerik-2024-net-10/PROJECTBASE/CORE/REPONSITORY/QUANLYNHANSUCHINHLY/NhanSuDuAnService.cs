using Aspose.Pdf;
using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.CONGVIEC.Dtos;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Dtos;
using MODELS.DUAN.KeHoachChiPhi.Dtos;
using MODELS.DUAN.QUANLYVANBAN.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using MODELS.QUANLYNHANSUCHINHLY.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.QUANLYNHANSUCHINHLY
{
    [RegisterClassAsTransient]
    public class NhanSuDuAnService: INhanSuDuAnService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;
        public NhanSuDuAnService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper,
            IWebHostEnvironment webHostEnvironment
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }
        public BaseResponse<GetListPagingResponse> NhanSuDuAnGetList(GetThongTinNhanSuRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iPhongBanId", request.PhongBanId.HasValue ? request.PhongBanId : DBNull.Value),
                    new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELThongTinNhanSu>().ExcuteStoredProcedure("sp_THONGTINNHANSUCHINHLY_GetListPaging", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);

                response.Data = resposeData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<GetListPagingResponse> NhanSuDuAnCongViecGetList(GetThongTinNhanSu_CongViecRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELCongViec>().ExcuteStoredProcedure("sp_THONGTINNHANSUCHINHLY_CONGVIEC_GetListPaging", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);

                response.Data = resposeData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<List<MODELNhanSuDuAn_CongViec>> GetCongViecByNhanSu(GetByPostRequest request)
        {
            var response = new BaseResponse<List<MODELNhanSuDuAn_CongViec>>();

            try
            {
                var nhansu = _unitOfWork
                    .GetRepository<ENTITIES.DBContent.NHANSUCHINHLY>()
                    .Find(x => x.NhanSuId == request.Id && x.DuAnId == request.DuAnId && !x.IsDeleted);

                var data = _unitOfWork
                    .GetRepository<ENTITIES.DBContent.NHANSUCHINHLY_CONGVIEC>()
                    .GetAll(x => x.NhanSuChinhLyId == (nhansu != null ? nhansu.Id : null) && !x.IsDeleted)
                    .ToList();
                
                var result = data.Select(x => new MODELNhanSuDuAn_CongViec
                {
                    Id = (Guid)x.CongViecId,
                    NhanSuChinhLyId = x.NhanSuChinhLyId,
                    CongViecId = x.CongViecId,
                    NgayApDung = x.NgayApDung,
                    MucCongMin = x.MucCong,
                    DinhMuc = x.DinhMuc,
                    DonVi = x.DonVi,
                    DonVi_GioCong = x.DonVi_GioCong
                }).ToList();

                response.Data = result;
                response.Error = false;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<List<MODELNhanSuDuAn_NoiLamViec>> GetNoiLamViecByNhanSu(GetByPostRequest request)
        {
            var response = new BaseResponse<List<MODELNhanSuDuAn_NoiLamViec>>();

            try
            {
                var nhansu = _unitOfWork
                    .GetRepository<ENTITIES.DBContent.NHANSUCHINHLY>()
                    .Find(x => x.NhanSuId == request.Id && x.DuAnId == request.DuAnId && !x.IsDeleted);

                var data = _unitOfWork
                    .GetRepository<ENTITIES.DBContent.NHANSUCHINHLY_NOILAMVIEC>()
                    .GetAll(x => x.NhanSuChinhLyId == (nhansu != null ? nhansu.Id : null) && !x.IsDeleted)
                    .ToList();
                
                var result = data.Select(t => new MODELNhanSuDuAn_NoiLamViec
                {
                    NoiLamViecId = (Guid)t.NoiLamViecId,
                    NoiLamViec = _unitOfWork.GetRepository<DM_NOILAMVIECCHINHLY>().Find(x => x.Id == (Guid)t.NoiLamViecId).TenGoi,
                }).ToList();

                response.Data = result;
                response.Error = false;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<MODELNhanSuDuAn> InsertOrUpdate(PostListDataChinhLyRequest request)
        {
            var response = new BaseResponse<MODELNhanSuDuAn>();
            try
            {
                foreach (var dataNhanSu in request.ListDataNhanSuChinhLys)
                {
                    var checkdataNhanSu = _unitOfWork.GetRepository<NHANSUCHINHLY>().Find(x => x.NhanSuId == dataNhanSu.NhanSuId && x.DuAnId == dataNhanSu.DuAnId && !x.IsDeleted);
                    if (checkdataNhanSu == null)
                    {
                        NHANSUCHINHLY add = new NHANSUCHINHLY();
                        add.Id = Guid.NewGuid();
                        add.DuAnId = dataNhanSu.DuAnId;
                        add.PhongBanId = dataNhanSu.PhongBanId;
                        add.NhanSuId = dataNhanSu.NhanSuId;
                        add.HeSoOT = dataNhanSu.HeSoOT;   // 04/12/2026: quy tắc tiền thống nhất với sổ SHSL (null = 1,3)
                        add.HeSoCN = dataNhanSu.HeSoCN;

                        add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                        add.NgayTao = DateTime.Now;
                        add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        add.NgaySua = DateTime.Now;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSUCHINHLY>().Add(add);

                        foreach (var dataCongViec in request.ListDataNhanSuChinhLy_CongViecs)
                        {
                            NHANSUCHINHLY_CONGVIEC addCongViec = new NHANSUCHINHLY_CONGVIEC();
                            addCongViec.Id = Guid.NewGuid();
                            addCongViec.NhanSuChinhLyId = add.Id;
                            addCongViec.CongViecId = dataCongViec.Id;
                            addCongViec.MucCong = dataCongViec.MucCongMin;
                            addCongViec.NgayApDung = dataCongViec.NgayApDung;
                            addCongViec.DinhMuc = dataCongViec.DinhMuc;
                            addCongViec.DonVi = dataCongViec.DonVi;
                            addCongViec.DonVi_GioCong = dataCongViec.DonVi_GioCong;

                            addCongViec.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                            addCongViec.NgayTao = DateTime.Now;
                            addCongViec.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                            addCongViec.NgaySua = DateTime.Now;
                            _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSUCHINHLY_CONGVIEC>().Add(addCongViec);
                        }

                        foreach (var noilamviec in request.ListDataNoiLamViecId)
                        {
                            NHANSUCHINHLY_NOILAMVIEC addNoiLamViec = new NHANSUCHINHLY_NOILAMVIEC();
                            addNoiLamViec.Id = Guid.NewGuid();
                            addNoiLamViec.NhanSuChinhLyId = add.Id;
                            addNoiLamViec.NoiLamViecId = noilamviec;

                            addNoiLamViec.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                            addNoiLamViec.NgayTao = DateTime.Now;
                            addNoiLamViec.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                            addNoiLamViec.NgaySua = DateTime.Now;
                            _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSUCHINHLY_NOILAMVIEC>().Add(addNoiLamViec);
                        }
                    }
                    else
                    {
                        checkdataNhanSu.DuAnId = dataNhanSu.DuAnId;
                        checkdataNhanSu.PhongBanId = dataNhanSu.PhongBanId;
                        if (dataNhanSu.HeSoOT != null) checkdataNhanSu.HeSoOT = dataNhanSu.HeSoOT;   // để trống = giữ hệ số đang có
                        if (dataNhanSu.HeSoCN != null) checkdataNhanSu.HeSoCN = dataNhanSu.HeSoCN;

                        checkdataNhanSu.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        checkdataNhanSu.NgaySua = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSUCHINHLY>()
                            .Update(checkdataNhanSu);

                        var nguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        var ngaySua = DateTime.Now;

                        #region Công việc
                        // Danh sách công việc từ Request
                        var listCongViecRequest = request.ListDataNhanSuChinhLy_CongViecs ?? new List<PostNhanSuDuAn_CongViecRequest>();

                        // Lấy danh sách ID công việc được gửi lên
                        var listCongViecIdRequest = listCongViecRequest
                            .Select(x => x.Id)
                            .ToHashSet();

                        // Lấy danh sách công việc hiện có trong DB của nhân sự này
                        var listCongViecDB = _unitOfWork
                            .GetRepository<NHANSUCHINHLY_CONGVIEC>()
                            .GetAll(x =>
                                x.NhanSuChinhLyId == checkdataNhanSu.Id &&
                                !x.IsDeleted
                            )
                            .ToList();

                        // 1. Xóa những công việc có trong DB nhưng không có trong Request
                        foreach (var congViecDB in listCongViecDB)
                        {
                            if (!listCongViecIdRequest.Contains((Guid)congViecDB.CongViecId))
                            {
                                congViecDB.IsDeleted = true;
                                congViecDB.NguoiXoa = nguoiSua;
                                congViecDB.NgayXoa = ngaySua;

                                _unitOfWork
                                    .GetRepository<NHANSUCHINHLY_CONGVIEC>()
                                    .Update(congViecDB);
                            }
                        }

                        // 2. Thêm mới hoặc cập nhật công việc có trong Request
                        foreach (var dataCongViec in listCongViecRequest)
                        {
                            var checkDataCongViec = listCongViecDB.FirstOrDefault(x =>
                                x.CongViecId == dataCongViec.Id
                            );

                            if (checkDataCongViec == null)
                            {
                                var addCongViec = new NHANSUCHINHLY_CONGVIEC
                                {
                                    Id = Guid.NewGuid(),
                                    NhanSuChinhLyId = checkdataNhanSu.Id,
                                    CongViecId = dataCongViec.Id,
                                    MucCong = dataCongViec.MucCongMin,
                                    NgayApDung = dataCongViec.NgayApDung,
                                    DinhMuc = dataCongViec.DinhMuc,
                                    DonVi = dataCongViec.DonVi,
                                    DonVi_GioCong = dataCongViec.DonVi_GioCong,

                                    NguoiTao = nguoiSua,
                                    NgayTao = ngaySua,
                                    NguoiSua = nguoiSua,
                                    NgaySua = ngaySua
                                };

                                _unitOfWork
                                    .GetRepository<NHANSUCHINHLY_CONGVIEC>()
                                    .Add(addCongViec);
                            }
                            else
                            {
                                checkDataCongViec.MucCong = dataCongViec.MucCongMin;
                                checkDataCongViec.NgayApDung = dataCongViec.NgayApDung;
                                checkDataCongViec.DinhMuc = dataCongViec.DinhMuc;
                                checkDataCongViec.DonVi = dataCongViec.DonVi;
                                checkDataCongViec.DonVi_GioCong = dataCongViec.DonVi_GioCong;

                                checkDataCongViec.NguoiSua = nguoiSua;
                                checkDataCongViec.NgaySua = ngaySua;

                                _unitOfWork
                                    .GetRepository<NHANSUCHINHLY_CONGVIEC>()
                                    .Update(checkDataCongViec);
                            }
                        }
                        #endregion

                        #region Nơi làm việc
                        // Danh sách công việc từ Request
                        var listNoiLamViecIdRequest = request.ListDataNoiLamViecId;

                        // Lấy danh sách công việc hiện có trong DB của nhân sự này
                        var listNoiLamViecDB = _unitOfWork
                            .GetRepository<NHANSUCHINHLY_NOILAMVIEC>()
                            .GetAll(x =>
                                x.NhanSuChinhLyId == checkdataNhanSu.Id &&
                                !x.IsDeleted
                            )
                            .ToList();

                        // 1. Xóa những nơi làm việc có trong DB nhưng không có trong Request
                        foreach (var noilamviecDB in listNoiLamViecDB)
                        {
                            if (!listNoiLamViecIdRequest.Contains((Guid)noilamviecDB.NoiLamViecId))
                            {
                                noilamviecDB.IsDeleted = true;
                                noilamviecDB.NguoiXoa = nguoiSua;
                                noilamviecDB.NgayXoa = ngaySua;

                                _unitOfWork
                                    .GetRepository<NHANSUCHINHLY_NOILAMVIEC>()
                                    .Update(noilamviecDB);
                            }
                        }

                        // 2. Thêm mới hoặc cập nhật công việc có trong Request
                        foreach (var noilamviecId in listNoiLamViecIdRequest)
                        {
                            var checkDataNoiLamViec = listNoiLamViecDB.FirstOrDefault(x =>
                                x.NoiLamViecId == noilamviecId
                            );

                            if (checkDataNoiLamViec == null)
                            {
                                var addNoiLamViec = new NHANSUCHINHLY_NOILAMVIEC
                                {
                                    Id = Guid.NewGuid(),
                                    NhanSuChinhLyId = checkdataNhanSu.Id,
                                    NoiLamViecId = noilamviecId,

                                    NguoiTao = nguoiSua,
                                    NgayTao = ngaySua,
                                    NguoiSua = nguoiSua,
                                    NgaySua = ngaySua
                                };

                                _unitOfWork
                                    .GetRepository<NHANSUCHINHLY_NOILAMVIEC>()
                                    .Add(addNoiLamViec);
                            }
                            else
                            {
                                checkDataNoiLamViec.NguoiSua = nguoiSua;
                                checkDataNoiLamViec.NgaySua = ngaySua;

                                _unitOfWork
                                    .GetRepository<NHANSUCHINHLY_NOILAMVIEC>()
                                    .Update(checkDataNoiLamViec);
                            }
                        }
                        #endregion
                    }
                }
                _unitOfWork.Commit();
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
