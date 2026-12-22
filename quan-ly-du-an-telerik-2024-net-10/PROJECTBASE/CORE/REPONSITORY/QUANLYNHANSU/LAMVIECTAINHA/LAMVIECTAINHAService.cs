using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.LAMVIECTAINHA.Dtos;
using MODELS.QUANLYNHANSU.LAMVIECTAINHA.Requests;

namespace REPONSITORY.QUANLYNHANSU.LAMVIECTAINHA
{
    [RegisterClassAsTransient]
    public class LAMVIECTAINHAService : ILAMVIECTAINHAService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public LAMVIECTAINHAService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        //GET LIST
        public BaseResponse<GetListPagingResponse> GetList(POSTLamViecTaiNhaGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? (object)request.TuNgay.Value : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? (object)request.DenNgay.Value : DBNull.Value),
                    new SqlParameter("@iTrangThaiDuyetId", request.TrangThaiDuyetId),
                    new SqlParameter("@iUserId", currentUserId),
                    new SqlParameter("@iXuLyCongViec", request.XuLyCongViec),

                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELLamViecTaiNhaGetListPaging>().ExcuteStoredProcedure("sp_NS_LAMVIECTAINHAN_GetListPaging", parameters).ToList();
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

        //GET BY ID
        public BaseResponse<MODELLamViecTaiNha> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELLamViecTaiNha>();
            try
            {
                var result = new MODELLamViecTaiNha();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELLamViecTaiNha>(data);
                    var taikhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == result.UserId);
                    if (data != null)
                    {
                        result.NguoiQuanLyId = taikhoan.NguoiQuanLyId;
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

        //GET BY POST (INSERT/UPDATE)
        public BaseResponse<POSTLamViecTaiNhaRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<POSTLamViecTaiNhaRequest>();
            try
            {
                var result = new POSTLamViecTaiNhaRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                    result.ThoiGian = DateTime.Now;
                }
                else
                {
                    result = _mapper.Map<POSTLamViecTaiNhaRequest>(data);
                    result.IsEdit = true;
                    var taikhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == result.UserId);
                    if (data != null)
                    {
                        result.NguoiQuanLyId = taikhoan.NguoiQuanLyId;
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

        //INSERT
        public BaseResponse<MODELLamViecTaiNha> Insert(POSTLamViecTaiNhaRequest request)
        {
            var response = new BaseResponse<MODELLamViecTaiNha>();
            try
            {
                var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

                #region Validate
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>()
                    .GetAll(x =>
                        !x.IsDeleted
                        && x.UserId == Guid.Parse(currentUserId)
                        && request.ThoiGian.Date == x.ThoiGian.Date
                        && x.TrangThaiDuyetId != 3
                    );

                if (checkExist.Any())
                {
                    throw new Exception("Đã tồn tại đơn xin phép vào thời gian này");
                }
                #endregion

                var add = _mapper.Map<ENTITIES.DBContent.NS_LAMVIECTAINHA>(request);
                add.UserId = Guid.Parse(currentUserId);
                add.TrangThaiDuyetId = 0;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELLamViecTaiNha>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELLamViecTaiNha> Update(POSTLamViecTaiNhaRequest request)
        {
            var response = new BaseResponse<MODELLamViecTaiNha>();
            try
            {
                var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

                #region Validate
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>()
                    .GetAll(x =>
                        !x.IsDeleted
                        && x.UserId == Guid.Parse(currentUserId)
                        && request.ThoiGian.Date == x.ThoiGian.Date
                        && x.Id != request.Id
                        && x.TrangThaiDuyetId != 3
                    );

                if (checkExist.Any())
                {
                    throw new Exception("Đã tồn tại đơn xin phép vào thời gian này");
                }
                #endregion

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    // Chỉ Update khi trạng thái duyệt = 0 (chưa duyệt)
                    if (update.TrangThaiDuyetId != 0)
                    {
                        throw new Exception("Chỉ được phép sửa đơn khi trạng thái là Chưa gửi");
                    }

                    _mapper.Map(request, update);
                    update.UserId = Guid.Parse(currentUserId);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELLamViecTaiNha>(update);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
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
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        if (delete.TrangThaiDuyetId != 0 && delete.TrangThaiDuyetId != 3)
                        {
                            throw new Exception("Chỉ được phép xóa đơn khi trạng thái là Chưa duyệt");
                        }

                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>().Update(delete);
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                _unitOfWork.Commit();
                response.Data = String.Join(',', request.Ids);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //EXPORT WORD
        public BaseResponse<MODELLamViecTaiNhaExportWord> ExportWord(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELLamViecTaiNhaExportWord>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iLamViecTaiNhaId", request.Id),
                };
                var result = _unitOfWork.GetRepository<MODELLamViecTaiNhaExportWord>()
                    .ExcuteStoredProcedure("sp_NS_LAMVIECTAINHA_GetDataToExportWord", parameters)
                    .FirstOrDefault();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        #region DUYỆT THÔNG TIN
        public BaseResponse<bool> GuiDuyet(GetByIdRequest request)
        {
            var response = new BaseResponse<bool>();
            try
            {
                var donduyet = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>().Find(x => x.Id == request.Id);
                if (donduyet != null)
                {
                    // Trạng thái duyệt = 1 (chờ duyệt)
                    donduyet.TrangThaiDuyetId = 1;
                    donduyet.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    donduyet.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>().Update(donduyet);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
                _unitOfWork.Commit();
                response.Data = true;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<string> UpdateTrangThaiDuyetForList(PostLamViecTaiNhaUpdateTrangThaiDuyetForListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var data = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>().Find(x => x.Id == id);
                    if (data != null)
                    {
                        data.TrangThaiDuyetId = request.TrangThaiDuyetId;
                        data.NguoiDuyet = _contextAccessor.HttpContext.User.Identity.Name;
                        data.NgayDuyet = DateTime.Now;
                        data.GhiChuDuyet = request.GhiChuDuyet;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NS_LAMVIECTAINHA>().Update(data);
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                _unitOfWork.Commit();
                response.Data = string.Join(",", request);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<bool> UpdateTrangThaiDuyetForAll(PostLamViecTaiNhaUpdateTrangThaiDuyetForAllRequest request)
        {
            var response = new BaseResponse<bool>();
            try
            {
                var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;
                SqlParameter oStatus = new SqlParameter()
                {
                    ParameterName = "@oStatus",
                    SqlDbType = System.Data.SqlDbType.Bit,
                    Direction = System.Data.ParameterDirection.Output
                };
                var parameters = new[]
                {
                    new SqlParameter("@iTrangThaiDuyetUpdateId", request.TrangThaiDuyetUpdateId),
                    new SqlParameter("@iGhiChuDuyet", !string.IsNullOrEmpty(request.GhiChuDuyet) ? request.GhiChuDuyet : DBNull.Value),
                    new SqlParameter("@iNguoiDuyet", _contextAccessor.HttpContext.User.Identity.Name),

                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? (object)request.TuNgay.Value : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? (object)request.DenNgay.Value : DBNull.Value),
                    new SqlParameter("@iTrangThaiDuyetId", request.TrangThaiDuyetId),
                    new SqlParameter("@iUserId", currentUserId),
                    new SqlParameter("@iTextSearch", !string.IsNullOrEmpty(request.TextSearch) ? request.TextSearch : DBNull.Value),
                    oStatus
                };

                _unitOfWork.GetRepository<object>().ExcuteStoredProcedure("sp_NS_LAMVIECTAINHA_UpdateTrangThaiDuyetForAll", parameters);
                response.Data = bool.Parse(oStatus.Value.ToString());
                return response;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
                return response;
            }
        }
        #endregion
    }
}
