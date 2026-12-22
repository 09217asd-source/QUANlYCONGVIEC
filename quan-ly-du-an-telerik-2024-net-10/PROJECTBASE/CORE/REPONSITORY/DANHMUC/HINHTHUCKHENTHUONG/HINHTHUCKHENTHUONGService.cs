using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.HINHTHUCKHENTHUONG.Dtos;
using MODELS.DANHMUC.HINHTHUCKHENTHUONG.Requests;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.DANHMUC.HINHTHUCKHENTHUONG
{
    [RegisterClassAsTransient]
    public class HINHTHUCKHENTHUONGService : IHINHTHUCKHENTHUONGService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;

        public HINHTHUCKHENTHUONGService(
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
        public BaseResponse<GetListPagingResponse> GetList(GetListHinhThucKhenThuongRequest request)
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
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELHinhThucKhenThuong>()
                    .ExcuteStoredProcedure("sp_DM_HINHTHUCKHENTHUONG_GetListPaging", parameters)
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
        public BaseResponse<MODELHinhThucKhenThuong> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELHinhThucKhenThuong>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HINHTHUCKHENTHUONG>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");

                response.Data = _mapper.Map<MODELHinhThucKhenThuong>(data);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // GET BY POST (INSERT/UPDATE)
        public BaseResponse<PostHinhThucKhenThuongRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostHinhThucKhenThuongRequest>();
            try
            {
                var result = new PostHinhThucKhenThuongRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HINHTHUCKHENTHUONG>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostHinhThucKhenThuongRequest>(data);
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
        public BaseResponse<MODELHinhThucKhenThuong> Insert(PostHinhThucKhenThuongRequest request)
        {
            var response = new BaseResponse<MODELHinhThucKhenThuong>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HINHTHUCKHENTHUONG>().GetAll(x => x.TenGoi == request.TenGoi && !x.IsDeleted);
                if (checkExist.Any())
                {
                    throw new Exception("Hình thức khen thưởng đã tồn tại trong hệ thống");
                }

                var add = _mapper.Map<ENTITIES.DBContent.DM_HINHTHUCKHENTHUONG>(request);
                add.Id = request.Id != Guid.Empty ? request.Id : Guid.NewGuid();
                add.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HINHTHUCKHENTHUONG>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELHinhThucKhenThuong>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // UPDATE
        public BaseResponse<MODELHinhThucKhenThuong> Update(PostHinhThucKhenThuongRequest request)
        {
            var response = new BaseResponse<MODELHinhThucKhenThuong>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HINHTHUCKHENTHUONG>().GetAll(x => x.TenGoi == request.TenGoi && !x.IsDeleted && x.Id != request.Id);
                if (checkExist.Any())
                {
                    throw new Exception("Hình thức khen thưởng đã tồn tại trong hệ thống");
                }

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HINHTHUCKHENTHUONG>().Find(x => x.Id == request.Id);
                if (update == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }

                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HINHTHUCKHENTHUONG>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELHinhThucKhenThuong>(update);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HINHTHUCKHENTHUONG>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HINHTHUCKHENTHUONG>().Update(delete);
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
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HINHTHUCKHENTHUONG>()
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
    }
}
