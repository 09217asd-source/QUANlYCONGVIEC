using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Threading.Tasks;
using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.PHANHOI.Dtos;
using MODELS.DUAN.PHANHOI.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;

namespace REPONSITORY.DUAN.PHANHOI
{
    [RegisterClassAsTransient]
    public class PHANHOIService : IPHANHOIService
    {
        private  IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        public PHANHOIService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }
        public BaseResponse<GetListPagingResponse> GetList(PostPhanHoiGetListPagingRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };
                var parameters = new[] {
                    new SqlParameter("@iCongViecId", request.CongViecId.HasValue ? request.CongViecId : DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };
                var result = _unitOfWork.GetRepository<MODELQuanLyCongViec_PhanHoi>()
                    .ExcuteStoredProcedure("sp_CONGVIECPHANHOI_GETLISTPAGING", parameters)
                    .ToList();
                var responseData = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = Convert.ToInt32(iTotalRow.Value)
                };
                response.Data = responseData;
            }
            catch (Exception ex) {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELQuanLyCongViec_PhanHoi> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELQuanLyCongViec_PhanHoi>();
            try
            {
                var data = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_PHANHOI>()
                    .Find(x => x.Id == request.Id && x.IsDeleted == false);
                if (data == null)
                {
                    throw new Exception("Không tồn tại dữ liệu");
                }
                else
                {
                    var responseData = _mapper.Map<MODELQuanLyCongViec_PhanHoi>(data);
                    response.Data = responseData;
                }
            }
            catch (Exception e)
            {
                response.Error = true;
                response.Message = e.Message;
            }
            return response;
        }

        public BaseResponse<PostPhanHoiRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostPhanHoiRequest>();
            try
            {
                var result = new PostPhanHoiRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_PHANHOI>().Find(x => x.Id == request.Id);
                if (data is null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostPhanHoiRequest>(data);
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

        public BaseResponse<MODELQuanLyCongViec_PhanHoi> Insert(PostPhanHoiRequest request)
        {
            var response = new BaseResponse<MODELQuanLyCongViec_PhanHoi>();
            try
            {
                var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_PHANHOI>(request);
                var userId = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == _contextAccessor.HttpContext.User.Identity.Name);  ;
                add.Id = Guid.NewGuid();
                add.NoiDungHtml = PhanHoiHtml.LamSach(add.NoiDungHtml);   // 04/12/2026: chặn stored XSS (xem PhanHoiHtml.cs)
                add.NguoiGuiId = userId.Id;
                add.NgayGui = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_PHANHOI>().Add(add);
                _unitOfWork.Commit();
                response.Data = _mapper.Map<MODELQuanLyCongViec_PhanHoi>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELQuanLyCongViec_PhanHoi> Update(PostPhanHoiRequest request)
        {
            var response = new BaseResponse<MODELQuanLyCongViec_PhanHoi>();
            try
            {
                var update = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_PHANHOI>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    if (!LaNguoiGui(update.NguoiGuiId, false)) throw new Exception("Bạn chỉ được sửa bình luận của chính mình.");   // 04/12/2026
                    update.NoiDungHtml = PhanHoiHtml.LamSach(request.NoiDungHtml);   // 04/12/2026: chặn stored XSS
                    _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_PHANHOI>().Update(update);
                    _unitOfWork.Commit();
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            catch (Exception e)
            {
                response.Error = true;
                response.Message = e.Message;
            }
            return response;
        }

        public BaseResponse<string> Delete(DeleteRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var delete = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_PHANHOI>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    if (!LaNguoiGui(delete.NguoiGuiId, true)) throw new Exception("Bạn chỉ được xoá bình luận của chính mình.");   // 04/12/2026
                    delete.IsDeleted =true;
                    _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_PHANHOI>().Update(delete);
                    _unitOfWork.Commit();
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            catch (Exception e)
            {
                response.Error = true;
                response.Message = e.Message;
            }

            return response;
        }

        /* 04/12/2026 — Trước đây ai đăng nhập cũng sửa/xoá được bình luận của người khác (chỉ cần Id).
           Sửa: chỉ người gửi. Xoá: người gửi, hoặc tài khoản ceo/admin (gỡ nội dung không phù hợp). */
        private bool LaNguoiGui(Guid nguoiGuiId, bool choQuanTri)
        {
            var ten = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(ten)) return false;
            if (choQuanTri && (global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaQuanTriHoacCeo(_contextAccessor.HttpContext) || global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(_contextAccessor.HttpContext, "qlcv_quantribinhluancontroller"))) return true;   // 12/12/2026 P1-1   // 12/12/2026: + «Toàn quyền như admin»
            var toi = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == ten && !x.IsDeleted);
            return toi != null && toi.Id == nguoiGuiId;
        }

        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            throw new NotImplementedException();
        }
    }
}
