using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.CHUCDANH.Dtos;
using MODELS.DANHMUC.CHUCDANH.Requests;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.DANHMUC.CHUCDANH
{
    [RegisterClassAsTransient]
    public class CHUCDANHService : ICHUCDANHService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;

        public CHUCDANHService(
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
        public BaseResponse<GetListPagingResponse> GetList(GetListChucDanhRequest request)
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
                    new SqlParameter("@iNhomChucDanhId", request.NhomChucDanhId),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELChucDanh>()
                    .ExcuteStoredProcedure("sp_DM_CHUCDANH_GetListPaging", parameters)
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
        public BaseResponse<MODELChucDanh> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELChucDanh>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCDANH>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");

                var result = _mapper.Map<MODELChucDanh>(data);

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
        public BaseResponse<PostChucDanhRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostChucDanhRequest>();
            try
            {
                var result = new PostChucDanhRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCDANH>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostChucDanhRequest>(data);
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
        public BaseResponse<MODELChucDanh> Insert(PostChucDanhRequest request)
        {
            var response = new BaseResponse<MODELChucDanh>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCDANH>().GetAll(x => x.TenGoi == request.TenGoi && !x.IsDeleted);
                if (checkExist.Any())
                {
                    throw new Exception("Chức danh đã tồn tại trong hệ thống");
                }

                var add = _mapper.Map<ENTITIES.DBContent.DM_CHUCDANH>(request);
                add.Id = request.Id != Guid.Empty ? request.Id : Guid.NewGuid();
                add.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCDANH>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELChucDanh>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // UPDATE
        public BaseResponse<MODELChucDanh> Update(PostChucDanhRequest request)
        {
            var response = new BaseResponse<MODELChucDanh>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCDANH>().GetAll(x => x.TenGoi == request.TenGoi && !x.IsDeleted && x.Id != request.Id);
                if (checkExist.Any())
                {
                    throw new Exception("Chức danh đã tồn tại trong hệ thống");
                }

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCDANH>().Find(x => x.Id == request.Id);
                if (update == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }

                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name;
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCDANH>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELChucDanh>(update);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCDANH>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCDANH>().Update(delete);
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
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox()
        {
            var response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCDANH>()
                    .GetAll(x => x.IsActived && !x.IsDeleted)
                    .OrderBy(x => x.TenGoi)
                    .ToList();

                response.Data = data.Select(x => new MODELCombobox
                {
                    Text = x.TenGoi,
                    Value = x.Id.ToString()
                }).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // GET ALL FOR COMBOBOX GROUP THEO NHOM CHUC DANH
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox_GroupNhomChucDanh(GetAllChucDanhRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iNhomChucDanhId", request.NhomChucDanhId)
                };

                var data = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_DM_CHUCDANH_GetAllForCombobox", parameters)
                    .ToList();

                response.Data = data.Select(x => new MODELCombobox
                {
                    Text = x.Text,
                    Value = x.Value,
                    Parent = string.IsNullOrWhiteSpace(x.Parent) ? "" : x.Parent
                }).ToList();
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
