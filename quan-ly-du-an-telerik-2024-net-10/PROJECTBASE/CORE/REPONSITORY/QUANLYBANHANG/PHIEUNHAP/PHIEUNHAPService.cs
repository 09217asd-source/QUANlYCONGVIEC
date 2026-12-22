using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.HANGHOA.Requests;
using MODELS.QUANLYBANHANG.PHIEUNHAP.Dtos;
using MODELS.QUANLYBANHANG.PHIEUNHAP.Requests;

namespace REPONSITORY.QUANLYBANHANG.PHIEUNHAP
{
    [RegisterClassAsTransient]
    public class PHIEUNHAPService : IPHIEUNHAPService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public PHIEUNHAPService(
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
        public BaseResponse<MODELPhieuNhapGetListPagingResponse> GetList(PostPhieuNhapGetlistpagingRequests request)
        {
            var response = new BaseResponse<MODELPhieuNhapGetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                SqlParameter iTongTien = new SqlParameter()
                {
                    ParameterName = "@oTongTien",
                    SqlDbType = System.Data.SqlDbType.VarChar,
                    Size = 256,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    new SqlParameter("@iTuNgay",request.TuNgay ?? null),
                    new SqlParameter("@iDenNgay",request.DenNgay ?? null ),
                    new SqlParameter("@iHangHoaId",request.HangHoaId ?? Guid.Empty),
                    iTotalRow,
                    iTongTien
                };

                var result = _unitOfWork.GetRepository<MODELPhieuNhap>().ExcuteStoredProcedure("sp_QLBH_PHIEUNHAP_Getlistpaging", parameters).ToList();
                var responseData = new MODELPhieuNhapGetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                responseData.TongTien = iTongTien.Value.ToString();

                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //GET BY ID
        public BaseResponse<MODELPhieuNhap> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELPhieuNhap>();
            try
            {
                var result = new MODELPhieuNhap();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_PHIEUNHAP>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELPhieuNhap>(data);
                    #region LẤY DATA CHI TIẾT 
                    var chiTiet_parameters = new[]
                    {
                        new SqlParameter("@iId", request.Id)
                    };
                    result.ListChiTiet = _unitOfWork.GetRepository<PostPhieuNhap_ChiTietRequest>()
                         .ExcuteStoredProcedure("sp_PHIEUNHAP_GETCHITIET", chiTiet_parameters)
                         .Select(x => new PostPhieuNhap_ChiTietRequest()
                         {
                             Id = x.Id,
                             HangHoaId = x.HangHoaId,
                             ClientHangHoa_Nhap = new MODELCombobox()
                             {
                                 Text = x.HangHoa_MaTenGoi,
                                 Value = x.HangHoaId.ToString()
                             },
                             SoLuong = x.SoLuong,
                             DonGiaTinh = x.DonGiaTinh,
                             ThanhTien = x.ThanhTien,
                             PhieuNhapId = x.PhieuNhapId,
                             // HÀNG HÓA
                             HangHoa_Ma = x.HangHoa_Ma,
                             HangHoa_CauHinh = x.HangHoa_CauHinh,
                             // NHÀ CUNG CẤP
                             NCC_MA = x.NCC_MA,
                             NCC_TEN = x.NCC_TEN,
                             NCC_MST = x.NCC_MST,
                             NCC_SDT = x.NCC_SDT
                         })
                         .ToList();
                    #endregion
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
        public BaseResponse<PostPhieuNhapRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostPhieuNhapRequest>();
            try
            {
                var result = new PostPhieuNhapRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_PHIEUNHAP>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                    result.NgayNhap = DateTime.Now;
                }
                else
                {
                    result = _mapper.Map<PostPhieuNhapRequest>(data);
                    #region LẤY DATA CHI TIẾT 
                    var chiTiet_parameters = new[]
                    {
                        new SqlParameter("@iId", request.Id)
                    };
                    result.ListChiTiet = _unitOfWork.GetRepository<PostPhieuNhap_ChiTietRequest>()
                        .ExcuteStoredProcedure("sp_PHIEUNHAP_GETCHITIET", chiTiet_parameters)
                        .Select(x => new PostPhieuNhap_ChiTietRequest()
                        {
                            Id = x.Id,
                            HangHoaId = x.HangHoaId,
                            ClientHangHoa_Nhap = new MODELCombobox()
                            {
                                Text = x.HangHoa_MaTenGoi,
                                Value = x.HangHoaId.ToString()
                            },
                            SoLuong = x.SoLuong,
                            DonGiaTinh = x.DonGiaTinh,
                            ThanhTien = x.ThanhTien,
                            PhieuNhapId = x.PhieuNhapId,
                            // HÀNG HÓA
                            HangHoa_Ma = x.HangHoa_Ma,
                            HangHoa_CauHinh = x.HangHoa_CauHinh,
                            // NHÀ CUNG CẤP
                            NCC_MA = x.NCC_MA,
                            NCC_TEN = x.NCC_TEN,
                            NCC_MST = x.NCC_MST,
                            NCC_SDT = x.NCC_SDT
                        })
                        .ToList();
                    #endregion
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
        public BaseResponse<MODELPhieuNhap> Insert(PostPhieuNhapRequest request)
        {
            var response = new BaseResponse<MODELPhieuNhap>();
            try
            {
                var add = _mapper.Map<ENTITIES.DBContent.QLBH_PHIEUNHAP>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                if (request.ListChiTiet == null || request.ListChiTiet.Count() == 0)
                {
                    throw new Exception("Vui lòng nhập chi tiết nhập hàng");
                }
                double tongTien = 0;
                #region LƯU DATA CHI TIẾT PHIẾU NHẬP
                if (request.ListChiTiet != null)
                {
                    // KHÔNG ĐƯỢC CÓ 2 SẢN PHẨM GIỐNG NHAU TRONG CÙNG 1 PHIẾU NHẬP
                    var groupListChiTiet = request.ListChiTiet.GroupBy(x => x.HangHoaId);
                    if (groupListChiTiet.Any(g => g.Count() >= 2))
                    {
                        throw new Exception("Không được có 2 sản phẩm trong cùng 1 phiếu nhập");
                    }

                    foreach (var item in request.ListChiTiet)
                    {
                        var chiTiet = _mapper.Map<QLBH_PHIEUNHAP_CHITIET>(item);
                        chiTiet.Id = Guid.NewGuid();
                        chiTiet.PhieuNhapId = add.Id;
                        chiTiet.HangHoaId = item.HangHoaId;
                        chiTiet.SoLuong = item.SoLuong;
                        chiTiet.DonGiaTinh = item.DonGiaTinh;
                        chiTiet.ThanhTien = item.SoLuong * item.DonGiaTinh; ;
                        chiTiet.SoLuongTon = item.SoLuong;
                        _unitOfWork.GetRepository<QLBH_PHIEUNHAP_CHITIET>().Add(chiTiet);
                        tongTien += chiTiet.ThanhTien;
                    }
                }
                #endregion
                add.TongTien = tongTien;

                _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_PHIEUNHAP>().Add(add);
                _unitOfWork.Commit();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELPhieuNhap> Update(PostPhieuNhapRequest request)
        {
            var response = new BaseResponse<MODELPhieuNhap>(); bool kiemtra = false;
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_PHIEUNHAP>().Find(x => x.Id == request.Id);
                if (update != null)
                {

                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    if (request.ListChiTiet == null || request.ListChiTiet.Count() == 0)
                    {
                        throw new Exception("Vui lòng nhập chi tiết nhập hàng");
                    }
                    #region LƯU DATA CHI TIẾT 
                    if (request.ListChiTiet != null)
                    {
                        double tongTien = 0;
                        var listChiTietHienTai = _unitOfWork.GetRepository<QLBH_PHIEUNHAP_CHITIET>().GetAll(x => x.PhieuNhapId == update.Id).ToList();
                        var chiTietIds = request.ListChiTiet.Select(x => x.Id).ToList();
                        var listChiTietCanXoa = listChiTietHienTai.Where(x => !chiTietIds.Contains(x.Id)).ToList();
                        //KHÔNG ĐƯỢC XÓA HÀNG ĐÃ SỬ DỤNG ĐỂ BÁN
                        if (listChiTietCanXoa.Count > 0)
                        {
                            foreach (var xoa in listChiTietCanXoa)
                            {
                                if (xoa.SoLuong != xoa.SoLuongTon)
                                {
                                    throw new Exception("Không thể xóa hàng hóa đã bán");
                                }
                                else
                                {
                                    _unitOfWork.GetRepository<QLBH_PHIEUNHAP_CHITIET>().Delete(xoa);
                                    tongTien -= xoa.SoLuong * xoa.DonGiaTinh;
                                }
                            }
                        }

                        // KHÔNG ĐƯỢC CÓ 2 SẢN PHẨM GIỐNG NHAU TRONG CÙNG 1 PHIẾU NHẬP
                        var groupListChiTiet = request.ListChiTiet.GroupBy(x => x.HangHoaId);
                        if (groupListChiTiet.Any(g => g.Count() >= 2))
                        {
                            throw new Exception("Không được có 2 sản phẩm trong cùng 1 phiếu nhập");
                        }


                        foreach (var item in request.ListChiTiet)
                        {
                            //var check = _unitOfWork.GetRepository<QLBH_PHIEUNHAP_CHITIET>()
                            //    .GetAll(x => x.PhieuNhapId == item.PhieuNhapId
                            //        && x.HangHoaId == item.HangHoaId
                            //        && !update.IsDeleted
                            //        && x.Id != item.Id
                            //    )
                            //    .ToList();
                            //{
                            //    if (check.Count > 1)
                            //    {
                            //        throw new Exception("Mã hàng hóa đã tồn tại trong phiếu này");
                            //    }
                            //}

                            var chitiet = listChiTietHienTai.Find(x => x.Id == item.Id);
                            if (chitiet != null)
                            {
                                if (chitiet.SoLuong != chitiet.SoLuongTon)
                                {
                                    throw new Exception("Không thể chỉnh sửa hàng hóa đã bán");
                                }
                                _mapper.Map(item, chitiet);
                                chitiet.PhieuNhapId = update.Id;
                                chitiet.SoLuongTon = chitiet.SoLuong;
                                chitiet.ThanhTien = chitiet.SoLuong * chitiet.DonGiaTinh;
                                _unitOfWork.GetRepository<QLBH_PHIEUNHAP_CHITIET>().Update(chitiet);
                                tongTien += chitiet.ThanhTien;
                            }
                            else
                            {
                                chitiet = new QLBH_PHIEUNHAP_CHITIET();
                                _mapper.Map(item, chitiet);
                                chitiet.Id = Guid.NewGuid();
                                chitiet.PhieuNhapId = update.Id;
                                chitiet.SoLuongTon = chitiet.SoLuong;
                                chitiet.ThanhTien = chitiet.SoLuong * chitiet.DonGiaTinh;
                                _unitOfWork.GetRepository<QLBH_PHIEUNHAP_CHITIET>().Add(chitiet);
                                tongTien += chitiet.ThanhTien;
                            }
                        }
                        update.TongTien = tongTien;
                    }
                    #endregion

                    _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_PHIEUNHAP>().Update(update);
                    _unitOfWork.Commit();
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_PHIEUNHAP>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    var checkDeleteChiTiet = _unitOfWork.GetRepository<QLBH_PHIEUNHAP_CHITIET>()
                            .GetAll(x => x.PhieuNhapId == delete.Id && x.SoLuong != x.SoLuongTon)
                            .Any();

                    if (checkDeleteChiTiet)
                    {
                        throw new Exception("Không thể chỉnh sửa hàng hóa đã bán");
                    }

                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_PHIEUNHAP>().Update(delete);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_PHIEUNHAP>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        var checkDeleteChiTiet = _unitOfWork.GetRepository<QLBH_PHIEUNHAP_CHITIET>()
                            .GetAll(x => x.PhieuNhapId == delete.Id && x.SoLuong != x.SoLuongTon)
                            .Any();

                        if (checkDeleteChiTiet)
                        {
                            throw new Exception("Không thể chỉnh sửa hàng hóa đã bán");
                        }

                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_PHIEUNHAP>().Update(delete);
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

        //GET GIÁ VỐN
        public BaseResponse<MODELPhieuNhap> Get_GiaVon(PostHangHoaGetAllRequests request)
        {
            var response = new BaseResponse<MODELPhieuNhap>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iHangHoaId", request.HangHoaId),
                    new SqlParameter("@iSoLuong", request.SoLuong ?? 0),
                    new SqlParameter("@iBanHangId",request.BanHangId),
                };

                var result = _unitOfWork.GetRepository<MODELPhieuNhap>().ExcuteStoredProcedure("sp_QLBH_PHIEUNHAP_LAYGIABANHANGHOA", parameters).FirstOrDefault();
                if (request.SoLuong > result.SoLuongTon)
                {
                    throw new Exception($"{result.TenHangHoa} chỉ còn tồn kho là {result.SoLuongTon}");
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

    }
}
