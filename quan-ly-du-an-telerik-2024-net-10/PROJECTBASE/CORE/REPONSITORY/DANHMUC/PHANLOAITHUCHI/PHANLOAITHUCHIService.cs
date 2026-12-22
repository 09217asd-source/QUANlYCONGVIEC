using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.PHANLOAITHUCHI.Dtos;
using MODELS.DANHMUC.PHANLOAITHUCHI.Requests;


namespace REPONSITORY.DANHMUC.PHANLOAITHUCHI
{
    [RegisterClassAsTransient]
    public class PHANLOAITHUCHIService : IPHANLOAITHUCHIService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public PHANLOAITHUCHIService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        // lấy danh sách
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

                var result = _unitOfWork.GetRepository<MODELPHANLOAITHUCHI>().ExcuteStoredProcedure("sp_DM_PHANLOAITHUCHI_GetListPaging", parameters).ToList();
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
        // Lấy thông tin id 
        public BaseResponse<MODELPHANLOAITHUCHI> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELPHANLOAITHUCHI>();
            try
            {
                var result = new MODELPHANLOAITHUCHI();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHANLOAITHUCHI>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELPHANLOAITHUCHI>(data);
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
        // thêm sửa thông tin
        public BaseResponse<PostPHANLOAITHUCHIRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostPHANLOAITHUCHIRequest>();
            try
            {
                var result = new PostPHANLOAITHUCHIRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHANLOAITHUCHI>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostPHANLOAITHUCHIRequest>(data);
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
        public BaseResponse<MODELPHANLOAITHUCHI> Insert(PostPHANLOAITHUCHIRequest request)
        {
            var response = new BaseResponse<MODELPHANLOAITHUCHI>();
            try
            {
                var checkIn = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHANLOAITHUCHI>().Find(p => !p.IsDeleted &&
                                                                                                    (
                                                                                                        p.TenGoi.ToLower() == request.TenGoi.ToLower()
                                                                                                    ));
                if (checkIn is not null)
                {
                    throw new Exception("Dữ liệu bị trùng lặp, vui lòng nhập lại!!");
                }
                var add = _mapper.Map<ENTITIES.DBContent.DM_PHANLOAITHUCHI>(request);
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHANLOAITHUCHI>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELPHANLOAITHUCHI>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        //UPDATE
        public BaseResponse<MODELPHANLOAITHUCHI> Update(PostPHANLOAITHUCHIRequest request)
        {
            var response = new BaseResponse<MODELPHANLOAITHUCHI>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHANLOAITHUCHI>().Find(x => x.Id == request.Id);
                var checkInUpdate = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHANLOAITHUCHI>().Find(p => !p.IsDeleted && p.Id != request.Id
                                                                                                     && (p.TenGoi.ToLower() == request.TenGoi.ToLower()));
                if (checkInUpdate is not null)
                {
                    throw new Exception("Dữ liệu cập nhật bị trùng lặp, vui lòng nhập lại!!");
                }
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHANLOAITHUCHI>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELPHANLOAITHUCHI>(update);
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

        //DELETE
        public BaseResponse<string> Delete(DeleteRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHANLOAITHUCHI>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHANLOAITHUCHI>().Update(delete);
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

        //DELETE LIST
        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHANLOAITHUCHI>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHANLOAITHUCHI>().Update(delete);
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
        public BaseResponse<List<MODELPHANLOAITHUCHICombobox>> GetAllForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELPHANLOAITHUCHICombobox>> response = new BaseResponse<List<MODELPHANLOAITHUCHICombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHANLOAITHUCHI>().GetAll(x => x.IsActived && !x.IsDeleted).ToList();
            response.Data = data.Select(x => new MODELPHANLOAITHUCHICombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString()
            }).OrderBy(x => x.Sort).ToList();

            return response;
        }
    }
}
