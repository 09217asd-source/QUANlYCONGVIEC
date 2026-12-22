using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS.BASE;
using MODELS.DANHMUC.LYDO.Dtos;
using MODELS.DANHMUC.LYDO.Requests;
using MODELS;

namespace REPONSITORY.DANHMUC.LYDO
{
    [RegisterClassAsTransient]
    public class LYDOService  : ILYDOService // lấy interface
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public LYDOService(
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

                var result = _unitOfWork.GetRepository<MODELLyDo>().ExcuteStoredProcedure("sp_DM_LYDO_GetListPaging", parameters).ToList();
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
        public BaseResponse<MODELLyDo> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELLyDo>();
            try
            {
                var result = new MODELLyDo();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELLyDo>(data);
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
        public BaseResponse<PostLyDoRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostLyDoRequest>();
            try
            {
                var result = new PostLyDoRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostLyDoRequest>(data);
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
        public BaseResponse<MODELLyDo> Insert(PostLyDoRequest request)
        {
            var response = new BaseResponse<MODELLyDo>();
            try
            {
                // check xem 
                var checkIn2 = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAITAICHINH>().Find(P => P.Id == request.LoaiTaiChinhId); 
                if(checkIn2 is not null)
                {
                    var checkIn = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().Find(p => p.LoaiTaiChinhId != checkIn2.Id && (p.Ma.ToLower() == request.Ma.ToLower() || p.TenGoi.ToLower() == request.TenGoi.ToLower()));
                    if (checkIn is not null)
                    {
                        throw new Exception("Dữ liệu bị trùng lặp, vui lòng nhập lại!!");
                    }
                }              
                var add = _mapper.Map<ENTITIES.DBContent.DM_LYDO>(request);
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELLyDo>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        //UPDATE
        public BaseResponse<MODELLyDo> Update(PostLyDoRequest request)
        {
            var response = new BaseResponse<MODELLyDo>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().Find(x => x.Id == request.Id);
                var checkInUpdate = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().Find(p => p.Id != request.Id
                                                                                                     && (p.Ma.ToLower() == request.Ma.ToLower()
                                                                                                     || p.TenGoi.ToLower() == request.TenGoi.ToLower()));
                if (checkInUpdate is not null)
                {
                    throw new Exception("Dữ liệu cập nhật bị trùng lặp, vui lòng nhập lại!!");
                }
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELLyDo>(update);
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().Update(delete);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().Update(delete);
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
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            //var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().GetAll(x => x.IsActived && !x.IsDeleted).Join(
            //    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAITAICHINH>().GetAll(x => x.IsActived && !x.IsDeleted),
            //    lydo => lydo.LoaiTaiChinhId,
            //    loaitaichinh => loaitaichinh.Id,
            //    (lydo, loaitaichinh) => new
            //    {
            //        Id = lydo.Id,
            //        TenGoi = lydo.TenGoi
            //    }
            //  )
            //    .Where(item =>item.TenGoi.Contains("thu"))  
            //    .ToList();
            var data2 = (from lydo in _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().GetAll(x => x.IsActived && !x.IsDeleted)
                       join loaitaichinh in _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAITAICHINH>().GetAll(x => x.IsActived && !x.IsDeleted)
                       on lydo.LoaiTaiChinhId equals loaitaichinh.Id
                       where loaitaichinh.TenGoi.Contains("thu") && loaitaichinh.TenGoi.Contains("THU")
                         select new
                       {
                           Id = lydo.Id,
                           TenGoi = lydo.TenGoi
                       }).ToList();
            response.Data = data2.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Sort).ToList();

            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox_CHI(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data2 = (from lydo in _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LYDO>().GetAll(x => x.IsActived && !x.IsDeleted)
                         join loaitaichinh in _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAITAICHINH>().GetAll(x => x.IsActived && !x.IsDeleted)
                         on lydo.LoaiTaiChinhId equals loaitaichinh.Id
                         where loaitaichinh.TenGoi.Contains("chi") && loaitaichinh.TenGoi.Contains("CHI")
                         select new
                         {
                             Id = lydo.Id,
                             TenGoi = lydo.TenGoi
                         }).ToList();
            response.Data = data2.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Sort).ToList();

            return response;
        }
    }
}
