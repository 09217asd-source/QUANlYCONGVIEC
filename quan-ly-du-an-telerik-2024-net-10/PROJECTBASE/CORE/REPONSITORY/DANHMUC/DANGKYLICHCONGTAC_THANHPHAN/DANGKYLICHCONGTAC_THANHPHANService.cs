using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Text;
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
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Requests;
using MODELS.DANHMUC.Dtos;
using MODELS.DANHMUC.Requests;
using static System.Runtime.InteropServices.JavaScript.JSType;
using static Microsoft.EntityFrameworkCore.DbLoggerCategory;
using System.Text.Json;

using MODELS.DANHMUC.BAOCAOCONGTAC.Requests;
using Microsoft.AspNetCore.Http.HttpResults;



namespace REPONSITORY.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN
{
    [RegisterClassAsTransient]
    public class DANGKYLICHCONGTAC_THANHPHANService : IDANGKYLICHCONGTAC_THANHPHANService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;

        public DANGKYLICHCONGTAC_THANHPHANService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
           IMapper mapper,

           IWebHostEnvironment webHostEnvironment

            )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }
        public BaseResponse<GetListPagingResponse> GetList(PostDangKyLichCongTac_ThanhPhanGetListPagingRequest request)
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


                var parameters = new[]
                   {
                    new SqlParameter("@iDuAnId", request.DuAnId),
                    new SqlParameter("@iPhuongTienId", request.PhuongTienId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iTuNgay",
                        request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay",
                        request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    new SqlParameter("@iThanhPhanId",request.ThanhPhanId),

                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELDangKyLichCongTac_ThanhPhan>().ExcuteStoredProcedure("sp_DANGKYLICHCONGTAC_THANHPHAN_GetListPaging", parameters).ToList();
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
        private List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC_TEPDINHKEM>().GetAll(x => x.LienKetId == Id).ToList();
            var mappedResult = _mapper.Map<List<MODELTepDinhKem>>(result);
            mappedResult.ForEach(x =>
            {
                x.TenTapTinFull = x.TenFile + x.TenMoRong;
            });
            return mappedResult;
        }
        private List<PostBaoCaoCongTacRequest> GetListBaoCaoCongTac(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().GetAll(x => x.LienKetId == Id).Select(x => new
            {
                NoiDung = x.NoiDung,

                ThoiGian = (DateTime?)x.ThoiGian,
                GhiChu = x.GhiChu
            }).ToList();
            List<PostBaoCaoCongTacRequest> list = new List<PostBaoCaoCongTacRequest>();
            foreach (var item in result)
            {
                var subTask = new PostBaoCaoCongTacRequest();
                subTask.NoiDung = item.NoiDung;
                subTask.GhiChu = item.GhiChu;
                subTask.ThoiGian = item.ThoiGian ?? DateTime.MinValue;


                list.Add(subTask);
            }
            return list;
        }
        public BaseResponse<MODELDangKyLichCongTac_ThanhPhan> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELDangKyLichCongTac_ThanhPhan>();
            try
            {
                var result = new MODELDangKyLichCongTac_ThanhPhan();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Find(x => x.Id == request.Id);

                if (data == null)
                {
                    throw new Exception("Không tìm thấy thông tin");
                }
                else
                {
                    // Chuyển dữ liệu từ entity sang DTO
                    result = _mapper.Map<MODELDangKyLichCongTac_ThanhPhan>(data);

                    // Lấy các dữ liệu liên quan khác
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                    result.BaoCaoCongTac = GetListBaoCaoCongTac(result.Id);

                    // Lấy danh sách Thành phần
                    var dataLinhVuc = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>()
                                                 .GetAll(x => x.LienKetID == data.Id)
                                                 .ToList();

                    // Thêm ThanhPhanId vào result.ThanhPhanId
                    foreach (var item in dataLinhVuc)
                    {
                        result.ThanhPhanId.Add(item.ThanhPhanId); // Thêm từng ThanhPhanId vào danh sách
                    }
                }

                // Đặt dữ liệu vào response
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }


        public BaseResponse<PostDangKyLichCongTac_ThanhPhanRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostDangKyLichCongTac_ThanhPhanRequest>();
            try
            {
                var result = new PostDangKyLichCongTac_ThanhPhanRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Find(x => x.Id == request.Id);

                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostDangKyLichCongTac_ThanhPhanRequest>(data);
                    var dataThanhPhan = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>().GetAll(x => x.LienKetID == data.Id).ToList();
                    foreach (var item in dataThanhPhan)
                    {
                        if (result.ThanhPhanId != null)
                        {
                            result.ThanhPhanId.Add(item.ThanhPhanId);
                        }
                        result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                        result.BaoCaoCongTac = GetListBaoCaoCongTac(result.Id);
                    }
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
        public BaseResponse<MODELDangKyLichCongTac_ThanhPhan> Insert(PostDangKyLichCongTac_ThanhPhanRequest request)
        {
            var response = new BaseResponse<MODELDangKyLichCongTac_ThanhPhan>();

           
            var checkPhuongTien = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>()
                .GetAll()
                .Where(x =>
                    
                    (x.ThoiGianDi < request.ThoiGianVe && x.ThoiGianVe > request.ThoiGianDi) &&
                    x.PhuongTienId == request.PhuongTienId && x.IsActived && !x.IsDeleted
                )
                .Select(x => x.PhuongTienId)
                .ToList();

            if (checkPhuongTien.Contains(request.PhuongTienId) && request.PhuongTienId != null)
            {
                throw new Exception("Phương Tiện Đã Được Sử Dụng Trong Khoảng Thời Gian Này");
            }



            try
            {
                if (request.BaoCaoCongTac != null)
                {
                    foreach (var con in request.BaoCaoCongTac)
                    {
                        var adddata = _mapper.Map<ENTITIES.DBContent.DM_BAOCAOCONGTAC>(con);
                        adddata.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                        adddata.NgayTao = DateTime.Now;
                        adddata.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        adddata.NgaySua = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().Add(adddata);
                    }
                }

                _unitOfWork.Commit();

                // Lấy tên người dùng từ context
                var currentUserName = _contextAccessor.HttpContext.User.Identity.Name;
                var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                                              .Find(x => x.UserName == currentUserName);


                if (currentUser == null)
                {
                    throw new Exception("Người dùng không tồn tại");
                }

                // Ánh xạ PostDangKyLichCongTac_ThanhPhanRequest sang DANGKYLICHCONGTAC
                var add = _mapper.Map<ENTITIES.DBContent.DANGKYLICHCONGTAC>(request);
                

                add.NgayTao = DateTime.Now;
                add.NguoiSua = currentUserName;
                add.NgaySua = DateTime.Now;



                // Thêm đối tượng DANGKYLICHCONGTAC vào cơ sở dữ liệu
                _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Add(add);

                var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);

                List<MODELTepDinhKem> lstAttachment = [];
                lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "QUANLYCONGVIEC", request.FolderUpload);
                foreach (var attachment in lstAttachment)
                {
                    var tepDinhKem = new ENTITIES.DBContent.DM_BAOCAOCONGTAC_TEPDINHKEM
                    {
                        Id = attachment.Id,
                        LienKetId = add.Id,
                        TenFile = attachment.TenFile,
                        TenMoRong = attachment.TenMoRong,
                        DoLon = attachment.DoLon.Value,
                        Url = attachment.Url
                    };
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC_TEPDINHKEM>().Add(tepDinhKem);
                }

                #region LIST THANH PHAN

                foreach (var id in request.ThanhPhanId)
                {
                    ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN thanhphan = new ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN();
                    thanhphan.Id = Guid.NewGuid();
                    thanhphan.ThanhPhanId = id;
                    thanhphan.LienKetID = add.Id;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>().Add(thanhphan);
                }
                #endregion

                // Lưu tất cả thay đổi vào cơ sở dữ liệu trong một lần commit
                _unitOfWork.Commit();

                // Ánh xạ đối tượng DANGKYLICHCONGTAC đã thêm vào thành MODELDangKyLichCongTac_ThanhPhan
                response.Data = _mapper.Map<MODELDangKyLichCongTac_ThanhPhan>(add);

            }
            catch (Exception ex)
            {
                response.Message = $"Lỗi: {ex.Message}";
            }

            return response;
        }


        private Guid ConvertIntToGuid(int value)
        {
            // Tạo một mảng byte có kích thước 16 (kích thước của GUID)
            byte[] guidBytes = new byte[16];

            // Chuyển giá trị int thành mảng byte và sao chép vào 4 byte đầu tiên
            BitConverter.GetBytes(value).CopyTo(guidBytes, 0);

            // Tạo GUID từ mảng byte
            return new Guid(guidBytes);
        }



        public BaseResponse<MODELDangKyLichCongTac_ThanhPhan> Update(PostDangKyLichCongTac_ThanhPhanRequest request)
        {
            var response = new BaseResponse<MODELDangKyLichCongTac_ThanhPhan>();
            var checkPhuongTien = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>()
               .GetAll()
               .Where(x =>
              (x.ThoiGianDi < request.ThoiGianVe && x.ThoiGianVe > request.ThoiGianDi)  // Kiểm tra giao thoa
                 &&
                    x.PhuongTienId == request.PhuongTienId && x.IsActived && !x.IsDeleted)
               .Select(x => x.PhuongTienId).ToList();
            var exist = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>()
                .GetAll()
                .FirstOrDefault(x => x.Id == request.Id);
            if (request.PhuongTienId != null)
            {
                if (request.PhuongTienId != exist.PhuongTienId && checkPhuongTien.Contains(request.PhuongTienId) && request.PhuongTienId != null)
                {
                    throw new Exception("Phương Tiện Đã Được Sử Trong Khoảng Thời Gian Này");
                }
            }
            try
            {

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Update(update);



                    var dataLinhVuc = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>().GetAll(x => x.LienKetID == update.Id).ToList();
                    foreach (var item in dataLinhVuc)
                    {
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>().Delete(item);

                    }

                    foreach (var id in request.ThanhPhanId)
                    {
                        ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN thanhphan = new ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN();
                        thanhphan.Id = Guid.NewGuid();
                        thanhphan.ThanhPhanId = id;
                        thanhphan.LienKetID = update.Id;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>().Add(thanhphan);
                    }


                    response.Data = _mapper.Map<MODELDangKyLichCongTac_ThanhPhan>(update);
                    var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC_TEPDINHKEM>()
                      .GetAll(x => x.LienKetId == update.Id && !dinhKemIds.Contains(x.Id))
                      .ToList();

                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                        if (System.IO.File.Exists(fileDelete))
                        {
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                        }
                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC_TEPDINHKEM>().DeleteRange(ListDinhKemCanXoa);



                    List<MODELTepDinhKem> lstAttachment = [];
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "BAOCAOCONGTAC", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        var tepDinhKem = new ENTITIES.DBContent.DM_BAOCAOCONGTAC_TEPDINHKEM
                        {
                            Id = attachment.Id,
                            LienKetId = update.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon.Value,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC_TEPDINHKEM>().Add(tepDinhKem);
                    }

                    // Cập nhật báo cáo công tác
                    var DsBaoCaoCongTacHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>()
                        .GetAll(x => x.LienKetId == update.Id && !x.IsDeleted)
                        .ToList();

                    if (DsBaoCaoCongTacHienTai.Count > 0)
                    {
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().DeleteRange(DsBaoCaoCongTacHienTai);
                    }

                    foreach (var con in request.BaoCaoCongTac)
                    {

                        var adddata = _mapper.Map<ENTITIES.DBContent.DM_BAOCAOCONGTAC>(con);
                        adddata.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                        adddata.NgayTao = DateTime.Now;
                        adddata.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        adddata.NgaySua = DateTime.Now;
                        //adddata.Id = Guid.NewGuid();

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().Add(adddata);
                    }

                    _unitOfWork.Commit();
                    response.Data = _mapper.Map<MODELDangKyLichCongTac_ThanhPhan>(update);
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
                    var dataLinhVuc = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>().GetAll(x => x.LienKetID == delete.Id).ToList();
                    foreach (var item in dataLinhVuc)
                    {
                        delete.IsDeleted = true;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>().Delete(item);

                    }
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
                response.Data = System.String.Join(',', request.Ids);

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
            //var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN()
            //    .GetAll(x => !x.IsDeleted && x.IsActived)
            //    .Select(x => new { x.Id, x.UserName})
            //    .ToList();
            //response.Data = data.Select(x => new MODELCombobox
            //{
            //    Text = x.TenG,
            //    Value = x.ID.ToString(),
            //}).OrderBy(x => x.Text).ToList();

            return response;

        }


    }



}
//public BaseResponse<PostDangKyLichCongTac_ThanhPhanRequest> GetByPost(GetByIdRequest request)
//{
//    var response = new BaseResponse<PostDangKyLichCongTac_ThanhPhanRequest>();
//    try
//    {
//        var result = new PostDangKyLichCongTac_ThanhPhanRequest();
//        var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().Find(x => x.Id == request.Id);
//        if (data == null)
//        {
//            result.Id = Guid.NewGuid();
//            result.IsEdit = false;
//        }
//        else
//        {
//            result = _mapper.Map<PostDangKyLichCongTac_ThanhPhanRequest>(data);
//            var dataThanhPhan = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>().GetAll(x => x.LienKetID == data.Id).ToList();
//            foreach (var item in dataThanhPhan)
//            {
//                result.ThanhPhanId.Add(item.ThanhPhanId);
//            }
//            result.IsEdit = true;
//        }
//        response.Data = result;
//    }
//    catch (Exception ex)
//    {
//        response.Error = true;
//        response.Message = ex.Message;
//    }

//    return response;
//}