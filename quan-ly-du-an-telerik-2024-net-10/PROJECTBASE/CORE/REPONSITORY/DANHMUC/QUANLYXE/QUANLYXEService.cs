using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYXE.Dtos;
using MODELS.DANHMUC.QUANLYXE.Requests;
using MODELS.DANHMUC.Dtos;
using MODELS.DANHMUC.Requests;
using Microsoft.AspNetCore.Mvc;


namespace REPONSITORY.DANHMUC.QUANLYXE
{
    [RegisterClassAsTransient]
    public class QUANLYXEService : IQUANLYXEService
    {
        private IUnitOfWork _unitOfWork;
        private IHttpContextAccessor _contextAccessor;
        private IMapper _mapper;

        public QUANLYXEService(IUnitOfWork unitOfWork, IHttpContextAccessor contextAccessor, IMapper mapper)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
            _mapper = mapper;
        }

        public BaseResponse<GetListPagingResponse> GetList(PostQuanLyXeGetListPagingRequest request)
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
                
                    new SqlParameter("@iQuanLyId", request.QuanLyId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iTuNgay",
                        request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay",
                        request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    new SqlParameter("@iNguoiTao",_contextAccessor.HttpContext.User.Identity.Name),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELQuanLyXe>().ExcuteStoredProcedure("sp_QuanLyXe_GetListPaging", parameters).ToList();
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

        public BaseResponse<MODELQuanLyXe> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELQuanLyXe>();
            try
            {
                var result = new MODELQuanLyXe();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELQuanLyXe>(data);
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

        public BaseResponse<PostQuanLyXeRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostQuanLyXeRequest>();
            try
            {
                var result = new PostQuanLyXeRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostQuanLyXeRequest>(data);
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

        public BaseResponse<MODELQuanLyXe> Insert(PostQuanLyXeRequest request)
        {
            var response = new BaseResponse<MODELQuanLyXe>();
            try
            {

                request.BienSoXe = request.BienSoXe?.Trim();
                var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>()
                    .GetAll() 
                    .Any(x => x.BienSoXe == request.BienSoXe && x.IsActived && !x.IsDeleted);

                if (isExist)
                {
                    throw new Exception("Biển Số Xe Đã Tồn Tại");
                }

                var add = _mapper.Map<ENTITIES.DBContent.DM_QUANLYXE>(request);

                add.NgayTao = DateTime.Now;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>().Add(add);

              
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELQuanLyXe>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }


        public BaseResponse<MODELQuanLyXe> Update(PostQuanLyXeRequest request)
        {
            var response = new BaseResponse<MODELQuanLyXe>();

            try
            {

                request.BienSoXe = request.BienSoXe?.Trim();
                var exist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>()
                                       .GetAll()
                                       .FirstOrDefault(x => x.Id == request.Id && x.IsDeleted == false);

                if (exist != null && request.BienSoXe != null)
                {
                    
                    var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>()
                                             .GetAll()
                                             .Any(x => x.BienSoXe == request.BienSoXe && x.IsActived && x.Id != request.Id); // Thêm điều kiện `x.Id != request.Id` để tránh trùng với chính bản ghi đang sửa

                    if (isExist)
                    {
                        throw new Exception("Biển số xe đã tồn tại");
                    }
                }

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELQuanLyXe>(update);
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


        public BaseResponse<string> Delete(DeleteRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>().Update(delete);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
                _unitOfWork.Commit();
                response.Data = request.Id.ToString();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>().Update(delete);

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

        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYXE>()
                .GetAll(x => !x.IsDeleted && x.IsActived)
                .Select(x => new { x.Id, x.TenXe,x.BienSoXe })
                .ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenXe+"_"+x.BienSoXe,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;

        }
    }
}
