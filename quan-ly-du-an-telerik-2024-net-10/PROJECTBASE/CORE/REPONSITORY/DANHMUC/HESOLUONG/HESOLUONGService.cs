using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.HESOLUONG.Dtos;
using MODELS.DANHMUC.HESOLUONG.Requests;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.DANHMUC.HESOLUONG
{
    [RegisterClassAsTransient]
    public class HESOLUONGService : IHESOLUONGService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;

        public HESOLUONGService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        // GET LIST
        public BaseResponse<GetListPagingResponse> GetList(GetListHeSoLuongRequest request)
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
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iChucDanhId", request.ChucDanhId),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELHeSoLuong>()
                    .ExcuteStoredProcedure("sp_DM_HESOLUONG_GetListPaging", parameters)
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = Convert.ToInt32(iTotalRow.Value)
                };

                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // GET BY ID
        public BaseResponse<MODELHeSoLuong> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELHeSoLuong>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HESOLUONG>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");

                var result = _mapper.Map<MODELHeSoLuong>(data);

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // GET BY POST (INSERT/UPDATE)
        public BaseResponse<PostHeSoLuongRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostHeSoLuongRequest>();
            try
            {
                var result = new PostHeSoLuongRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HESOLUONG>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostHeSoLuongRequest>(data);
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

        // INSERT
        public BaseResponse<MODELHeSoLuong> Insert(PostHeSoLuongRequest request)
        {
            var response = new BaseResponse<MODELHeSoLuong>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HESOLUONG>()
                    .GetAll(x => x.ChucDanhId == request.ChucDanhId && x.BacLuong == request.BacLuong && !x.IsDeleted);
                if (checkExist.Any())
                {
                    throw new Exception("Bậc lương của chức danh này đã tồn tại trong hệ thống");
                }

                var add = _mapper.Map<ENTITIES.DBContent.DM_HESOLUONG>(request);
                add.Id = request.Id != Guid.Empty ? request.Id : Guid.NewGuid();
                add.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HESOLUONG>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELHeSoLuong>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // UPDATE
        public BaseResponse<MODELHeSoLuong> Update(PostHeSoLuongRequest request)
        {
            var response = new BaseResponse<MODELHeSoLuong>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HESOLUONG>()
                    .GetAll(x => x.ChucDanhId == request.ChucDanhId && x.BacLuong == request.BacLuong && !x.IsDeleted && x.Id != request.Id);
                if (checkExist.Any())
                {
                    throw new Exception("Bậc lương của chức danh này đã tồn tại trong hệ thống");
                }

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HESOLUONG>().Find(x => x.Id == request.Id);
                if (update == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }

                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name;
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HESOLUONG>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELHeSoLuong>(update);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // DELETE LIST
        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HESOLUONG>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HESOLUONG>().Update(delete);
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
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
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetListHeSoLuongRequest? request = null)
        {
            var response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iChucDanhId", request.ChucDanhId),
                };

                var result = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_DM_HESOLUONG_GetAllCombobox", parameters)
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
    }
}
