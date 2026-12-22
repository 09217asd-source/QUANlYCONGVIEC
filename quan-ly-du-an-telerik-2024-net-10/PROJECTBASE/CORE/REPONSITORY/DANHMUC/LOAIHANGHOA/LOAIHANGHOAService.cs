using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAIHANGHOA.Dtos;
using MODELS.DANHMUC.LOAIHANGHOA.Requests;

namespace REPONSITORY.DANHMUC.LOAIHANGHOA
{
    [RegisterClassAsTransient]
    public class LOAIHANGHOAService : ILOAIHANGHOAService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public LOAIHANGHOAService(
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
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELLoaiHangHoa>().ExcuteStoredProcedure("sp_DM_LOAIHANGHOA_GetListPaging", parameters).ToList();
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
        public BaseResponse<MODELLoaiHangHoa> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELLoaiHangHoa>();
            try
            {
                var result = new MODELLoaiHangHoa();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIHANGHOA>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELLoaiHangHoa>(data);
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
        public BaseResponse<POSTLoaiHangHoaRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<POSTLoaiHangHoaRequest>();
            try
            {
                var result = new POSTLoaiHangHoaRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIHANGHOA>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<POSTLoaiHangHoaRequest>(data);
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
        public BaseResponse<MODELLoaiHangHoa> Insert(POSTLoaiHangHoaRequest request)
        {
            var response = new BaseResponse<MODELLoaiHangHoa>();
            try
            {
                var exist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIHANGHOA>()
                    .Find(x => !x.IsDeleted && x.Ma == request.Ma);

                if (exist != null)
                    throw new Exception($"Mã '{request.Ma}' đã tồn tại trong hệ thống.");

                var add = _mapper.Map<ENTITIES.DBContent.DM_LOAIHANGHOA>(request);
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIHANGHOA>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELLoaiHangHoa>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELLoaiHangHoa> Update(POSTLoaiHangHoaRequest request)
        {
            var response = new BaseResponse<MODELLoaiHangHoa>();
            try
            {
                var exist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIHANGHOA>()
                    .Find(x => !x.IsDeleted && x.Ma == request.Ma && x.Id != request.Id);

                if (exist != null)
                    throw new Exception($"Mã '{request.Ma}' đã tồn tại trong hệ thống.");

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIHANGHOA>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIHANGHOA>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELLoaiHangHoa>(update);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIHANGHOA>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIHANGHOA>().Update(delete);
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

        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox()
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIHANGHOA>().GetAll(x => x.IsActived && !x.IsDeleted).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }
    }
}
