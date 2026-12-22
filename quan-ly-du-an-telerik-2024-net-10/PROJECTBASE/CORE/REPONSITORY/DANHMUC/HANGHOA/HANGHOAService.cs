using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.HANGHOA.Dtos;
using MODELS.DANHMUC.HANGHOA.Requests;

namespace REPONSITORY.DANHMUC
{
    [RegisterClassAsTransient]
    public class HANGHOAService : IHANGHOAService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public HANGHOAService(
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
        public BaseResponse<GetListPagingResponse> GetList(POSTHangHoaGetListPagingRequest request)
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
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iLoaiHangHoaId", request.LoaiHangHoaId),
                    new SqlParameter("@iNhaCungCapId", request.NhaCungCapId),
                    new SqlParameter("@iHangSanXuatId", request.HangSanXuatId),
                    new SqlParameter("@iNuocSanXuatId", request.NuocSanXuatId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELHangHoa>().ExcuteStoredProcedure("sp_DM_HANGHOA_GetListPaging", parameters).ToList();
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
        public BaseResponse<MODELHangHoa> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELHangHoa>();
            try
            {
                var result = new MODELHangHoa();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HANGHOA>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELHangHoa>(data);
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
        public BaseResponse<PostHangHoaRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostHangHoaRequest>();
            try
            {
                var result = new PostHangHoaRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HANGHOA>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostHangHoaRequest>(data);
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
        public BaseResponse<MODELHangHoa> Insert(PostHangHoaRequest request)
        {
            var response = new BaseResponse<MODELHangHoa>();
            try
            {
                var checktrung = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HANGHOA>()
                    .GetAll(x => x.Ma == request.Ma && !x.IsDeleted);

                if (checktrung.Any())
                {
                    throw new Exception("Mã hàng hóa đã tồn tại");
                }

                var add = _mapper.Map<ENTITIES.DBContent.DM_HANGHOA>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HANGHOA>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELHangHoa>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELHangHoa> Update(PostHangHoaRequest request)
        {
            var response = new BaseResponse<MODELHangHoa>();
            try
            {
                var checktrung = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HANGHOA>()
                    .GetAll(x => x.Ma == request.Ma && x.Id != request.Id && !x.IsDeleted);

                if (checktrung.Any())
                {
                    throw new Exception("Mã hàng hóa đã tồn tại");
                }
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HANGHOA>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HANGHOA>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELHangHoa>(update);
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HANGHOA>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HANGHOA>().Update(delete);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HANGHOA>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_HANGHOA>().Update(delete);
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
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(PostHangHoaGetAllRequests request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var phieuChuaXoa = _unitOfWork.GetRepository<QLBH_PHIEUNHAP>().GetAll(x => !x.IsDeleted).Select(x => x.Id);
            var hangDaNhap = _unitOfWork.GetRepository<QLBH_PHIEUNHAP_CHITIET>().GetAll().Where(x => phieuChuaXoa.Contains(x.PhieuNhapId));
            var Layhangnhap = hangDaNhap.Select(x => x.HangHoaId);
            // Nếu là nhập lấy hết
            var data_NhapHang = _unitOfWork.GetRepository<DM_HANGHOA>().GetAll(x => x.IsActived && !x.IsDeleted);
            // Nếu là bán hàng, chỉ lấy các hàng đã nhập
            var data_BanHang = data_NhapHang.Where(x => Layhangnhap.Contains(x.Id));
            response.Data = (request.BanHang == true ? data_BanHang : data_NhapHang)
                .Select(x => new MODELCombobox
                {
                    Text = x.Ma + " - " + x.TenGoi,
                    Value = x.Id.ToString(),
                    DonGiaBan = x.DonGiaBan,
                })
                .OrderBy(x => x.Text)
                .ToList();
            return response;

        }
    }
}
