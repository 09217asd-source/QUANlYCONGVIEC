using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.NGHIPHEP.Dtos;
using MODELS.QUANLYNHANSU.NGHIPHEP.Requests;

namespace REPONSITORY.QUANLYNHANSU.NGHIPHEP
{
    [RegisterClassAsTransient]
    public class NGHIPHEPService : INGHIPHEPService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public NGHIPHEPService(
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
        public BaseResponse<GetListPagingResponse> GetList(POSTNghiPhepGetListPagingRequest request)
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
                    new SqlParameter("@iLoaiPhepId", request.LoaiPhepId),
                    new SqlParameter("@iTrangThaiDuyetId", request.TrangThaiDuyetId),
                    new SqlParameter("@iUserId", currentUserId),
                    new SqlParameter("@iXuLyCongViec", request.XuLyCongViec),

                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELNghiPhepGetListPaging>().ExcuteStoredProcedure("sp_NS_NGHIPHEP_GetListPaging", parameters).ToList();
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
        public BaseResponse<MODELNghiPhep> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELNghiPhep>();
            try
            {
                var result = new MODELNghiPhep();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELNghiPhep>(data);
                    var resultThoiGianNghiConLai = GetThoiGianNghiConLai(new POSTGetThoiGianNghiConLaiRequest { Id = result.UserId });
                    if (!resultThoiGianNghiConLai.Error && resultThoiGianNghiConLai.Data != null)
                    {
                        result.ThoiGianNghiConLais = resultThoiGianNghiConLai.Data;
                    }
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
        public BaseResponse<POSTNghiPhepRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<POSTNghiPhepRequest>();
            try
            {
                var result = new POSTNghiPhepRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                    result.TuNgay = DateTime.Now;
                    result.DenNgay = DateTime.Now;

                    var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;
                    var resultThoiGianNghiConLai = GetThoiGianNghiConLai(new POSTGetThoiGianNghiConLaiRequest { Id = Guid.Parse(currentUserId) });
                    if (!resultThoiGianNghiConLai.Error && resultThoiGianNghiConLai.Data != null)
                    {
                        result.ThoiGianNghiConLais = resultThoiGianNghiConLai.Data;
                    }
                }
                else
                {
                    result = _mapper.Map<POSTNghiPhepRequest>(data);
                    var resultThoiGianNghiConLai = GetThoiGianNghiConLai(new POSTGetThoiGianNghiConLaiRequest { Id = result.UserId });
                    if (!resultThoiGianNghiConLai.Error && resultThoiGianNghiConLai.Data != null)
                    {
                        result.ThoiGianNghiConLais = resultThoiGianNghiConLai.Data;
                    }
                    var taikhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == result.UserId);
                    if (data != null)
                    {
                        result.NguoiQuanLyId = taikhoan.NguoiQuanLyId;
                    }
                    result.IsEdit = true;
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
        public BaseResponse<MODELNghiPhep> Insert(POSTNghiPhepRequest request)
        {
            var response = new BaseResponse<MODELNghiPhep>();
            try
            {
                var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

                #region Validate
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>()
                    .GetAll(x =>
                        !x.IsDeleted
                        && x.UserId == Guid.Parse(currentUserId)
                        && (
                            (request.TuNgay >= x.TuNgay && request.TuNgay <= x.DenNgay)
                            || (request.DenNgay >= x.TuNgay && request.DenNgay <= x.DenNgay)
                            || (request.TuNgay <= x.TuNgay && request.DenNgay >= x.DenNgay)
                        )
                        && x.TrangThaiDuyetId != 3
                    );

                if (checkExist.Any())
                {
                    throw new Exception("Đã tồn tại đơn nghỉ phép vào thời gian này");
                }

                // Kiểm tra số giờ nghỉ có vượt quá số giờ nghỉ còn lại không
                var resultThoiGianNghiConLai = GetThoiGianNghiConLai(new POSTGetThoiGianNghiConLaiRequest { Id = Guid.Parse(currentUserId) });
                if (!resultThoiGianNghiConLai.Error && resultThoiGianNghiConLai.Data != null)
                {
                    var thoiGianNghiConLai = resultThoiGianNghiConLai.Data.FirstOrDefault(x => x.Id == request.LoaiPhepId);
                    if (thoiGianNghiConLai != null)
                    {
                        if ((request.GioHuongLuong + request.GioKhongHuongLuong) > thoiGianNghiConLai.ConLai)
                        {
                            throw new Exception("Số giờ nghỉ vượt quá số giờ nghỉ còn lại");
                        }
                    }
                    else
                    {
                        throw new Exception("Loại phép không hợp lệ");
                    }
                }
                else
                {
                    throw new Exception("Không lấy được thông tin thời gian nghỉ còn lại");
                }
                #endregion

                var add = _mapper.Map<ENTITIES.DBContent.NS_NGHIPHEP>(request);
                add.UserId = Guid.Parse(currentUserId);
                add.TrangThaiDuyetId = 0;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELNghiPhep>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELNghiPhep> Update(POSTNghiPhepRequest request)
        {
            var response = new BaseResponse<MODELNghiPhep>();
            try
            {
                var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

                #region Validate
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>()
                    .GetAll(x =>
                        !x.IsDeleted
                        && x.UserId == Guid.Parse(currentUserId)
                        && (
                            (request.TuNgay >= x.TuNgay && request.TuNgay <= x.DenNgay)
                            || (request.DenNgay >= x.TuNgay && request.DenNgay <= x.DenNgay)
                            || (request.TuNgay <= x.TuNgay && request.DenNgay >= x.DenNgay)
                        )
                        && x.Id != request.Id
                        && x.TrangThaiDuyetId != 3
                    );

                if (checkExist.Any())
                {
                    throw new Exception("Đã tồn tại đơn nghỉ phép vào thời gian này");
                }

                // Kiểm tra số giờ nghỉ có vượt quá số giờ nghỉ còn lại không
                var resultThoiGianNghiConLai = GetThoiGianNghiConLai(new POSTGetThoiGianNghiConLaiRequest { Id = Guid.Parse(currentUserId), NghiPhepId = request.Id });
                if (!resultThoiGianNghiConLai.Error && resultThoiGianNghiConLai.Data != null)
                {
                    var thoiGianNghiConLai = resultThoiGianNghiConLai.Data.FirstOrDefault(x => x.Id == request.LoaiPhepId);
                    if (thoiGianNghiConLai != null)
                    {
                        if ((request.GioHuongLuong + request.GioKhongHuongLuong) > thoiGianNghiConLai.ConLai)
                        {
                            throw new Exception("Số giờ nghỉ vượt quá số giờ nghỉ còn lại");
                        }
                    }
                    else
                    {
                        throw new Exception("Loại phép không hợp lệ");
                    }
                }
                else
                {
                    throw new Exception("Không lấy được thông tin thời gian nghỉ còn lại");
                }
                #endregion

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    // Chỉ Update khi trạng thái duyệt = 0 (chưa gửi)
                    if (update.TrangThaiDuyetId != 0)
                    {
                        throw new Exception("Chỉ được phép sửa đơn khi trạng thái là Chưa gửi");
                    }

                    _mapper.Map(request, update);
                    update.UserId = Guid.Parse(currentUserId);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELNghiPhep>(update);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        if (delete.TrangThaiDuyetId != 3)
                        {
                            throw new Exception("Nghỉ phép đã duyệt không được xóa");
                        }

                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>().Update(delete);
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

        public BaseResponse<List<MODELThoiGianNghiConLai>> GetThoiGianNghiConLai(POSTGetThoiGianNghiConLaiRequest request)
        {
            var response = new BaseResponse<List<MODELThoiGianNghiConLai>>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iUserId", request.Id),
                    new SqlParameter("@iNghiPhepId", request.NghiPhepId)
                };
                var result = _unitOfWork.GetRepository<MODELThoiGianNghiConLai>().ExcuteStoredProcedure("sp_NS_NGHIPHEP_GetThoiGianNghiPhepConLai", parameters).ToList();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELNghiPhepExportWord> ExportWord(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELNghiPhepExportWord>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iNghiPhepId", request.Id),
                };
                var result = _unitOfWork.GetRepository<MODELNghiPhepExportWord>()
                    .ExcuteStoredProcedure("sp_NS_NGHIPHEP_GetDataToExportWord", parameters)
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
                var donduyet = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>().Find(x => x.Id == request.Id);
                if (donduyet != null)
                {
                    // Trạng thái duyệt = 1 (chờ duyệt)
                    donduyet.TrangThaiDuyetId = 1;
                    donduyet.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    donduyet.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>().Update(donduyet);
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

        public BaseResponse<string> UpdateTrangThaiDuyetForList(PostNghiPhepUpdateTrangThaiDuyetForListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var data = _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>().Find(x => x.Id == id);
                    if (data != null)
                    {
                        data.TrangThaiDuyetId = request.TrangThaiDuyetId;
                        data.NguoiDuyet = _contextAccessor.HttpContext.User.Identity.Name;
                        data.NgayDuyet = DateTime.Now;
                        data.GhiChuDuyet = request.GhiChuDuyet;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NS_NGHIPHEP>().Update(data);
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

        public BaseResponse<bool> UpdateTrangThaiDuyetForAll(PostNghiPhepUpdateTrangThaiDuyetForAllRequest request)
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
                    new SqlParameter("@iLoaiPhepId", request.LoaiPhepId),
                    new SqlParameter("@iTrangThaiDuyetId", request.TrangThaiDuyetId),
                    new SqlParameter("@iUserId", currentUserId),
                    new SqlParameter("@iTextSearch", !string.IsNullOrEmpty(request.TextSearch) ? request.TextSearch : DBNull.Value),
                    oStatus
                };

                _unitOfWork.GetRepository<object>().ExcuteStoredProcedure("sp_NS_NGHIPHEP_UpdateTrangThaiDuyetForAll", parameters);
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
