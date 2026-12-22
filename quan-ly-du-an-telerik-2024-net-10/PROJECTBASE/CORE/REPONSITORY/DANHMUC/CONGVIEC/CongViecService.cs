using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.CONGVIEC.Dtos;
using MODELS.DANHMUC.CONGVIEC.Requests;

namespace REPONSITORY.DANHMUC.CONGVIEC
{
    [RegisterClassAsTransient]
    public class CongViecService : ICongViecService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public CongViecService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        // Lấy danh sách phân trang
        public BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request)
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
                    new SqlParameter("@iTextSearch", request.TextSearch ?? (object)DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELCongViec>().ExcuteStoredProcedure("sp_DM_CONGVIEC_GetListPaging", parameters).ToList();
                GetListPagingResponse responseData = new GetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);

                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // Lấy thông tin theo Id
        public BaseResponse<MODELCongViec> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELCongViec>();
            try
            {
                var result = new MODELCongViec();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIEC>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELCongViec>(data);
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

        // Lấy thông tin phục vụ popup thêm/sửa
        public BaseResponse<PostCongViecRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostCongViecRequest>();
            try
            {
                var result = new PostCongViecRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIEC>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostCongViecRequest>(data);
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

        // Thêm mới
        public BaseResponse<MODELCongViec> Insert(PostCongViecRequest request)
        {
            var response = new BaseResponse<MODELCongViec>();
            try
            {
                var checkIn = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIEC>().GetAll(p => !p.IsDeleted && p.Ma == request.Ma);

                if (checkIn.Any())
                {
                    throw new Exception("Mã công việc đã tồn tại, vui lòng kiểm tra lại!");
                }

                var add = _mapper.Map<ENTITIES.DBContent.DM_CONGVIEC>(request);
                add.Id = Guid.NewGuid();
                add.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name;
                add.NgaySua = DateTime.Now;
                add.IsDeleted = false;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIEC>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELCongViec>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // Cập nhật
        public BaseResponse<MODELCongViec> Update(PostCongViecRequest request)
        {
            var response = new BaseResponse<MODELCongViec>();
            try
            {
                var checkDup = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIEC>().GetAll(p => p.Id != request.Id && !p.IsDeleted && p.Ma == request.Ma);
                if (checkDup.Any())
                {
                    throw new Exception("Mã công việc bị trùng lặp, vui lòng kiểm tra lại!");
                }

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIEC>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (update == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu cần cập nhật");
                }

                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name;
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIEC>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELCongViec>(update);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // Xóa nhiều bản ghi
        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIEC>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIEC>().Update(delete);
                    }
                    else
                    {
                        throw new Exception("Dữ liệu không tồn tại");
                    }
                }
                _unitOfWork.Commit();
                response.Data = string.Join(',', request.Ids);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIEC>().GetAll(x => !x.IsDeleted).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }
    }
}
