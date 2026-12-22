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
using MODELS.DANHMUC.DANGKYLICHCONGTAC.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC.Requests;
using MODELS.DANHMUC.Dtos;
using MODELS.DANHMUC.Requests;
using Microsoft.AspNetCore.Mvc;


namespace REPONSITORY.DANHMUC.DANGKYLICHCONGTAC
{
    [RegisterClassAsTransient]
    public class DANGKYLICHCONGTACService : IDANGKYLICHCONGTACService
    {
        private IUnitOfWork _unitOfWork;
        private IHttpContextAccessor _contextAccessor;
        private IMapper _mapper;

        public DANGKYLICHCONGTACService(IUnitOfWork unitOfWork, IHttpContextAccessor contextAccessor, IMapper mapper)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
            _mapper = mapper;
        }

        public BaseResponse<GetListPagingResponse> GetList(PostDangKyLichCongTacGetListPagingRequest request)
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
                    new SqlParameter("@iDuAnId", request.DuAnId),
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

                var result = _unitOfWork.GetRepository<MODELDangKyLichCongTac>().ExcuteStoredProcedure("sp_DANGKYLICHCONGTAC_THANHPHAN_GetListPaging", parameters).ToList();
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

        public BaseResponse<MODELDangKyLichCongTac> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELDangKyLichCongTac>();
            try
            {
                var result = new MODELDangKyLichCongTac();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELDangKyLichCongTac>(data);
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

        public BaseResponse<PostDangKyLichCongTacRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostDangKyLichCongTacRequest>();
            try
            {
                var result = new PostDangKyLichCongTacRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostDangKyLichCongTacRequest>(data);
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

        public BaseResponse<MODELDangKyLichCongTac> Insert(PostDangKyLichCongTacRequest request)
        {
            var response = new BaseResponse<MODELDangKyLichCongTac>();
            try
            {
                var add = _mapper.Map<ENTITIES.DBContent.DANGKYLICHCONGTAC>(request);
        
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELDangKyLichCongTac>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<MODELDangKyLichCongTac> Update(PostDangKyLichCongTacRequest request)
        {
            var response = new BaseResponse<MODELDangKyLichCongTac>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELDangKyLichCongTac>(update);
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Update(delete);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Update(delete);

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
            throw new NotImplementedException();
        }
    }
}
