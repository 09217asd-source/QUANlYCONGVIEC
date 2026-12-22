using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.HANGHOA.Requests;
using MODELS.QUANLYBANHANG.BANHANG.Dtos;
using MODELS.QUANLYBANHANG.BANHANG.Requests;
using REPONSITORY.QUANLYBANHANG.PHIEUNHAP;

namespace REPONSITORY.QUANLYBANHANG.BANHANG
{
    [RegisterClassAsTransient]
    public class BANHANGService : IBANHANGService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IPHIEUNHAPService _phieuNhapService;

        public BANHANGService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper,
            IPHIEUNHAPService phieuNhapService)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _phieuNhapService = phieuNhapService;
        }

        //GET LIST
        public BaseResponse<MODELBanHangGetListPagingResponse> GetList(PostBanHangGetlistpangingRequests request)
        {
            var response = new BaseResponse<MODELBanHangGetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                SqlParameter iTongLoiNhuan = new SqlParameter()
                {
                    ParameterName = "@oTongLoiNhuan",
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
                    iTongLoiNhuan
                };

                var result = _unitOfWork.GetRepository<MODELBanHang>().ExcuteStoredProcedure("sp_QLBH_BANHANG_Getlistpaging", parameters).ToList();
                var responseData = new MODELBanHangGetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                responseData.TongLoiNhuan = iTongLoiNhuan.Value.ToString();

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
        public BaseResponse<MODELBanHang> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELBanHang>();
            try
            {
                var result = new MODELBanHang();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_BANHANG>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELBanHang>(data);
                    #region LẤY DATA CHI TIẾT 
                    var chiTiet_parameters = new[]
                    {
                        new SqlParameter("@iId", request.Id)
                    };
                    result.ListChiTiet = _unitOfWork.GetRepository<PostBanHang_ChiTietRequest>().ExcuteStoredProcedure("sp_QLBH_BANHANG_GETCHITIET", chiTiet_parameters).Select(x => new PostBanHang_ChiTietRequest()
                    {
                        Id = x.Id,
                        HangHoaId = x.HangHoaId,
                        ClientHangHoa = new MODELCombobox()
                        {
                            Text = x.HangHoaText,
                            Value = x.HangHoaId.ToString()
                        },
                        SoLuong = x.SoLuong,
                        DonGiaBan = x.DonGiaBan,
                        DonGiaXuat = x.DonGiaXuat,
                        DonViTinh = x.DonViTinh,
                        BanHangId = x.BanHangId,
                        GiaVon = x.GiaVon,
                        LoiNhuan = x.LoiNhuan,
                        ThanhTien = x.ThanhTien,
                        PhieuNhapId = x.PhieuNhapId

                    }).ToList();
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
        public BaseResponse<PostBanHangRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostBanHangRequest>();
            try
            {
                var result = new PostBanHangRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_BANHANG>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                    result.NgayBan = DateTime.Now;
                }
                else
                {
                    result = _mapper.Map<PostBanHangRequest>(data);
                    #region LẤY DATA CHI TIẾT 
                    var chiTiet_parameters = new[]
                    {
                        new SqlParameter("@iId", request.Id)
                    };

                    result.ListChiTiet = _unitOfWork.GetRepository<PostBanHang_ChiTietRequest>()
                        .ExcuteStoredProcedure("sp_QLBH_BANHANG_GETCHITIET", chiTiet_parameters)
                        .Select(x => new PostBanHang_ChiTietRequest()
                        {
                            Id = x.Id,
                            HangHoaId = x.HangHoaId,
                            ClientHangHoa = new MODELCombobox()
                            {
                                Text = x.HangHoaText,
                                Value = x.HangHoaId.ToString()
                            },
                            SoLuong = x.SoLuong,
                            DonGiaBan = x.DonGiaBan,
                            DonGiaXuat = x.DonGiaXuat,
                            DonViTinh = x.DonViTinh,
                            BanHangId = x.BanHangId,
                            GiaVon = x.GiaVon,
                            LoiNhuan = x.LoiNhuan,
                            ThanhTien = x.ThanhTien,
                            PhieuNhapId = x.PhieuNhapId,
                            ChiTietSoLuong = x.ChiTietSoLuong,
                            IsEdit = false

                        }).ToList();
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

        public BaseResponse<MODELBanHang> Insert(PostBanHangRequest request)
        {
            var response = new BaseResponse<MODELBanHang>();
            try
            {
                var add = _mapper.Map<QLBH_BANHANG>(request);
                add.Id = Guid.NewGuid();
                add.NguoiTao = add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NgaySua = DateTime.Now;

                if (request.ListChiTiet != null)
                {
                    double tongTien = 0;
                    var groupListChiTiet = request.ListChiTiet.GroupBy(x => x.HangHoaId);
                    if (groupListChiTiet.Any(g => g.Count() >= 2))
                    {
                        throw new Exception("Không được có 2 sản phẩm trong cùng 1 phiếu nhập");
                    }

                    foreach (var item in request.ListChiTiet)
                    {
                        //==========================================================
                        // VALIDATION
                        //==========================================================
                        //var check = _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET>()
                        //   .Find(x => x.BanHangId == add.Id && x.HangHoaId == item.HangHoaId && !add.IsDeleted);
                        //if (check != null)
                        //    throw new Exception("Mã hàng hóa đã tồn tại trong phiếu này");

                        var itemChiTiet = _phieuNhapService.Get_GiaVon(new PostHangHoaGetAllRequests { HangHoaId = item.HangHoaId, SoLuong = item.SoLuong });
                        if (itemChiTiet.Error)
                        {
                            throw new Exception(itemChiTiet.Message);
                        }

                        if (itemChiTiet.Data.SoLuongTon < item.SoLuong)
                        {
                            throw new Exception($"{itemChiTiet.Data.TenHangHoa} chỉ còn tồn kho là {itemChiTiet.Data.SoLuongTon}");
                        }

                        //==========================================================
                        // XỬ LÝ
                        //==========================================================
                        // Trừ tồn kho
                        var dictSoLuong = ParseChiTietSoLuong(itemChiTiet.Data.ChiTietSoLuong);

                        // Trừ tồn kho
                        TruTonKho(dictSoLuong, item.HangHoaId);

                        // Cập nhật chi tiết số lượng
                        CapNhatBangChiTietSoLuong(add.Id, item.HangHoaId, dictSoLuong);

                        // Thêm chi tiết bán hàng
                        var chiTiet = _mapper.Map<QLBH_BANHANG_CHITIET>(item);
                        chiTiet.Id = Guid.NewGuid();
                        chiTiet.BanHangId = add.Id;
                        chiTiet.DonViTinh = string.IsNullOrEmpty(item.DonViTinh) ? itemChiTiet.Data.DonViTinh : item.DonViTinh;
                        chiTiet.GiaVon = itemChiTiet.Data.GiaVon;
                        chiTiet.PhieuNhapId = itemChiTiet.Data.PhieuNhapId;
                        chiTiet.ThanhTien = chiTiet.DonGiaBan * chiTiet.SoLuong;
                        chiTiet.LoiNhuan = chiTiet.ThanhTien - itemChiTiet.Data.GiaVon;
                        _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET>().Add(chiTiet);
                        tongTien += chiTiet.ThanhTien;
                    }
                    add.TongTien = tongTien;
                }

                _unitOfWork.GetRepository<QLBH_BANHANG>().Add(add);
                _unitOfWork.Commit();

                //response.Data = GetById(new GetByIdRequest { Id = add.Id }).Data;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELBanHang> Update(PostBanHangRequest request)
        {
            var response = new BaseResponse<MODELBanHang>();
            try
            {
                var repoBanHang = _unitOfWork.GetRepository<QLBH_BANHANG>();
                var repoChiTiet = _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET>();
                var repoChiTietSoLuong = _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET_SOLUONG>();

                var banHang = repoBanHang.Find(x => x.Id == request.Id && !x.IsDeleted);
                if (banHang == null)
                    throw new Exception("Không tìm thấy phiếu bán hàng");

                // KHÔNG ĐƯỢC CÓ 2 SẢN PHẨM GIỐNG NHAU TRONG CÙNG 1 PHIẾU NHẬP
                var groupListChiTiet = request.ListChiTiet.GroupBy(x => x.HangHoaId);
                if (groupListChiTiet.Any(g => g.Count() >= 2))
                {
                    throw new Exception("Không được có 2 sản phẩm trong cùng 1 phiếu nhập");
                }

                // --- Cập nhật thông tin chung ---
                banHang.NgaySua = DateTime.Now;
                banHang.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                banHang.NguoiBan = request.NguoiBan;
                banHang.NgayBan = request.NgayBan.Value;

                // --- Hoàn trả tồn kho từ chi tiết cũ ---
                var listChiTietCu = repoChiTiet.GetAll(x => x.BanHangId == banHang.Id).ToList();
                foreach (var ctCu in listChiTietCu)
                {
                    var dictCu = repoChiTietSoLuong
                        .GetAll(x => x.BanHangId == banHang.Id && x.HangHoaId == ctCu.HangHoaId)
                        .ToDictionary(x => x.PhieuNhapId, x => x.SoLuong);

                    HoanTraTonKho(dictCu, ctCu.HangHoaId);
                }
                // Xóa chi tiết cũ + chi tiết số lượng cũ
                if (listChiTietCu.Any())
                {
                    repoChiTiet.DeleteRange(listChiTietCu);

                    var oldSoLuongs = repoChiTietSoLuong.GetAll(x => x.BanHangId == banHang.Id).ToList();
                    if (oldSoLuongs.Any())
                        repoChiTietSoLuong.DeleteRange(oldSoLuongs);
                }

                // --- Thêm chi tiết mới ---
                // --- Lấy danh sách chi tiết cũ ---
                var dictChiTietCu = listChiTietCu.ToDictionary(x => x.HangHoaId, x => x);
                double tongTien = 0;
                // --- Duyệt chi tiết mới ---
                foreach (var item in request.ListChiTiet ?? new List<PostBanHang_ChiTietRequest>())
                {
                    var itemChiTiet = _phieuNhapService.Get_GiaVon(
                        new PostHangHoaGetAllRequests
                        {
                            HangHoaId = item.HangHoaId,
                            SoLuong = item.SoLuong,
                            BanHangId = banHang.Id
                        }
                    );

                    if (itemChiTiet.Error)
                    {
                        throw new Exception(itemChiTiet.Message);
                    }

                    if (itemChiTiet.Data.SoLuongTon < item.SoLuong)
                    {
                        throw new Exception($"{itemChiTiet.Data.TenHangHoa} chỉ còn tồn kho là {itemChiTiet.Data.SoLuongTon}");
                    }

                    var dictSoLuongMoi = ParseChiTietSoLuong(itemChiTiet.Data.ChiTietSoLuong);
                    if (dictChiTietCu.TryGetValue(item.HangHoaId, out var ctCu))
                    {
                        // Đã tồn tại -> kiểm tra thay đổi
                        var dictCu = repoChiTietSoLuong
                            .GetAll(x => x.BanHangId == banHang.Id && x.HangHoaId == item.HangHoaId)
                            .ToDictionary(x => x.PhieuNhapId, x => x.SoLuong);

                        bool isChanged = !dictCu.OrderBy(x => x.Key).SequenceEqual(dictSoLuongMoi.OrderBy(x => x.Key))
                                         || ctCu.DonGiaBan != item.DonGiaBan
                                         || ctCu.SoLuong != item.SoLuong;

                        //if (isChanged)
                        //{
                        // Hoàn trả tồn kho cũ
                        HoanTraTonKho(dictCu, item.HangHoaId);

                        // Trừ tồn kho mới
                        TruTonKho(dictSoLuongMoi, item.HangHoaId);

                        // Cập nhật bảng chi tiết số lượng
                        var oldSoLuong = repoChiTietSoLuong.GetAll(x => x.BanHangId == banHang.Id && x.HangHoaId == item.HangHoaId).ToList();
                        repoChiTietSoLuong.DeleteRange(oldSoLuong);
                        CapNhatBangChiTietSoLuong(banHang.Id, item.HangHoaId, dictSoLuongMoi);

                        // Update chi tiết
                        ctCu.SoLuong = item.SoLuong;
                        ctCu.DonGiaBan = item.DonGiaBan;
                        ctCu.DonViTinh = string.IsNullOrEmpty(item.DonViTinh) ? itemChiTiet.Data.DonViTinh : item.DonViTinh;
                        ctCu.GiaVon = itemChiTiet.Data.GiaVon;
                        ctCu.PhieuNhapId = itemChiTiet.Data.PhieuNhapId;
                        ctCu.ThanhTien = ctCu.DonGiaBan * ctCu.SoLuong;
                        ctCu.LoiNhuan = ctCu.ThanhTien - itemChiTiet.Data.GiaVon;
                        repoChiTiet.Update(ctCu);
                        tongTien += ctCu.ThanhTien;
                        //}
                        dictChiTietCu.Remove(item.HangHoaId);
                    }
                    else
                    {
                        // Chưa có - thêm mới
                        TruTonKho(dictSoLuongMoi, item.HangHoaId);
                        CapNhatBangChiTietSoLuong(banHang.Id, item.HangHoaId, dictSoLuongMoi);

                        var chiTiet = _mapper.Map<QLBH_BANHANG_CHITIET>(item);
                        chiTiet.Id = Guid.NewGuid();
                        chiTiet.BanHangId = banHang.Id;
                        chiTiet.DonViTinh = string.IsNullOrEmpty(item.DonViTinh) ? itemChiTiet.Data.DonViTinh : item.DonViTinh;
                        chiTiet.GiaVon = itemChiTiet.Data.GiaVon;
                        chiTiet.PhieuNhapId = itemChiTiet.Data.PhieuNhapId;
                        chiTiet.ThanhTien = chiTiet.DonGiaBan * chiTiet.SoLuong;
                        chiTiet.LoiNhuan = chiTiet.ThanhTien - itemChiTiet.Data.GiaVon;
                        _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET>().Add(chiTiet);
                        tongTien += chiTiet.ThanhTien;
                    }
                }

                banHang.TongTien = tongTien;
                repoBanHang.Update(banHang);

                _unitOfWork.Commit();
                //response.Data = GetById(new GetByIdRequest { Id = banHang.Id }).Data;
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_BANHANG>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    var listChiTietCu = _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET>()
                            .GetAll(x => x.BanHangId == delete.Id)
                            .ToList();

                    foreach (var ctCu in listChiTietCu)
                    {
                        var dictCu = _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET_SOLUONG>()
                            .GetAll(x => x.BanHangId == delete.Id && x.HangHoaId == ctCu.HangHoaId)
                            .ToDictionary(x => x.PhieuNhapId, x => x.SoLuong);

                        HoanTraTonKho(dictCu, ctCu.HangHoaId);
                    }
                    // Xóa chi tiết cũ + chi tiết số lượng cũ
                    if (listChiTietCu.Any())
                    {
                        _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET>().DeleteRange(listChiTietCu);

                        var oldSoLuongs = _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET_SOLUONG>()
                            .GetAll(x => x.BanHangId == delete.Id)
                            .ToList();
                        if (oldSoLuongs.Any())
                            _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET_SOLUONG>().DeleteRange(oldSoLuongs);
                    }

                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_BANHANG>().Update(delete);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_BANHANG>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        var listChiTietCu = _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET>()
                            .GetAll(x => x.BanHangId == delete.Id)
                            .ToList();

                        foreach (var ctCu in listChiTietCu)
                        {
                            var dictCu = _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET_SOLUONG>()
                                .GetAll(x => x.BanHangId == delete.Id && x.HangHoaId == ctCu.HangHoaId)
                                .ToDictionary(x => x.PhieuNhapId, x => x.SoLuong);

                            HoanTraTonKho(dictCu, ctCu.HangHoaId);
                        }
                        // Xóa chi tiết cũ + chi tiết số lượng cũ
                        if (listChiTietCu.Any())
                        {
                            _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET>().DeleteRange(listChiTietCu);

                            var oldSoLuongs = _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET_SOLUONG>()
                                .GetAll(x => x.BanHangId == delete.Id)
                                .ToList();
                            if (oldSoLuongs.Any())
                                _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET_SOLUONG>().DeleteRange(oldSoLuongs);
                        }

                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.QLBH_BANHANG>().Update(delete);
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
            return response;
        }

        #region Private Method
        private Dictionary<Guid, int> ParseChiTietSoLuong(string? chiTietSoLuong)
        {
            var result = new Dictionary<Guid, int>();
            if (string.IsNullOrWhiteSpace(chiTietSoLuong)) return result;

            var pairs = chiTietSoLuong.Split(';', StringSplitOptions.RemoveEmptyEntries);
            foreach (var pair in pairs)
            {
                var parts = pair.Split(':', StringSplitOptions.RemoveEmptyEntries);
                if (parts.Length == 2 &&
                    Guid.TryParse(parts[0], out var phieuId) &&
                    int.TryParse(parts[1], out var soLuong))
                {
                    result[phieuId] = soLuong;
                }
            }
            return result;
        }

        /// <summary>
        /// Trừ tồn kho theo FIFO
        /// </summary>
        private void TruTonKho(Dictionary<Guid, int> soLuongTheoPhieu, Guid hangHoaId)
        {
            var repoPNCT = _unitOfWork.GetRepository<QLBH_PHIEUNHAP_CHITIET>();

            // Lấy danh sách phiếu nhập FIFO
            var danhSachPN = _unitOfWork.GetRepository<QLBH_PHIEUNHAP>()
                .GetAll(x => soLuongTheoPhieu.Keys.Contains(x.Id) && !x.IsDeleted)
                .OrderBy(x => x.NgayNhap)
                .ToList();

            foreach (var phieu in danhSachPN)
            {
                if (!soLuongTheoPhieu.TryGetValue(phieu.Id, out var soLuongTru)) continue;
                var chiTiets = repoPNCT.GetAll(x => x.PhieuNhapId == phieu.Id && x.HangHoaId == hangHoaId).ToList();

                foreach (var ct in chiTiets)
                {
                    if (soLuongTru <= 0) break;

                    int tonHienTai = ct.SoLuongTon ?? 0;
                    int tru = Math.Min(tonHienTai, soLuongTru);

                    ct.SoLuongTon = tonHienTai - tru;
                    soLuongTru -= tru;
                    repoPNCT.Update(ct);
                }
            }
        }

        private void HoanTraTonKho(Dictionary<Guid, int> soLuongTheoPhieu, Guid hangHoaId)
        {
            var repoPNCT = _unitOfWork.GetRepository<QLBH_PHIEUNHAP_CHITIET>();

            foreach (var kv in soLuongTheoPhieu)
            {
                var phieuId = kv.Key;
                var soLuongHoan = kv.Value;

                var chiTiets = repoPNCT.GetAll(x => x.PhieuNhapId == phieuId && x.HangHoaId == hangHoaId).ToList();
                foreach (var ct in chiTiets)
                {
                    if (soLuongHoan <= 0) break;

                    int tonHienTai = ct.SoLuongTon ?? 0;
                    int maxTon = ct.SoLuong;
                    int cong = Math.Min(soLuongHoan, maxTon - tonHienTai);

                    if (cong <= 0) continue;

                    ct.SoLuongTon = tonHienTai + cong;
                    soLuongHoan -= cong;
                    repoPNCT.Update(ct);
                }
            }
        }


        /// <summary>
        /// Cập nhật bảng chi tiết số lượng (xóa cũ -> ghi mới)
        /// </summary>
        private void CapNhatBangChiTietSoLuong(Guid banHangId, Guid hangHoaId, Dictionary<Guid, int> soLuongTheoPhieu)
        {
            var repoSoLuong = _unitOfWork.GetRepository<QLBH_BANHANG_CHITIET_SOLUONG>();

            // Xóa cũ
            var olds = repoSoLuong.GetAll(x => x.BanHangId == banHangId && x.HangHoaId == hangHoaId).ToList();
            if (olds.Any())
                repoSoLuong.DeleteRange(olds);

            // Thêm mới
            foreach (var kv in soLuongTheoPhieu)
            {
                repoSoLuong.Add(new QLBH_BANHANG_CHITIET_SOLUONG
                {
                    Id = Guid.NewGuid(),
                    BanHangId = banHangId,
                    HangHoaId = hangHoaId,
                    PhieuNhapId = kv.Key,
                    SoLuong = kv.Value
                });
            }
        }
        #endregion
    }
}
