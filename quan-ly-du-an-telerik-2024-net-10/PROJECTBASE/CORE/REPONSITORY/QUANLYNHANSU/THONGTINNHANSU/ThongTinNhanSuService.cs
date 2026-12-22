using Aspose.Cells;
using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;
using MODELS.QUANLYNHANSU.PAYROLL.Requests;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.PHUCAP.Requests;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;
using System.Data;
using System.Drawing;

namespace REPONSITORY.QUANLYNHANSU.THONGTINNHANSU
{
    [RegisterClassAsTransient]
    public partial class ThongTinNhanSuService : IThongTinNhanSuService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;
        public ThongTinNhanSuService(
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
        // lấy danh sách
        public BaseResponse<GetListPagingResponse> GetList(PostThongTinNhanSuGetListPagingRequest request)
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
                    new SqlParameter("@iDonViId", request.DonViId.HasValue ? (object)request.DonViId.Value : DBNull.Value),
                    new SqlParameter("@iPhongBanId", request.PhongBanId.HasValue ? (object)request.PhongBanId.Value : DBNull.Value),
                    new SqlParameter("@iQuocTichId", request.QuocTichId.HasValue ? request.QuocTichId : DBNull.Value),
                    new SqlParameter("@iDanTocId", request.DanTocId.HasValue ? request.DanTocId : DBNull.Value),
                    new SqlParameter("@iTrangThaiLamViec", request.TrangThaiLamViec.HasValue ? request.TrangThaiLamViec : DBNull.Value),
                    new SqlParameter("@iTonGiaoId", request.TonGiaoId.HasValue ? request.TonGiaoId : DBNull.Value),
                    new SqlParameter("@iTrinhDoHocVanId", request.TrinhDoHocVanId.HasValue ? request.TrinhDoHocVanId : DBNull.Value),
                    new SqlParameter("@iLoaiNhanVienId", request.LoaiNhanVienId.HasValue ? request.LoaiNhanVienId : DBNull.Value),
                    new SqlParameter("@iLoaiNhanVienIds", string.IsNullOrWhiteSpace(request.LoaiNhanVienIds) ? (object)DBNull.Value : request.LoaiNhanVienIds),
                    new SqlParameter("@iTrangThaiTraLuong", request.TrangThaiTraLuong.HasValue ? request.TrangThaiTraLuong : DBNull.Value),
                    new SqlParameter("@iTuNgayKyHD", request.TuNgayKyHD.HasValue ? request.TuNgayKyHD : DBNull.Value),
                    new SqlParameter("@iDenNgayKyHD", request.DenNgayKyHD.HasValue ? request.DenNgayKyHD : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    // 04/12/2026: nhóm không thuộc phòng ban (Thời vụ / Đã nghỉ) + dự án — SP thoivu_theo_duan_04-12.sql (chạy SQL trước khi deploy BE)
                    new SqlParameter("@iNhomKhongPB", string.IsNullOrWhiteSpace(request.NhomKhongPB) ? (object)DBNull.Value : request.NhomKhongPB.Trim().ToUpperInvariant()),
                    new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? (object)request.DuAnId.Value : DBNull.Value),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELThongTinNhanSuDs>().ExcuteStoredProcedure("sp_THONGTINNHANSU_GetListPaging", parameters).ToList();
                // Địa chỉ để xem trên bản đồ, chỉ của những người trong danh sách được xem
                var ids = result.Select(x => x.Id).ToList();
                var diaChi = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().GetAll(x => ids.Contains(x.Id)).Select(x => new { x.Id, x.ThuongTru, x.NoiOHienTai }).ToList().ToDictionary(x => x.Id);
                foreach (var x in result) if (diaChi.TryGetValue(x.Id, out var dc)) { x.ThuongTru = dc.ThuongTru; x.NoiOHienTai = dc.NoiOHienTai; }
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
        public BaseResponse<MODELThongTinNhanSu> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELThongTinNhanSu>();
            try
            {
                var result = new MODELThongTinNhanSu();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELThongTinNhanSu>(data);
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
        public BaseResponse<PostThongTinNhanSuRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostThongTinNhanSuRequest>();
            try
            {
                var result = new PostThongTinNhanSuRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostThongTinNhanSuRequest>(data);
                    result.ListLuongCoBan = GetListLuongCoBanChiTiet(result.Id);
                    result.ListPhuCap = GetListPhuCapChiTiet(result.Id);
                    result.ListDienBienBacLuong = GetListDienBienBacLuongChiTiet(result.Id);
                    result.ListDienBienChucDanh = GetListDienBienChucDanhChiTiet(result.Id);
                    result.ListHopDong = GetListHopDongChiTiet(result.Id);
                    result.ListQuaTrinhDaoTao = GetListQuaTrinhDaoTaoChiTiet(result.Id);
                    result.ListQuanHeGiaDinh = GetListQuanHeGiaDinhChiTiet(result.Id);
                    result.ListViTriCongTac = GetListViTriCongTacChiTiet(result.Id);
                    result.ListTheoDoiCongTacNghiHuu = GetListTheoDoiCongTacNghiHuuChiTiet(result.Id);
                    result.ListQuaTrinhBoiDuong = GetListQuaTrinhBoiDuongChiTiet(result.Id);
                    result.ListQuaTrinhCongTac = GetListQuaTrinhCongTacChiTiet(result.Id);
                    result.ListDanhHieuPhongTang = GetListDanhHieuPhongTangChiTiet(result.Id);
                    result.ListLichSuPhapLuat = GetListLichSuPhapLuatChiTiet(result.Id);
                    result.ListDiNuocNgoai = GetListDiNuocNgoaiChiTiet(result.Id);
                    result.ListQuaTrinhLichSu = GetListQuaTrinhLichSuChiTiet(result.Id);
                    LoadKhenThuongKyLuatTab(result);
                    if (!string.IsNullOrEmpty(result.MaNhanSu))
                    {
                        result.DaCoTaiKhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                            .GetAll(p => !p.IsDeleted && p.MaNV != null && p.MaNV.ToLower() == result.MaNhanSu.ToLower())
                            .Any();
                    }
                    // 06/12/2026 — có TK gắn NhanSuId cũng tính là đã có tài khoản (không hiện «Tạo nhanh tài khoản» để tránh TK trùng)
                    if (!result.DaCoTaiKhoan)
                        result.DaCoTaiKhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                            .GetAll(p => !p.IsDeleted && p.NhanSuId == result.Id).Any();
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
        public BaseResponse<MODELThongTinNhanSu> Insert(PostThongTinNhanSuRequest request)
        {
            var response = new BaseResponse<MODELThongTinNhanSu>();
            try
            {
                // [06/12/2026] THÊM MỚI hồ sơ (chỉ đường insert của màn hồ sơ — không đụng đăng ký QR / đồng bộ tài khoản / SP dùng chung):
                // SĐT + CCCD bắt buộc, đúng dạng, lưu dạng chuẩn hoá; CCCD trùng hồ sơ khác (chưa xoá) → chặn, chỉ ra hồ sơ cũ (giống kiểm trùng nhập file).
                request.CCCD = NhanSuChuanHoa.CCCD(request.CCCD);
                request.SoDienThoai = NhanSuChuanHoa.SDT(request.SoDienThoai);
                if (string.IsNullOrEmpty(request.CCCD)) throw new Exception("Thêm mới hồ sơ: bắt buộc nhập Số CCCD / Định danh.");
                if (!NhanSuChuanHoa.CCCDHopLe(request.CCCD)) throw new Exception($"Số CCCD '{request.CCCD}' không hợp lệ: phải đúng 12 chữ số (hoặc CMND cũ 9 chữ số).");
                if (string.IsNullOrEmpty(request.SoDienThoai)) throw new Exception("Thêm mới hồ sơ: bắt buộc nhập Số điện thoại di động.");
                if (!NhanSuChuanHoa.SDTHopLe(request.SoDienThoai)) throw new Exception($"Số điện thoại '{request.SoDienThoai}' không hợp lệ: phải gồm 10 chữ số, bắt đầu bằng 0.");
                var cccdMoi = request.CCCD;
                // [12/12/2026] đa đơn vị cách B (một người một hồ sơ): dò trùng trên TOÀN CSDL, không chỉ hồ sơ đơn vị mình thấy (RLS) — ThongTinNhanSuService.CccdToanCsdl.cs
                KiemTrungCccdToanCsdl(cccdMoi, null, "Mở hồ sơ đó để cập nhật thay vì thêm mới.");

                if (string.IsNullOrWhiteSpace(request.MaNhanSu))
                {
                    request.MaNhanSu = GenerateMaNhanSu(request.HoTen, null, request.LoaiNhanVienId, request.ChucVuId);
                }
                else
                {
                    request.MaNhanSu = request.MaNhanSu.Trim();
                    KiemQuyCachMaNhanSu(request.MaNhanSu, request.HoTen, request.LoaiNhanVienId, request.ChucVuId);
                    var checkIn = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Find(p => !p.IsDeleted && p.MaNhanSu != null && (p.MaNhanSu.ToLower() == request.MaNhanSu.ToLower()));
                    if (checkIn is not null)
                    {
                        throw new Exception("Dữ liệu bị trùng lặp, vui lòng nhập lại!");
                    }
                }
                var add = _mapper.Map<ENTITIES.DBContent.THONGTINNHANSU>(request);
                // Cấp Id NGAY (DB chỉ sinh Id khi lưu) — trước đây ảnh đại diện + bản ghi con của nhân sự mới gắn vào Guid rỗng 0000…
                if (add.Id == Guid.Empty) add.Id = Guid.NewGuid();
                add.MaNhanSu = request.MaNhanSu;
                add.HinhAnh = UploadAvata(request.FolderUpload, "", add.Id.ToString());
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Add(add);

                //Thêm thông tin phụ cấp
                if (request.ListPhuCap.Count() > 0)
                {
                    foreach (var phucap in request.ListPhuCap)
                    {
                        var addphucap = _mapper.Map<ENTITIES.DBContent.THONGTINNHANSU_PHUCAP>(phucap);
                        addphucap.Id = (phucap.Id != null || phucap.Id != Guid.Empty ? phucap.Id : Guid.NewGuid());
                        addphucap.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                        addphucap.NgayTao = DateTime.Now;
                        addphucap.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        addphucap.NgaySua = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU_PHUCAP>().Add(addphucap);
                    }
                }

                //Thêm thông tin lương cơ bản
                if (request.ListLuongCoBan != null && request.ListLuongCoBan.Count > 0)
                {
                    foreach (var item in request.ListLuongCoBan)
                    {
                        var dbLuong = _mapper.Map<ENTITIES.DBContent.NHANSU_LUONGCOBAN>(item);
                        dbLuong.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbLuong.NhanSuId = add.Id;
                        dbLuong.NgayTao = DateTime.Now;
                        dbLuong.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbLuong.NgaySua = DateTime.Now;
                        dbLuong.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbLuong.IsActived = true;
                        dbLuong.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_LUONGCOBAN>().Add(dbLuong);
                    }
                }

                //Thêm thông tin diễn biến bậc lương
                if (request.ListDienBienBacLuong != null && request.ListDienBienBacLuong.Count > 0)
                {
                    foreach (var item in request.ListDienBienBacLuong)
                    {
                        var dbBacLuong = _mapper.Map<ENTITIES.DBContent.NHANSU_DIENBIENBACLUONG>(item);
                        dbBacLuong.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbBacLuong.NhanSuId = add.Id;
                        dbBacLuong.NgayTao = DateTime.Now;
                        dbBacLuong.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbBacLuong.NgaySua = DateTime.Now;
                        dbBacLuong.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbBacLuong.IsActived = true;
                        dbBacLuong.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DIENBIENBACLUONG>().Add(dbBacLuong);
                    }
                }

                //Thêm thông tin diễn biến chức danh
                if (request.ListDienBienChucDanh != null && request.ListDienBienChucDanh.Count > 0)
                {
                    foreach (var item in request.ListDienBienChucDanh)
                    {
                        var dbChucDanh = _mapper.Map<ENTITIES.DBContent.NHANSU_DIENBIENCHUCDANH>(item);
                        dbChucDanh.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbChucDanh.NhanSuId = add.Id;
                        dbChucDanh.NgayTao = DateTime.Now;
                        dbChucDanh.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbChucDanh.NgaySua = DateTime.Now;
                        dbChucDanh.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbChucDanh.IsActived = true;
                        dbChucDanh.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DIENBIENCHUCDANH>().Add(dbChucDanh);
                    }
                }

                //Thêm thông tin hợp đồng
                if (request.ListHopDong != null && request.ListHopDong.Count > 0)
                {
                    foreach (var item in request.ListHopDong)
                    {
                        var dbHopDong = _mapper.Map<ENTITIES.DBContent.NHANSU_QUANLYHOPDONG>(item);
                        dbHopDong.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbHopDong.NhanSuId = add.Id;
                        dbHopDong.NgayTao = DateTime.Now;
                        dbHopDong.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbHopDong.NgaySua = DateTime.Now;
                        dbHopDong.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbHopDong.IsActived = true;
                        dbHopDong.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYHOPDONG>().Add(dbHopDong);
                    }
                }

                //Thêm thông tin quá trình đào tạo
                if (request.ListQuaTrinhDaoTao != null && request.ListQuaTrinhDaoTao.Count > 0)
                {
                    foreach (var item in request.ListQuaTrinhDaoTao)
                    {
                        var dbDaoTao = _mapper.Map<ENTITIES.DBContent.NHANSU_QUATRINHDAOTAO>(item);
                        dbDaoTao.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbDaoTao.NhanSuId = add.Id;
                        dbDaoTao.NgayTao = DateTime.Now;
                        dbDaoTao.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbDaoTao.NgaySua = DateTime.Now;
                        dbDaoTao.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbDaoTao.IsActived = true;
                        dbDaoTao.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINHDAOTAO>().Add(dbDaoTao);
                    }
                }

                //Thêm thông tin quan hệ gia đình
                if (request.ListQuanHeGiaDinh != null && request.ListQuanHeGiaDinh.Count > 0)
                {
                    foreach (var item in request.ListQuanHeGiaDinh)
                    {
                        var dbQHGiaDinh = _mapper.Map<ENTITIES.DBContent.NHANSU_QUANHEGIADINH>(item);
                        dbQHGiaDinh.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbQHGiaDinh.NhanSuId = add.Id;
                        dbQHGiaDinh.NgayTao = DateTime.Now;
                        dbQHGiaDinh.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbQHGiaDinh.NgaySua = DateTime.Now;
                        dbQHGiaDinh.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbQHGiaDinh.IsActived = true;
                        dbQHGiaDinh.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANHEGIADINH>().Add(dbQHGiaDinh);
                    }
                }

                //Thêm thông tin quá trình điều động (vị trí công tác)
                if (request.ListViTriCongTac != null && request.ListViTriCongTac.Count > 0)
                {
                    foreach (var item in request.ListViTriCongTac)
                    {
                        var dbViTriCongTac = _mapper.Map<ENTITIES.DBContent.NHANSU_VITRICONGTAC>(item);
                        dbViTriCongTac.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbViTriCongTac.NhanSuId = add.Id;
                        dbViTriCongTac.LoaiLuanChuyenId = 2;
                        dbViTriCongTac.NgayTao = DateTime.Now;
                        dbViTriCongTac.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbViTriCongTac.NgaySua = DateTime.Now;
                        dbViTriCongTac.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbViTriCongTac.IsActived = true;
                        dbViTriCongTac.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_VITRICONGTAC>().Add(dbViTriCongTac);
                    }
                }

                //Thêm thông tin theo dõi chuyển công tác, chấm dứt, nghỉ hưu (luân chuyển ngoài)
                if (request.ListTheoDoiCongTacNghiHuu != null && request.ListTheoDoiCongTacNghiHuu.Count > 0)
                {
                    foreach (var item in request.ListTheoDoiCongTacNghiHuu)
                    {
                        var dbTheoDoi = _mapper.Map<ENTITIES.DBContent.NHANSU_VITRICONGTAC>(item);
                        dbTheoDoi.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbTheoDoi.NhanSuId = add.Id;
                        dbTheoDoi.LoaiLuanChuyenId = item.LoaiLuanChuyenId;
                        dbTheoDoi.NgayTao = DateTime.Now;
                        dbTheoDoi.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbTheoDoi.NgaySua = DateTime.Now;
                        dbTheoDoi.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbTheoDoi.IsActived = true;
                        dbTheoDoi.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_VITRICONGTAC>().Add(dbTheoDoi);
                    }
                }

                //Thêm thông tin quá trình công tác
                if (request.ListQuaTrinhCongTac != null && request.ListQuaTrinhCongTac.Count > 0)
                {
                    foreach (var item in request.ListQuaTrinhCongTac)
                    {
                        var dbCongTac = _mapper.Map<ENTITIES.DBContent.NHANSU_QUATRINH_CONGTAC>(item);
                        dbCongTac.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbCongTac.NhanSuId = add.Id;
                        dbCongTac.NgayTao = DateTime.Now;
                        dbCongTac.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbCongTac.NgaySua = DateTime.Now;
                        dbCongTac.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbCongTac.IsActived = true;
                        dbCongTac.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINH_CONGTAC>().Add(dbCongTac);
                    }
                }

                //Thêm thông tin danh hiệu phong tặng
                if (request.ListDanhHieuPhongTang != null && request.ListDanhHieuPhongTang.Count > 0)
                {
                    foreach (var item in request.ListDanhHieuPhongTang)
                    {
                        var dbDanhHieu = _mapper.Map<ENTITIES.DBContent.NHANSU_DANHHIEU_PHONGTANG>(item);
                        dbDanhHieu.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbDanhHieu.NhanSuId = add.Id;
                        dbDanhHieu.NgayTao = DateTime.Now;
                        dbDanhHieu.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbDanhHieu.NgaySua = DateTime.Now;
                        dbDanhHieu.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbDanhHieu.IsActived = true;
                        dbDanhHieu.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DANHHIEU_PHONGTANG>().Add(dbDanhHieu);
                    }
                }

                //Thêm thông tin lịch sử xử lý theo pháp luật
                if (request.ListLichSuPhapLuat != null && request.ListLichSuPhapLuat.Count > 0)
                {
                    foreach (var item in request.ListLichSuPhapLuat)
                    {
                        var dbPhapLuat = _mapper.Map<ENTITIES.DBContent.NHANSU_LICHSU_PHAPLUAT>(item);
                        dbPhapLuat.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbPhapLuat.NhanSuId = add.Id;
                        dbPhapLuat.NgayTao = DateTime.Now;
                        dbPhapLuat.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbPhapLuat.NgaySua = DateTime.Now;
                        dbPhapLuat.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbPhapLuat.IsActived = true;
                        dbPhapLuat.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_LICHSU_PHAPLUAT>().Add(dbPhapLuat);
                    }
                }

                //Thêm thông tin đi nước ngoài
                if (request.ListDiNuocNgoai != null && request.ListDiNuocNgoai.Count > 0)
                {
                    foreach (var item in request.ListDiNuocNgoai)
                    {
                        var dbNuocNgoai = _mapper.Map<ENTITIES.DBContent.NHANSU_NUOCNGOAI_DADI>(item);
                        dbNuocNgoai.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbNuocNgoai.NhanSuId = add.Id;
                        dbNuocNgoai.NgayTao = DateTime.Now;
                        dbNuocNgoai.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbNuocNgoai.NgaySua = DateTime.Now;
                        dbNuocNgoai.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbNuocNgoai.IsActived = true;
                        dbNuocNgoai.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_NUOCNGOAI_DADI>().Add(dbNuocNgoai);
                    }
                }

                //Thêm thông tin quá trình lịch sử
                if (request.ListQuaTrinhLichSu != null && request.ListQuaTrinhLichSu.Count > 0)
                {
                    foreach (var item in request.ListQuaTrinhLichSu)
                    {
                        var dbQuaTrinhLichSu = _mapper.Map<ENTITIES.DBContent.NHANSU_QUATRINH_LICHSU>(item);
                        dbQuaTrinhLichSu.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                        dbQuaTrinhLichSu.NhanSuId = add.Id;
                        dbQuaTrinhLichSu.NgayTao = DateTime.Now;
                        dbQuaTrinhLichSu.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbQuaTrinhLichSu.NgaySua = DateTime.Now;
                        dbQuaTrinhLichSu.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        dbQuaTrinhLichSu.IsActived = true;
                        dbQuaTrinhLichSu.IsDeleted = false;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINH_LICHSU>().Add(dbQuaTrinhLichSu);
                    }
                }

                if (request.ListLuongCoBan != null && request.ListLuongCoBan.Count > 0) GhiLuongCoBanVaoQuaTrinh(add.Id, request.ListLuongCoBan);   // 03/12: một nguồn với Quá trình thâm niên
                _unitOfWork.Commit();
                LuuVetNhanSu(add.Id);   // vết hồ sơ + diễn biến loại → tính lương đúng ở mọi thời điểm

                response.Data = _mapper.Map<MODELThongTinNhanSu>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ThongBaoTrungCccdCsdl(ex) ?? ex.Message;
            }

            return response;
        }
        //UPDATE
        public BaseResponse<MODELThongTinNhanSu> Update(PostThongTinNhanSuRequest request)
        {
            var response = new BaseResponse<MODELThongTinNhanSu>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().GetAll(x => x.MaNhanSu == request.MaNhanSu && !x.IsDeleted && x.Id != request.Id);
                if (checkExist.Any())
                {
                    throw new Exception("Mã nhân sự đã tồn tại, vui lòng nhập mã khác");
                }

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    // [12/12/2026] đổi CCCD → kiểm trùng toàn CSDL (một người một hồ sơ); CSDL còn chặn bằng chỉ mục UX_THONGTINNHANSU_CCCD_Khoa
                    if (request.CCCD != null && NhanSuChuanHoa.CCCD(request.CCCD) != NhanSuChuanHoa.CCCD(update.CCCD))
                        KiemTrungCccdToanCsdl(NhanSuChuanHoa.CCCD(request.CCCD), update.Id, "Kiểm tra lại số CCCD.");
                    var oldMaNhanSu = update.MaNhanSu;
                    if (!string.IsNullOrWhiteSpace(request.MaNhanSu) && !string.Equals(request.MaNhanSu.Trim(), oldMaNhanSu?.Trim(), StringComparison.OrdinalIgnoreCase))
                        KiemQuyCachMaNhanSu(request.MaNhanSu.Trim(), request.HoTen ?? update.HoTen, request.LoaiNhanVienId ?? update.LoaiNhanVienId, request.ChucVuId ?? update.ChucVuId);

                    _mapper.Map(request, update);
                    update.HinhAnh = UploadAvata(request.FolderUpload, update.HinhAnh, update.Id.ToString());
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;
                    update.HeSoLuong = request?.HeSoLuong ?? 0;
                    _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Update(update);

                    if (!request.IsChangeProfile)
                    {
                        //Cập nhật thông tin phụ cấp
                        if (request.ListPhuCap.Count() > 0 || request.ListPhuCap.Count() == 0)
                        {
                            var ListPhuCapConHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU_PHUCAP>().GetAll(x => x.NhanSuId == update.Id && x.IsDeleted != true).ToList();
                            var ListPhuCapConLayId = request.ListPhuCap.Select(x => x.Id).ToList();
                            var ListPhuCapConCanXoa = ListPhuCapConHienTai.Where(X => !ListPhuCapConLayId.Contains(X.Id)).ToList();
                            if (ListPhuCapConCanXoa.Count() > 0)
                            {
                                _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU_PHUCAP>().DeleteRange(ListPhuCapConCanXoa);
                            }

                            foreach (var phucap in request.ListPhuCap)
                            {
                                var checkPhuCap = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU_PHUCAP>().Find(x => x.Id == phucap.Id);
                                if (checkPhuCap == null)
                                {
                                    var addphucap = _mapper.Map<ENTITIES.DBContent.THONGTINNHANSU_PHUCAP>(phucap);
                                    addphucap.Id = (phucap.Id != null || phucap.Id != Guid.Empty ? phucap.Id : Guid.NewGuid());
                                    addphucap.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                                    addphucap.NgayTao = DateTime.Now;
                                    addphucap.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                                    addphucap.NgaySua = DateTime.Now;

                                    _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU_PHUCAP>().Add(addphucap);
                                }
                                else
                                {
                                    _mapper.Map(phucap, checkPhuCap);
                                    checkPhuCap.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                                    checkPhuCap.NgaySua = DateTime.Now;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU_PHUCAP>().Update(checkPhuCap);
                                }
                            }
                        }

                        //Cập nhật thông tin lương cơ bản
                        if (request.ListLuongCoBan != null)
                        {
                            var listDbLuongHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_LUONGCOBAN>()
                                .GetAll(x => x.NhanSuId == update.Id && !x.IsDeleted).ToList();
                            var clientIds = request.ListLuongCoBan.Select(x => x.Id).ToList();

                            var canXoa = listDbLuongHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                            if (canXoa.Count > 0)
                            {
                                foreach (var itemXoa in canXoa)
                                {
                                    itemXoa.IsDeleted = true;
                                    itemXoa.NgayXoa = DateTime.Now;
                                    itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_LUONGCOBAN>().Update(itemXoa);
                                }
                            }

                            foreach (var item in request.ListLuongCoBan)
                            {
                                var entity = listDbLuongHienTai.Find(x => x.Id == item.Id);
                                if (entity != null)
                                {
                                    _mapper.Map(item, entity);
                                    entity.NgaySua = DateTime.Now;
                                    entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_LUONGCOBAN>().Update(entity);
                                }
                                else
                                {
                                    var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_LUONGCOBAN>(item);
                                    newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                    newEntity.NhanSuId = update.Id;
                                    newEntity.NgayTao = DateTime.Now;
                                    newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.NgaySua = DateTime.Now;
                                    newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.IsActived = true;
                                    newEntity.IsDeleted = false;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_LUONGCOBAN>().Add(newEntity);
                                }
                            }
                        }

                        //Cập nhật thông tin diễn biến bậc lương
                        if (request.ListDienBienBacLuong != null)
                        {
                            var listDbHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DIENBIENBACLUONG>()
                                .GetAll(x => x.NhanSuId == update.Id && !x.IsDeleted).ToList();
                            var clientIds = request.ListDienBienBacLuong.Select(x => x.Id).ToList();

                            var canXoa = listDbHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                            if (canXoa.Count > 0)
                            {
                                foreach (var itemXoa in canXoa)
                                {
                                    itemXoa.IsDeleted = true;
                                    itemXoa.NgayXoa = DateTime.Now;
                                    itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DIENBIENBACLUONG>().Update(itemXoa);
                                }
                            }

                            foreach (var item in request.ListDienBienBacLuong)
                            {
                                var entity = listDbHienTai.Find(x => x.Id == item.Id);
                                if (entity != null)
                                {
                                    _mapper.Map(item, entity);
                                    entity.NgaySua = DateTime.Now;
                                    entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DIENBIENBACLUONG>().Update(entity);
                                }
                                else
                                {
                                    var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_DIENBIENBACLUONG>(item);
                                    newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                    newEntity.NhanSuId = update.Id;
                                    newEntity.NgayTao = DateTime.Now;
                                    newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.NgaySua = DateTime.Now;
                                    newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.IsActived = true;
                                    newEntity.IsDeleted = false;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DIENBIENBACLUONG>().Add(newEntity);
                                }
                            }
                        }

                        //Cập nhật thông tin diễn biến chức danh
                        if (request.ListDienBienChucDanh != null)
                        {
                            var listDbChucDanhHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DIENBIENCHUCDANH>()
                                .GetAll(x => x.NhanSuId == update.Id && !x.IsDeleted).ToList();
                            var clientIds = request.ListDienBienChucDanh.Select(x => x.Id).ToList();

                            var canXoa = listDbChucDanhHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                            if (canXoa.Count > 0)
                            {
                                foreach (var itemXoa in canXoa)
                                {
                                    itemXoa.IsDeleted = true;
                                    itemXoa.NgayXoa = DateTime.Now;
                                    itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DIENBIENCHUCDANH>().Update(itemXoa);
                                }
                            }

                            foreach (var item in request.ListDienBienChucDanh)
                            {
                                var entity = listDbChucDanhHienTai.Find(x => x.Id == item.Id);
                                if (entity != null)
                                {
                                    _mapper.Map(item, entity);
                                    entity.NgaySua = DateTime.Now;
                                    entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DIENBIENCHUCDANH>().Update(entity);
                                }
                                else
                                {
                                    var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_DIENBIENCHUCDANH>(item);
                                    newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                    newEntity.NhanSuId = update.Id;
                                    newEntity.NgayTao = DateTime.Now;
                                    newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.NgaySua = DateTime.Now;
                                    newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.IsActived = true;
                                    newEntity.IsDeleted = false;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DIENBIENCHUCDANH>().Add(newEntity);
                                }
                            }
                        }

                        //Cập nhật thông tin hợp đồng
                        if (request.ListHopDong != null)
                        {
                            var listDbHopDongHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYHOPDONG>()
                                .GetAll(x => x.NhanSuId == update.Id && !x.IsDeleted).ToList();
                            var clientIds = request.ListHopDong.Select(x => x.Id).ToList();

                            var canXoa = listDbHopDongHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                            if (canXoa.Count > 0)
                            {
                                foreach (var itemXoa in canXoa)
                                {
                                    itemXoa.IsDeleted = true;
                                    itemXoa.NgayXoa = DateTime.Now;
                                    itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYHOPDONG>().Update(itemXoa);
                                }
                            }

                            foreach (var item in request.ListHopDong)
                            {
                                var entity = listDbHopDongHienTai.Find(x => x.Id == item.Id);
                                if (entity != null)
                                {
                                    _mapper.Map(item, entity);
                                    entity.NgaySua = DateTime.Now;
                                    entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYHOPDONG>().Update(entity);
                                }
                                else
                                {
                                    var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_QUANLYHOPDONG>(item);
                                    newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                    newEntity.NhanSuId = update.Id;
                                    newEntity.NgayTao = DateTime.Now;
                                    newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.NgaySua = DateTime.Now;
                                    newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.IsActived = true;
                                    newEntity.IsDeleted = false;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYHOPDONG>().Add(newEntity);
                                }
                            }
                        }

                        //Cập nhật thông tin quá trình đào tạo
                        if (request.ListQuaTrinhDaoTao != null)
                        {
                            var listDbDaoTaoHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINHDAOTAO>()
                                .GetAll(x => x.NhanSuId == update.Id && !x.IsDeleted).ToList();
                            var clientIds = request.ListQuaTrinhDaoTao.Select(x => x.Id).ToList();

                            var canXoa = listDbDaoTaoHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                            if (canXoa.Count > 0)
                            {
                                foreach (var itemXoa in canXoa)
                                {
                                    itemXoa.IsDeleted = true;
                                    itemXoa.NgayXoa = DateTime.Now;
                                    itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINHDAOTAO>().Update(itemXoa);
                                }
                            }

                            foreach (var item in request.ListQuaTrinhDaoTao)
                            {
                                var entity = listDbDaoTaoHienTai.Find(x => x.Id == item.Id);
                                if (entity != null)
                                {
                                    _mapper.Map(item, entity);
                                    entity.NgaySua = DateTime.Now;
                                    entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINHDAOTAO>().Update(entity);
                                }
                                else
                                {
                                    var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_QUATRINHDAOTAO>(item);
                                    newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                    newEntity.NhanSuId = update.Id;
                                    newEntity.NgayTao = DateTime.Now;
                                    newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.NgaySua = DateTime.Now;
                                    newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.IsActived = true;
                                    newEntity.IsDeleted = false;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINHDAOTAO>().Add(newEntity);
                                }
                            }
                        }
                    }

                    //Cập nhật thông tin quan hệ gia đình
                    if (request.ListQuanHeGiaDinh != null)
                    {
                        var listDbQHGiaDinhHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANHEGIADINH>()
                            .GetAll(x => x.NhanSuId == update.Id && !x.IsDeleted).ToList();
                        var clientIds = request.ListQuanHeGiaDinh.Select(x => x.Id).ToList();

                        var canXoa = listDbQHGiaDinhHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                        if (canXoa.Count > 0)
                        {
                            foreach (var itemXoa in canXoa)
                            {
                                itemXoa.IsDeleted = true;
                                itemXoa.NgayXoa = DateTime.Now;
                                itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANHEGIADINH>().Update(itemXoa);
                            }
                        }

                        foreach (var item in request.ListQuanHeGiaDinh)
                        {
                            var entity = listDbQHGiaDinhHienTai.Find(x => x.Id == item.Id);
                            if (entity != null)
                            {
                                _mapper.Map(item, entity);
                                entity.NgaySua = DateTime.Now;
                                entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANHEGIADINH>().Update(entity);
                            }
                            else
                            {
                                var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_QUANHEGIADINH>(item);
                                newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                newEntity.NhanSuId = update.Id;
                                newEntity.NgayTao = DateTime.Now;
                                newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                newEntity.NgaySua = DateTime.Now;
                                newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                newEntity.IsActived = true;
                                newEntity.IsDeleted = false;
                                _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANHEGIADINH>().Add(newEntity);
                            }
                        }
                    }

                    if (!request.IsChangeProfile)
                    {
                        //Cập nhật thông tin quá trình điều động (vị trí công tác - chuyển nội bộ)
                        if (request.ListViTriCongTac != null)
                        {
                            var listDbViTriCongTacHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_VITRICONGTAC>()
                                .GetAll(x => x.NhanSuId == update.Id && x.LoaiLuanChuyenId == 2 && !x.IsDeleted).ToList();
                            var clientIds = request.ListViTriCongTac.Select(x => x.Id).ToList();

                            var canXoa = listDbViTriCongTacHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                            if (canXoa.Count > 0)
                            {
                                foreach (var itemXoa in canXoa)
                                {
                                    itemXoa.IsDeleted = true;
                                    itemXoa.NgayXoa = DateTime.Now;
                                    itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_VITRICONGTAC>().Update(itemXoa);
                                }
                            }

                            foreach (var item in request.ListViTriCongTac)
                            {
                                var entity = listDbViTriCongTacHienTai.Find(x => x.Id == item.Id);
                                if (entity != null)
                                {
                                    _mapper.Map(item, entity);
                                    entity.LoaiLuanChuyenId = 2;
                                    entity.NgaySua = DateTime.Now;
                                    entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_VITRICONGTAC>().Update(entity);
                                }
                                else
                                {
                                    var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_VITRICONGTAC>(item);
                                    newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                    newEntity.NhanSuId = update.Id;
                                    newEntity.LoaiLuanChuyenId = 2;
                                    newEntity.NgayTao = DateTime.Now;
                                    newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.NgaySua = DateTime.Now;
                                    newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.IsActived = true;
                                    newEntity.IsDeleted = false;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_VITRICONGTAC>().Add(newEntity);
                                }
                            }
                        }

                        //Cập nhật thông tin theo dõi chuyển công tác, chấm dứt, nghỉ hưu (luân chuyển ngoài: LoaiLuanChuyenId != 2)
                        if (request.ListTheoDoiCongTacNghiHuu != null)
                        {
                            var listDbTheoDoiHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_VITRICONGTAC>()
                                .GetAll(x => x.NhanSuId == update.Id && x.LoaiLuanChuyenId != 2 && !x.IsDeleted).ToList();
                            var clientIds = request.ListTheoDoiCongTacNghiHuu.Select(x => x.Id).ToList();

                            var canXoa = listDbTheoDoiHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                            if (canXoa.Count > 0)
                            {
                                foreach (var itemXoa in canXoa)
                                {
                                    itemXoa.IsDeleted = true;
                                    itemXoa.NgayXoa = DateTime.Now;
                                    itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_VITRICONGTAC>().Update(itemXoa);
                                }
                            }

                            foreach (var item in request.ListTheoDoiCongTacNghiHuu)
                            {
                                var entity = listDbTheoDoiHienTai.Find(x => x.Id == item.Id);
                                if (entity != null)
                                {
                                    _mapper.Map(item, entity);
                                    entity.LoaiLuanChuyenId = item.LoaiLuanChuyenId;
                                    entity.NgaySua = DateTime.Now;
                                    entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_VITRICONGTAC>().Update(entity);
                                }
                                else
                                {
                                    var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_VITRICONGTAC>(item);
                                    newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                    newEntity.NhanSuId = update.Id;
                                    newEntity.LoaiLuanChuyenId = item.LoaiLuanChuyenId;
                                    newEntity.NgayTao = DateTime.Now;
                                    newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.NgaySua = DateTime.Now;
                                    newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.IsActived = true;
                                    newEntity.IsDeleted = false;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_VITRICONGTAC>().Add(newEntity);
                                }
                            }
                        }

                        //Cập nhật thông tin quá trình công tác
                        if (request.ListQuaTrinhCongTac != null)
                        {
                            var listDbCongTacHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINH_CONGTAC>()
                                .GetAll(x => x.NhanSuId == update.Id && !x.IsDeleted).ToList();
                            var clientIds = request.ListQuaTrinhCongTac.Select(x => x.Id).ToList();

                            var canXoa = listDbCongTacHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                            if (canXoa.Count > 0)
                            {
                                foreach (var itemXoa in canXoa)
                                {
                                    itemXoa.IsDeleted = true;
                                    itemXoa.NgayXoa = DateTime.Now;
                                    itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINH_CONGTAC>().Update(itemXoa);
                                }
                            }

                            foreach (var item in request.ListQuaTrinhCongTac)
                            {
                                var entity = listDbCongTacHienTai.Find(x => x.Id == item.Id);
                                if (entity != null)
                                {
                                    _mapper.Map(item, entity);
                                    entity.NgaySua = DateTime.Now;
                                    entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINH_CONGTAC>().Update(entity);
                                }
                                else
                                {
                                    var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_QUATRINH_CONGTAC>(item);
                                    newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                    newEntity.NhanSuId = update.Id;
                                    newEntity.NgayTao = DateTime.Now;
                                    newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.NgaySua = DateTime.Now;
                                    newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.IsActived = true;
                                    newEntity.IsDeleted = false;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINH_CONGTAC>().Add(newEntity);
                                }
                            }
                        }

                        //Cập nhật thông tin danh hiệu phong tặng
                        if (request.ListDanhHieuPhongTang != null)
                        {
                            var listDbDanhHieuHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DANHHIEU_PHONGTANG>()
                                .GetAll(x => x.NhanSuId == update.Id && !x.IsDeleted).ToList();
                            var clientIds = request.ListDanhHieuPhongTang.Select(x => x.Id).ToList();

                            var canXoa = listDbDanhHieuHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                            if (canXoa.Count > 0)
                            {
                                foreach (var itemXoa in canXoa)
                                {
                                    itemXoa.IsDeleted = true;
                                    itemXoa.NgayXoa = DateTime.Now;
                                    itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DANHHIEU_PHONGTANG>().Update(itemXoa);
                                }
                            }

                            foreach (var item in request.ListDanhHieuPhongTang)
                            {
                                var entity = listDbDanhHieuHienTai.Find(x => x.Id == item.Id);
                                if (entity != null)
                                {
                                    _mapper.Map(item, entity);
                                    entity.NgaySua = DateTime.Now;
                                    entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DANHHIEU_PHONGTANG>().Update(entity);
                                }
                                else
                                {
                                    var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_DANHHIEU_PHONGTANG>(item);
                                    newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                    newEntity.NhanSuId = update.Id;
                                    newEntity.NgayTao = DateTime.Now;
                                    newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.NgaySua = DateTime.Now;
                                    newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.IsActived = true;
                                    newEntity.IsDeleted = false;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_DANHHIEU_PHONGTANG>().Add(newEntity);
                                }
                            }
                        }

                        //Cập nhật thông tin lịch sử xử lý theo pháp luật
                        if (request.ListLichSuPhapLuat != null)
                        {
                            var listDbPhapLuatHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_LICHSU_PHAPLUAT>()
                                .GetAll(x => x.NhanSuId == update.Id && !x.IsDeleted).ToList();
                            var clientIds = request.ListLichSuPhapLuat.Select(x => x.Id).ToList();

                            var canXoa = listDbPhapLuatHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                            if (canXoa.Count > 0)
                            {
                                foreach (var itemXoa in canXoa)
                                {
                                    itemXoa.IsDeleted = true;
                                    itemXoa.NgayXoa = DateTime.Now;
                                    itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_LICHSU_PHAPLUAT>().Update(itemXoa);
                                }
                            }

                            foreach (var item in request.ListLichSuPhapLuat)
                            {
                                var entity = listDbPhapLuatHienTai.Find(x => x.Id == item.Id);
                                if (entity != null)
                                {
                                    _mapper.Map(item, entity);
                                    entity.NgaySua = DateTime.Now;
                                    entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_LICHSU_PHAPLUAT>().Update(entity);
                                }
                                else
                                {
                                    var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_LICHSU_PHAPLUAT>(item);
                                    newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                    newEntity.NhanSuId = update.Id;
                                    newEntity.NgayTao = DateTime.Now;
                                    newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.NgaySua = DateTime.Now;
                                    newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.IsActived = true;
                                    newEntity.IsDeleted = false;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_LICHSU_PHAPLUAT>().Add(newEntity);
                                }
                            }
                        }

                        //Cập nhật thông tin đi nước ngoài
                        if (request.ListDiNuocNgoai != null)
                        {
                            var listDbNuocNgoaiHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_NUOCNGOAI_DADI>()
                                .GetAll(x => x.NhanSuId == update.Id && !x.IsDeleted).ToList();
                            var clientIds = request.ListDiNuocNgoai.Select(x => x.Id).ToList();

                            var canXoa = listDbNuocNgoaiHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                            if (canXoa.Count > 0)
                            {
                                foreach (var itemXoa in canXoa)
                                {
                                    itemXoa.IsDeleted = true;
                                    itemXoa.NgayXoa = DateTime.Now;
                                    itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_NUOCNGOAI_DADI>().Update(itemXoa);
                                }
                            }

                            foreach (var item in request.ListDiNuocNgoai)
                            {
                                var entity = listDbNuocNgoaiHienTai.Find(x => x.Id == item.Id);
                                if (entity != null)
                                {
                                    _mapper.Map(item, entity);
                                    entity.NgaySua = DateTime.Now;
                                    entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_NUOCNGOAI_DADI>().Update(entity);
                                }
                                else
                                {
                                    var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_NUOCNGOAI_DADI>(item);
                                    newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                    newEntity.NhanSuId = update.Id;
                                    newEntity.NgayTao = DateTime.Now;
                                    newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.NgaySua = DateTime.Now;
                                    newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.IsActived = true;
                                    newEntity.IsDeleted = false;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_NUOCNGOAI_DADI>().Add(newEntity);
                                }
                            }
                        }

                        //Cập nhật thông tin quá trình lịch sử
                        if (request.ListQuaTrinhLichSu != null)
                        {
                            var listDbQuaTrinhLichSuHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINH_LICHSU>()
                                .GetAll(x => x.NhanSuId == update.Id && !x.IsDeleted).ToList();
                            var clientIds = request.ListQuaTrinhLichSu.Select(x => x.Id).ToList();

                            var canXoa = listDbQuaTrinhLichSuHienTai.Where(x => !clientIds.Contains(x.Id)).ToList();
                            if (canXoa.Count > 0)
                            {
                                foreach (var itemXoa in canXoa)
                                {
                                    itemXoa.IsDeleted = true;
                                    itemXoa.NgayXoa = DateTime.Now;
                                    itemXoa.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINH_LICHSU>().Update(itemXoa);
                                }
                            }

                            foreach (var item in request.ListQuaTrinhLichSu)
                            {
                                var entity = listDbQuaTrinhLichSuHienTai.Find(x => x.Id == item.Id);
                                if (entity != null)
                                {
                                    _mapper.Map(item, entity);
                                    entity.NgaySua = DateTime.Now;
                                    entity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINH_LICHSU>().Update(entity);
                                }
                                else
                                {
                                    var newEntity = _mapper.Map<ENTITIES.DBContent.NHANSU_QUATRINH_LICHSU>(item);
                                    newEntity.Id = (item.Id != Guid.Empty ? item.Id : Guid.NewGuid());
                                    newEntity.NhanSuId = update.Id;
                                    newEntity.NgayTao = DateTime.Now;
                                    newEntity.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.NgaySua = DateTime.Now;
                                    newEntity.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                                    newEntity.IsActived = true;
                                    newEntity.IsDeleted = false;
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUATRINH_LICHSU>().Add(newEntity);
                                }
                            }
                        }
                    }

                    //Đồng bộ sang TAIKHOAN liên kết (nếu có)
                    ENTITIES.DBContent.TAIKHOAN? taiKhoan = null;

                    if (!string.IsNullOrWhiteSpace(oldMaNhanSu))
                        taiKhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                            .GetAll(x => !x.IsDeleted && x.MaNV != null && x.MaNV.ToLower() == oldMaNhanSu.Trim().ToLower())
                            .FirstOrDefault();

                    if (taiKhoan == null && !string.IsNullOrWhiteSpace(request.MaNhanSu))
                        taiKhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                            .GetAll(x => !x.IsDeleted && x.MaNV != null && x.MaNV.ToLower() == request.MaNhanSu.Trim().ToLower())
                            .FirstOrDefault();

                    if (taiKhoan != null)
                    {
                        taiKhoan.MaNV = request.MaNhanSu?.Trim();
                        taiKhoan.DonViId = request.DonViId;
                        taiKhoan.PhongBanId = request.PhongBanId;
                        taiKhoan.ChucVuID = request.ChucVuId;
                        taiKhoan.Email = request.Email;
                        taiKhoan.SoDienThoai = request.SoDienThoai;

                        if (!string.IsNullOrWhiteSpace(update.HinhAnh))
                        {
                            taiKhoan.AnhDaiDien = update.HinhAnh;
                        }

                        // Tách HoTen -> HoLot, Ten
                        if (!string.IsNullOrWhiteSpace(request.HoTen))
                        {
                            var cleanName = System.Text.RegularExpressions.Regex.Replace(request.HoTen.Trim(), @"\s+", " ");
                            var lastSpace = cleanName.LastIndexOf(' ');
                            if (lastSpace > 0)
                            {
                                taiKhoan.HoLot = cleanName.Substring(0, lastSpace);
                                taiKhoan.Ten = cleanName.Substring(lastSpace + 1);
                            }
                            else
                            {
                                taiKhoan.HoLot = string.Empty;
                                taiKhoan.Ten = cleanName;
                            }
                        }

                        // Ngày sinh: DateTime? -> DateOnly?
                        taiKhoan.NgaySinh = request.NgaySinh.HasValue
                            ? DateOnly.FromDateTime(request.NgaySinh.Value)
                            : null;

                        // Giới tính: int? -> int (0: Nam, 1: Nữ)
                        if (request.GioiTinhId.HasValue)
                            taiKhoan.GioiTinh = request.GioiTinhId.Value;

                        if (request.IsActived.HasValue)
                            taiKhoan.IsActived = request.IsActived.Value;

                        taiKhoan.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        taiKhoan.NgaySua = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Update(taiKhoan);
                    }

                    GhiLuongCoBanVaoQuaTrinh(update.Id, request.ListLuongCoBan);   // 03/12: một nguồn với Quá trình thâm niên (null = tab không gửi → giữ nguyên)
                    _unitOfWork.Commit();
                    LuuVetNhanSu(update.Id);   // vết hồ sơ + diễn biến loại → tính lương đúng ở mọi thời điểm

                    response.Data = _mapper.Map<MODELThongTinNhanSu>(update);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ThongBaoTrungCccdCsdl(ex) ?? ex.Message;
            }

            return response;
        }

        //DELETE
        /* 01/12/2026 — LƯU VẾT thay đổi hồ sơ (HR_NHANSU_LICHSU + HR_NHANSU_DIENBIEN_LOAI) — vet_nhansu_01-12.sql.
           Không dùng trigger (EF Core 8 dùng OUTPUT khi lưu). id = null → rà toàn bộ (gọi trong CalculateAll). Lỗi không chặn việc lưu. */
        // 03/12/2026: lưu hồ sơ → ghi danh sách lương cơ bản vào Quá trình thâm niên (một nguồn). Không đụng bảng lương đã chi.
        // Lỗi nghiệp vụ (trùng ngày…) ném ra để KHÔNG lưu nửa vời; CSDL chưa có SP thì bỏ qua (bảng cũ vẫn được ghi).
        private void GhiLuongCoBanVaoQuaTrinh(Guid nhanSuId, List<PostNhanSu_LuongCoBanRequest>? ds)
        {
            if (ds == null || ds.Count == 0) return;   // 04/12: danh sách rỗng = tab không sửa → KHÔNG xoá quá trình thâm niên
            var json = System.Text.Json.JsonSerializer.Serialize(ds.Select(x => new { Id = x.Id == Guid.Empty ? (Guid?)null : x.Id, NgayApDung = x.NgayApDung?.ToString("yyyy-MM-dd"), x.LuongCoBan, x.GhiChu }));
            try
            {
                _unitOfWork.GetRepository<PostNhanSu_LuongCoBanRequest>().ExcuteStoredProcedure("sp_HR_LuongCB_TTNS", new[]
                {
                    new SqlParameter("@iHanhDong", "GHI"),
                    new SqlParameter("@iNhanSuId", nhanSuId),
                    new SqlParameter("@iUserName", (object?)_contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system"),
                    new SqlParameter("@iJson", json)
                }).ToList();
            }
            catch (SqlException ex) when (ex.Number == 2812) { /* CSDL chưa có SP */ }
        }

        private void LuuVetNhanSu(Guid? id)
        {
            try
            {
                _unitOfWork.GetRepository<LuongKhoanPhatSinhModel>().ExcuteStoredProcedure("sp_HR_NhanSu_LuuVet", new[]
                {
                    new SqlParameter("@NhanSuId", (object?)id ?? DBNull.Value),
                    new SqlParameter("@Nguoi", (object?)_contextAccessor?.HttpContext?.User?.Identity?.Name ?? DBNull.Value),
                    new SqlParameter("@Nguon", id == null ? "tinh-luong" : "ho-so")
                }).ToList();
            }
            catch { /* CSDL chưa có SP → bỏ qua */ }
        }

        public BaseResponse<string> Delete(DeleteRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Update(delete);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Update(delete);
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
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().GetAll(x => x.IsActived && !x.IsDeleted).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.HoTen,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Sort).ToList();

            return response;
        }

        // 07/12/2026 — QUYỀN CƠ BẢN KHI TẠO TÀI KHOẢN: vai trò mặc định «Nhân viên (cơ bản)» (= nhóm mặc định dbo.fn_HT_NhomQuyen_MacDinh)
        // 12/12/2026 — bộ phân quyền chung (DOCUMENTS/HeThong/DeXuat_BoPhanQuyenChung_TheoHanhVi_12-12.md): như công ty lớn, người mới nhận
        // quyền nền tối giản «Cá nhân (tối giản)» (bộ A); chưa có vai trò đó thì «Nhân viên (cơ bản)» như cũ. Cần thêm → áp mẫu «Bộ …» / Xin cấp quyền.
        private Guid? VaiTroMacDinhId() => _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>()
            .GetAll(x => !x.IsDeleted && x.IsActived && (x.TenGoi == "Cá nhân (tối giản)" || x.TenGoi == "Nhân viên (cơ bản)"))
            .OrderBy(x => x.TenGoi == "Cá nhân (tối giản)" ? 0 : 1).ThenBy(x => x.NgayTao).Select(x => (Guid?)x.Id).FirstOrDefault();

        public BaseResponse<MODELTaiKhoan> TaoNhanhTaiKhoan(PostTaoNhanhTaiKhoanRequest request)
        {
            var response = new BaseResponse<MODELTaiKhoan>();
            try
            {
                if (!request.VaiTroId.HasValue || request.VaiTroId.Value == Guid.Empty)
                    request.VaiTroId = VaiTroMacDinhId() ?? throw new Exception("Vai trò không được để trống");   // 07/12: trống → quyền cơ bản
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .GetAll(p => !p.IsDeleted && p.MaNV != null && (p.MaNV.ToLower() == request.MaNV.ToLower()));

                if (checkExist.Any())
                {
                    throw new Exception("Nhân sự này đã có tài khoản");
                }
                // 06/12/2026 — chặn TK thứ hai cho cùng hồ sơ: đã có TK gắn NhanSuId, hoặc MaNV chỉ khác dấu cách (vd «CTV - 0753…» / «CTV-0753…»)
                var maGon = new string((request.MaNV ?? "").Where(ch => !char.IsWhiteSpace(ch)).ToArray()).ToLower();
                var trung = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .GetAll(p => !p.IsDeleted && ((request.NhanSuId.HasValue && p.NhanSuId == request.NhanSuId) || p.MaNV != null))
                    .Select(p => new { p.UserName, p.MaNV, p.NhanSuId }).ToList()
                    .FirstOrDefault(p => (request.NhanSuId.HasValue && p.NhanSuId == request.NhanSuId)
                        || (maGon.Length > 0 && new string((p.MaNV ?? "").Where(ch => !char.IsWhiteSpace(ch)).ToArray()).ToLower() == maGon));
                if (trung != null)
                {
                    throw new Exception($"Nhân sự này đã có tài khoản «{trung.UserName}».");
                }

                var add = _mapper.Map<ENTITIES.DBContent.TAIKHOAN>(request);
                add.NgaySinh = request.NgaySinh.HasValue ? DateOnly.FromDateTime(request.NgaySinh.Value) : null;
                var salt = Encrypt_Decrypt.GenerateSalt();
                add.MatKhauSalt = salt;
                add.MatKhau = MatKhauBam.Tao((System.Environment.GetEnvironmentVariable("SMARTBEE_INITIAL_PASSWORD") ?? throw new System.InvalidOperationException("Set SMARTBEE_INITIAL_PASSWORD")), salt);
                add.Id = Guid.NewGuid();
                add.IsFirstLogin = true;
                add.TimeChangePassword = DateTime.Now;

                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name == null ? "admin" : _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name == null ? "admin" : _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                add.IsActived = true;
                add.IsDeleted = false;

                #region Tách họ lót và tên
                var cleanName = System.Text.RegularExpressions.Regex.Replace(request.HoTen.Trim(), @"\s+", " ");
                var lastSpace = cleanName.LastIndexOf(' ');
                if (lastSpace > 0)
                {
                    add.HoLot = cleanName.Substring(0, lastSpace);
                    add.Ten = cleanName.Substring(lastSpace + 1);
                }
                else
                {
                    add.HoLot = string.Empty;
                    add.Ten = cleanName;
                }
                #endregion

                #region Tạo Username
                var parts = (request.HoTen ?? "")
                    .Trim()
                    .Split(' ', StringSplitOptions.RemoveEmptyEntries);

                string baseUserName = "";
                if (parts.Length > 0)
                {
                    var tenNoSign = CommonFunc.RemoveSign4VietnameseString(parts[^1]).ToLower();
                    tenNoSign = new string(tenNoSign.Where(char.IsLetterOrDigit).ToArray());

                    var hoLotInitials = "";
                    for (int i = 0; i < parts.Length - 1; i++)
                    {
                        var wordNoSign = CommonFunc.RemoveSign4VietnameseString(parts[i]).ToLower();
                        var firstChar = wordNoSign.FirstOrDefault(char.IsLetterOrDigit);
                        if (firstChar != '\0')
                        {
                            hoLotInitials += firstChar;
                        }
                    }

                    baseUserName = tenNoSign + hoLotInitials;
                }

                if (string.IsNullOrWhiteSpace(baseUserName))
                {
                    baseUserName = "user";
                }

                var existingUserNames = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .GetAll(x => x.UserName.StartsWith(baseUserName))
                    .Select(x => x.UserName.ToLower())
                    .ToList();

                string finalUserName = baseUserName;
                if (existingUserNames.Contains(baseUserName))
                {
                    int maxIndex = 0;
                    foreach (var u in existingUserNames)
                    {
                        if (u.StartsWith(baseUserName))
                        {
                            var suffix = u.Substring(baseUserName.Length);
                            if (int.TryParse(suffix, out int num) && num > maxIndex)
                            {
                                maxIndex = num;
                            }
                        }
                    }
                    finalUserName = $"{baseUserName}{maxIndex + 1}";
                }

                add.UserName = finalUserName;
                #endregion
                if (request.NhanSuId.HasValue && request.NhanSuId.Value != Guid.Empty) add.NhanSuId = request.NhanSuId; // 06/12/2026 — gắn hồ sơ

                _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELTaiKhoan>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // [11/12/2026] Quy cách mã nhân sự (chủ dự án): NS01_ trưởng phòng/giám đốc (theo chức vụ) · NS01_NS_ chính thức, thử việc ·
        // NS02_CTV_ CTV, khoán, tập sự, thực tập, không lương · NS04_ theo ngày, thời vụ (loại trống → NS04_); đuôi = tên + chữ đầu họ +
        // chữ đầu tên lót, không dấu (Trịnh Cao Sơn → sontc), đuôi duy nhất mọi tiền tố, trùng thêm 2, 3…
        // Giống dbo.fn_HR_MaNhanSu_Moi (DOCUMENTS/NhanSu/ma_nhansu_sinhma_11-12.sql) và tab «Mã NS ↔ chấm công» (sb-ns-machamcong.js).
        private static readonly string[] TIEN_TO_MA_NS = { "NS01_", "NS01_NS_", "NS02_CTV_", "NS04_" };
        private static readonly System.Text.RegularExpressions.Regex MA_NS_QUY_CACH = new(@"^(NS01_NS_|NS02_CTV_|NS01_|NS04_)[A-Za-z0-9_]+$");
        public static bool MaNhanSuDungQuyCach(string? ma) => !string.IsNullOrWhiteSpace(ma) && MA_NS_QUY_CACH.IsMatch(ma.Trim());
        // [11/12/2026] mã gõ tay phải đúng quy cách (chủ dự án «làm tiếp» sau đề xuất chặn) — báo kèm gợi ý mã đúng
        private void KiemQuyCachMaNhanSu(string ma, string? hoTen, int? loai, Guid? chucVuId)
        {
            if (MaNhanSuDungQuyCach(ma)) return;
            throw new Exception($"Mã nhân sự «{ma}» chưa đúng quy cách (NS01_ trưởng phòng/giám đốc · NS01_NS_ chính thức, thử việc · NS02_CTV_ cộng tác viên · NS04_ thời vụ, rồi tên viết tắt không dấu). Gợi ý: {GenerateMaNhanSu(hoTen, null, loai, chucVuId)} — hoặc để trống để tự sinh.");
        }
        private string TienToMaNhanSu(int? loai, Guid? chucVuId)
        {
            if (chucVuId.HasValue)
            {
                var tenCv = _unitOfWork.GetRepository<DM_CHUCVU>().GetAll(x => x.Id == chucVuId.Value).Select(x => x.TenChucVu).FirstOrDefault();
                var cv = CommonFunc.RemoveSign4VietnameseString(tenCv ?? "").ToLower();
                if (cv.Contains("truong phong") || cv.Contains("giam doc")) return "NS01_";
            }
            return loai switch { 1 or 2 => "NS01_NS_", 3 or 4 or 5 or 6 or 8 => "NS02_CTV_", _ => "NS04_" };
        }

        private string GenerateMaNhanSu(string? hoTen, HashSet<string>? inMemoryExisting = null, int? loaiNhanVienId = null, Guid? chucVuId = null)
        {
            var parts = (hoTen ?? "").Trim().Split(' ', StringSplitOptions.RemoveEmptyEntries)
                .Select(w => new string(CommonFunc.RemoveSign4VietnameseString(w).Replace("đ", "d").Replace("Đ", "D").ToLower().Where(ch => ch is >= 'a' and <= 'z' or >= '0' and <= '9').ToArray()))
                .Where(w => w.Length > 0).ToArray();
            string duoi = parts.Length == 0 ? "user" : parts[^1] + string.Concat(parts.Take(parts.Length - 1).Select(w => w[0]));

            HashSet<string> daDung;
            if (inMemoryExisting != null) daDung = inMemoryExisting;
            else
            {
                daDung = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                    .GetAll(x => x.MaNhanSu != null && x.MaNhanSu.ToLower().Contains(duoi))
                    .Select(x => x.MaNhanSu!.Trim().ToLower()).ToHashSet();
                foreach (var ma in _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .GetAll(x => !x.IsDeleted && x.MaNV != null && x.MaNV.ToLower().Contains(duoi))
                    .Select(x => x.MaNV!.Trim().ToLower()).ToList()) daDung.Add(ma);
            }

            string d = duoi; int k = 1;
            while (TIEN_TO_MA_NS.Any(t => daDung.Contains((t + d).ToLower())) && k < 500) { k++; d = duoi + k; }
            return TienToMaNhanSu(loaiNhanVienId, chucVuId) + d;
        }

        private string UploadAvata(string folderUpload, string oldImage, string duLieuId)
        {
            string path = oldImage;
            if (!MODELS.COMMON.DuongTepAnToan.LaThuMucTam(folderUpload)) return oldImage;   // 12/12/2026: tên thư mục từ người gửi — chỉ GUID (trước đây chuyển được tệp bất kỳ của máy chủ vào thư mục công khai)
            string folderUploadPath = MODELS.COMMON.DuongTepAnToan.ThuMucTam(_webHostEnvironment.WebRootPath, folderUpload);
            if (Directory.Exists(folderUploadPath))
            {
                string[] arrFiles = Directory.GetFiles(folderUploadPath);
                if (arrFiles.Count() > 0) //có đính kèm
                {
                    FileInfo info = new FileInfo(arrFiles[0]);
                    string fileName = info.Name;
                    string ExtensionName = info.Extension;
                    string avataPath = Path.Combine(_webHostEnvironment.WebRootPath, "Files\\HINHANH", duLieuId);
                    //Kiểm tra nếu thư mục chưa tồn tại thì tạo mới.
                    if (!Directory.Exists(avataPath))
                    {
                        Directory.CreateDirectory(avataPath);
                    }

                    //Copy ảnh mới
                    File.Move(arrFiles[0], avataPath + "\\" + fileName, true);
                    path = "Files\\HINHANH\\" + duLieuId + "\\" + fileName;
                }
            }

            return path;
        }
        private List<PostThongTinNhanSu_PhuCapRequest> GetListPhuCapChiTiet(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU_PHUCAP>().GetAll(x => x.NhanSuId == Id).Select(x => new
            {
                Id = x.Id,
                TenPhuCap = x.TenPhuCap,
                SoTien = x.SoTien

            }).OrderByDescending(x => x.TenPhuCap).ToList();
            List<PostThongTinNhanSu_PhuCapRequest> list = new List<PostThongTinNhanSu_PhuCapRequest>();
            foreach (var item in result)
            {
                var ctcv = new PostThongTinNhanSu_PhuCapRequest();
                ctcv.Id = item.Id;
                ctcv.TenPhuCap = item.TenPhuCap;
                ctcv.SoTien = item.SoTien;
                list.Add(ctcv);
            }
            return list;
        }

        // 03/12/2026: tab «Bậc lương & đãi ngộ › Lương cơ bản» = Quá trình thâm niên (HR_LUONG_THAMSO_NHANSU) — MỘT nguồn với chức năng Lương.
        // Đọc qua sp_HR_LuongCB_TTNS 'DOC'; CSDL chưa có SP → đọc bảng cũ NHANSU_LUONGCOBAN như trước.
        private List<PostNhanSu_LuongCoBanRequest> GetListLuongCoBanChiTiet(Guid id)
        {
            try
            {
                return _unitOfWork.GetRepository<PostNhanSu_LuongCoBanRequest>().ExcuteStoredProcedure("sp_HR_LuongCB_TTNS", new[]
                {
                    new SqlParameter("@iHanhDong", "DOC"),
                    new SqlParameter("@iNhanSuId", id)
                }).ToList();
            }
            catch { }
            return _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_LUONGCOBAN>()
                .GetAll(x => x.NhanSuId == id && !x.IsDeleted)
                .OrderByDescending(x => x.NgayApDung)
                .Select(x => new PostNhanSu_LuongCoBanRequest
                {
                    Id = x.Id,
                    NhanSuId = x.NhanSuId,
                    LuongCoBan = x.LuongCoBan,
                    NgayApDung = x.NgayApDung,
                    GhiChu = x.GhiChu
                }).ToList();
        }

        private List<PostDienBienBacLuongRequest> GetListDienBienBacLuongChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var data = _unitOfWork.GetRepository<PostDienBienBacLuongRequest>()
                .ExcuteStoredProcedure("sp_NHANSU_DIENBIENBACLUONG_GetData", parameter)
                .Select(r => new PostDienBienBacLuongRequest
                {
                    Id = r.Id,
                    NhanSuId = r.NhanSuId,
                    ChucDanhId = r.ChucDanhId,
                    HeSoLuongId = r.HeSoLuongId,
                    ClientChucDanhId = new MODELCombobox
                    {
                        Text = r.ChucDanh,
                        Value = r.ChucDanhId.ToString()
                    },
                    ClientHeSoLuongId = new MODELCombobox
                    {
                        Text = r.HeSoLuong,
                        Value = r.HeSoLuongId.ToString()
                    },
                    NgayApDung = r.NgayApDung
                }).ToList();

            return data;
        }

        private List<PostDienBienChucDanhRequest> GetListDienBienChucDanhChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var data = _unitOfWork.GetRepository<PostDienBienChucDanhRequest>()
                .ExcuteStoredProcedure("sp_NHANSU_DIENBIENCHUCDANH_GetData", parameter)
                .Select(r => new PostDienBienChucDanhRequest
                {
                    Id = r.Id,
                    NhanSuId = r.NhanSuId,
                    ChucDanhId = r.ChucDanhId,
                    HeSoDienBien = r.HeSoDienBien,
                    NgayApDung = r.NgayApDung,
                    NgayBatDau = r.NgayBatDau,
                    NgayKetThuc = r.NgayKetThuc,
                    IsChucDanhChinh = r.IsChucDanhChinh,
                    ClientChucDanhId = new MODELCombobox
                    {
                        Text = r.ChucDanh,
                        Value = r.ChucDanhId.ToString()
                    }
                }).ToList();

            return data;
        }

        private List<PostQuanLyHopDongRequest> GetListHopDongChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var data = _unitOfWork.GetRepository<PostQuanLyHopDongRequest>()
                .ExcuteStoredProcedure("sp_NHANSU_QUANLYHOPDONG_GetData", parameter)
                .Select(r => new PostQuanLyHopDongRequest
                {
                    Id = r.Id,
                    NhanSuId = r.NhanSuId,
                    SoHopDong = r.SoHopDong,
                    LoaiHopDongId = r.LoaiHopDongId,
                    NgayHopDong = r.NgayHopDong,
                    HD_TuNgay = r.HD_TuNgay,
                    HD_DenNgay = r.HD_DenNgay,
                    LuongHopDong = r.LuongHopDong,
                    LoaiHopDong = r.LoaiHopDong,
                    ClientLoaiHopDong = new MODELCombobox
                    {
                        Text = r.LoaiHopDong,
                        Value = r.LoaiHopDongId.ToString()
                    }
                }).ToList();

            return data;
        }

        private List<PostQuaTrinhDaoTaoRequest> GetListQuaTrinhDaoTaoChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var data = _unitOfWork.GetRepository<PostQuaTrinhDaoTaoRequest>()
                .ExcuteStoredProcedure("sp_NHANSU_QUATRINHDAOTAO_GetData", parameter)
                .Select(r => new PostQuaTrinhDaoTaoRequest
                {
                    Id = r.Id,
                    NhanSuId = r.NhanSuId,
                    TruongDaoTao = r.TruongDaoTao,
                    ChuyenNganhDaoTao = r.ChuyenNganhDaoTao,
                    TuNgay = r.TuNgay,
                    DenNgay = r.DenNgay,
                    HinhThucId = r.HinhThucId,
                    HinhThuc = r.HinhThuc,
                    VanBangChungChi = r.VanBangChungChi,
                    NgayCapBangTotNghiep = r.NgayCapBangTotNghiep,
                    ClientHinhThuc = new MODELCombobox
                    {
                        Text = r.HinhThuc,
                        Value = r.HinhThucId.HasValue ? r.HinhThucId.ToString() : ""
                    }
                }).ToList();

            return data;
        }

        private List<PostNhanSu_QuanHeGiaDinhRequest> GetListQuanHeGiaDinhChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var data = _unitOfWork.GetRepository<PostNhanSu_QuanHeGiaDinhRequest>()
                .ExcuteStoredProcedure("sp_NHANSU_QUANHEGIADINH_GetData", parameter)
                .Select(r => new PostNhanSu_QuanHeGiaDinhRequest
                {
                    Id = r.Id,
                    NhanSuId = r.NhanSuId,
                    MoiQuanHeId = r.MoiQuanHeId,
                    TenMoiQuanHe = r.TenMoiQuanHe,
                    ClientMoiQuanHe = r.MoiQuanHeId.HasValue ? new MODELCombobox
                    {
                        Text = r.TenMoiQuanHe,
                        Value = r.MoiQuanHeId.Value.ToString()
                    } : new MODELCombobox(),
                    HoTenNguoiThan = r.HoTenNguoiThan,
                    NamSinh = r.NamSinh,
                    QueQuanNguoiThan = r.QueQuanNguoiThan,
                    DiaChiThuongTru = r.DiaChiThuongTru,
                    NoiOHienTai = r.NoiOHienTai,
                    QHGD_NoiOHienTai = r.NoiOHienTai,
                    NgheNghiepNguoiThan = r.NgheNghiepNguoiThan,
                    DonViCongTac = r.DonViCongTac,
                    ChucDanhNguoiThan = r.ChucDanhNguoiThan,
                    ChucVuNguoiThan = r.ChucVuNguoiThan,
                    QuaTrinhCongTac = r.QuaTrinhCongTac,
                    CCCDNguoiThan = r.CCCDNguoiThan,
                    NgayCap = r.NgayCap,
                    QHGD_NgayCap = r.NgayCap,
                    NoiCap = r.NoiCap,
                    QHGD_NoiCap = r.NoiCap,
                    LaDangVien = r.LaDangVien,
                    LichSuChinhTri = r.LichSuChinhTri,
                    HasQuocTichVN = r.HasQuocTichVN,
                    IsO_NuocNgoai = r.IsO_NuocNgoai,
                    HasQuocTichNN = r.HasQuocTichNN,
                    NuocDangO = r.NuocDangO,
                    NgayDiNuocNgoai = r.NgayDiNuocNgoai,
                    NgayVeNuocNgoai = r.NgayVeNuocNgoai,
                    MucDichNuocNgoai = r.MucDichNuocNgoai,
                    IsLamViecToChucNN = r.IsLamViecToChucNN,
                    NgheNghiepNuocNgoai = r.NgheNghiepNuocNgoai
                }).ToList();

            return data;
        }

        private List<PostNhanSu_ViTriCongTacRequest> GetListViTriCongTacChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var data = _unitOfWork.GetRepository<PostNhanSu_ViTriCongTacRequest>()
                .ExcuteStoredProcedure("sp_NHANSU_VITRICONGTAC_GetData", parameter)
                .Select(r => new PostNhanSu_ViTriCongTacRequest
                {
                    Id = r.Id,
                    NhanSuId = r.NhanSuId,
                    LoaiLuanChuyenId = r.LoaiLuanChuyenId,
                    ClientLoaiLuanChuyen = new MODELCombobox { Value = "2", Text = "Chuyển nội bộ" },
                    Tu_PhongBanId = r.Tu_PhongBanId,
                    TenTuPhongBan = r.TenTuPhongBan,
                    ClientTuPhongBan = r.Tu_PhongBanId.HasValue && r.Tu_PhongBanId.Value != Guid.Empty ? new MODELCombobox
                    {
                        Text = r.TenTuPhongBan,
                        Value = r.Tu_PhongBanId.Value.ToString()
                    } : new MODELCombobox(),
                    Den_PhongBanId = r.Den_PhongBanId,
                    TenDenPhongBan = r.TenDenPhongBan,
                    ClientDenPhongBan = r.Den_PhongBanId.HasValue && r.Den_PhongBanId.Value != Guid.Empty ? new MODELCombobox
                    {
                        Text = r.TenDenPhongBan,
                        Value = r.Den_PhongBanId.Value.ToString()
                    } : new MODELCombobox(),
                    Tu_ChucDanhId = r.Tu_ChucDanhId,
                    TenTuChucDanh = r.TenTuChucDanh,
                    ClientTuChucDanh = r.Tu_ChucDanhId.HasValue && r.Tu_ChucDanhId.Value != Guid.Empty ? new MODELCombobox
                    {
                        Text = r.TenTuChucDanh,
                        Value = r.Tu_ChucDanhId.Value.ToString()
                    } : new MODELCombobox(),
                    Den_ChucDanhId = r.Den_ChucDanhId,
                    TenDenChucDanh = r.TenDenChucDanh,
                    ClientDenChucDanh = r.Den_ChucDanhId.HasValue && r.Den_ChucDanhId.Value != Guid.Empty ? new MODELCombobox
                    {
                        Text = r.TenDenChucDanh,
                        Value = r.Den_ChucDanhId.Value.ToString()
                    } : new MODELCombobox(),
                    TuNgay = r.TuNgay,
                    DenNgay = r.DenNgay,
                    SoQuyetDinh = r.SoQuyetDinh,
                    NgayQuyetDinh = r.NgayQuyetDinh,
                    NoiDungVanBan = r.NoiDungVanBan,
                    GhiChu = r.GhiChu
                }).ToList();

            return data;
        }

        private List<PostNhanSu_ViTriCongTacRequest> GetListTheoDoiCongTacNghiHuuChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var data = _unitOfWork.GetRepository<PostNhanSu_ViTriCongTacRequest>()
                .ExcuteStoredProcedure("sp_NHANSU_THEODOICONGTAC_NGHIHUU_GetData", parameter)
                .Select(r => new PostNhanSu_ViTriCongTacRequest
                {
                    Id = r.Id,
                    NhanSuId = r.NhanSuId,
                    LoaiLuanChuyenId = r.LoaiLuanChuyenId,
                    ClientLoaiLuanChuyen = new MODELCombobox
                    {
                        Value = r.LoaiLuanChuyenId.ToString(),
                        Text = MODELS.COMMON.CommonConst.NHANSU_VITRICONGTAC_LOAILUANCHUYEN.FirstOrDefault(x => x.Value == r.LoaiLuanChuyenId.ToString())?.Text ?? ""
                    },
                    Tu_DonViId = r.Tu_DonViId,
                    TenTuDonVi = r.TenTuDonVi,
                    ClientTuDonVi = r.Tu_DonViId.HasValue && r.Tu_DonViId.Value != Guid.Empty ? new MODELCombobox
                    {
                        Text = r.TenTuDonVi,
                        Value = r.Tu_DonViId.Value.ToString()
                    } : new MODELCombobox(),
                    Den_DonViId = r.Den_DonViId,
                    TenDenDonVi = r.TenDenDonVi,
                    ClientDenDonVi = r.Den_DonViId.HasValue && r.Den_DonViId.Value != Guid.Empty ? new MODELCombobox
                    {
                        Text = r.TenDenDonVi,
                        Value = r.Den_DonViId.Value.ToString()
                    } : new MODELCombobox(),
                    Tu_PhongBanId = r.Tu_PhongBanId,
                    TenTuPhongBan = r.TenTuPhongBan,
                    ClientTuPhongBan = r.Tu_PhongBanId.HasValue && r.Tu_PhongBanId.Value != Guid.Empty ? new MODELCombobox
                    {
                        Text = r.TenTuPhongBan,
                        Value = r.Tu_PhongBanId.Value.ToString()
                    } : new MODELCombobox(),
                    Den_PhongBanId = r.Den_PhongBanId,
                    TenDenPhongBan = r.TenDenPhongBan,
                    ClientDenPhongBan = r.Den_PhongBanId.HasValue && r.Den_PhongBanId.Value != Guid.Empty ? new MODELCombobox
                    {
                        Text = r.TenDenPhongBan,
                        Value = r.Den_PhongBanId.Value.ToString()
                    } : new MODELCombobox(),
                    Tu_ChucDanhId = r.Tu_ChucDanhId,
                    TenTuChucDanh = r.TenTuChucDanh,
                    ClientTuChucDanh = r.Tu_ChucDanhId.HasValue && r.Tu_ChucDanhId.Value != Guid.Empty ? new MODELCombobox
                    {
                        Text = r.TenTuChucDanh,
                        Value = r.Tu_ChucDanhId.Value.ToString()
                    } : new MODELCombobox(),
                    Den_ChucDanhId = r.Den_ChucDanhId,
                    TenDenChucDanh = r.TenDenChucDanh,
                    ClientDenChucDanh = r.Den_ChucDanhId.HasValue && r.Den_ChucDanhId.Value != Guid.Empty ? new MODELCombobox
                    {
                        Text = r.TenDenChucDanh,
                        Value = r.Den_ChucDanhId.Value.ToString()
                    } : new MODELCombobox(),
                    TuNgay = r.TuNgay,
                    DenNgay = r.DenNgay,
                    SoQuyetDinh = r.SoQuyetDinh,
                    NgayQuyetDinh = r.NgayQuyetDinh,
                    NoiDungVanBan = r.NoiDungVanBan,
                    GhiChu = r.GhiChu
                }).ToList();

            return data;
        }

        private List<MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Dtos.MODELQuyetDinhDaoTaoBoiDuong_NhanSu> GetListQuaTrinhBoiDuongChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var data = _unitOfWork.GetRepository<MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Dtos.MODELQuyetDinhDaoTaoBoiDuong_NhanSu>()
                .ExcuteStoredProcedure("sp_NHANSU_QUATRINHDAOTAO_BOIDUONG_GetData", parameter).ToList();

            return data;
        }

        private List<PostNhanSu_QuaTrinh_CongTacRequest> GetListQuaTrinhCongTacChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var data = _unitOfWork.GetRepository<PostNhanSu_QuaTrinh_CongTacRequest>()
                .ExcuteStoredProcedure("sp_NHANSU_QUATRINH_CONGTAC_GetData", parameter)
                .Select(r => new PostNhanSu_QuaTrinh_CongTacRequest
                {
                    Id = r.Id,
                    NhanSuId = r.NhanSuId,
                    TuNgay = r.TuNgay,
                    DenNgay = r.DenNgay,
                    ChucDanh = r.ChucDanh,
                    DonVi = r.DonVi,
                    MoTa = r.MoTa,
                    GhiChu = r.GhiChu
                }).ToList();

            return data;
        }

        private List<PostNhanSu_DanhHieu_PhongTangRequest> GetListDanhHieuPhongTangChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var data = _unitOfWork.GetRepository<PostNhanSu_DanhHieu_PhongTangRequest>()
                .ExcuteStoredProcedure("sp_NHANSU_DANHHIEU_PHONGTANG_GetData", parameter)
                .Select(r => new PostNhanSu_DanhHieu_PhongTangRequest
                {
                    Id = r.Id,
                    NhanSuId = r.NhanSuId,
                    LoaiDanhHieuId = r.LoaiDanhHieuId,
                    ClientLoaiDanhHieu = new MODELCombobox
                    {
                        Value = r.LoaiDanhHieuId.ToString(),
                        Text = CommonConst.NHANSU_DANHHIEU_PHONGTANG_LOAIDANHHIEU.FirstOrDefault(x => x.Value == r.LoaiDanhHieuId.ToString())?.Text ?? ""
                    },
                    TenDanhHieu = r.TenDanhHieu,
                    NamPhongTang = r.NamPhongTang,
                    CoQuanQuyetDinh = r.CoQuanQuyetDinh,
                    MoTa = r.MoTa,
                    GhiChu = r.GhiChu
                }).ToList();

            return data;
        }

        private List<PostNhanSu_LichSu_PhapLuatRequest> GetListLichSuPhapLuatChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var data = _unitOfWork.GetRepository<PostNhanSu_LichSu_PhapLuatRequest>()
                .ExcuteStoredProcedure("sp_NHANSU_LICHSU_PHAPLUAT_GetData", parameter)
                .Select(r => new PostNhanSu_LichSu_PhapLuatRequest
                {
                    Id = r.Id,
                    NhanSuId = r.NhanSuId,
                    ThoiGian = r.ThoiGian,
                    CoQuanXuLy = r.CoQuanXuLy,
                    HinhThucXuLy = r.HinhThucXuLy,
                    NoiThiHanhAn = r.NoiThiHanhAn,
                    MoTa = r.MoTa,
                    GhiChu = r.GhiChu
                }).ToList();

            return data;
        }

        private List<PostNhanSu_NuocNgoai_DaDiRequest> GetListDiNuocNgoaiChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var listQuocTich = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUOCTICH>().GetAll(x => x.IsActived && !x.IsDeleted).ToList();
            var listNhomChucDanh = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_NHOMCHUCDANH>().GetAll(x => x.IsActived && !x.IsDeleted).ToList();

            var data = _unitOfWork.GetRepository<PostNhanSu_NuocNgoai_DaDiRequest>()
                .ExcuteStoredProcedure("sp_NHANSU_NUOCNGOAI_DADI_GetData", parameter)
                .Select(r => new PostNhanSu_NuocNgoai_DaDiRequest
                {
                    Id = r.Id,
                    NhanSuId = r.NhanSuId,
                    SoQuyetDinh = r.SoQuyetDinh,
                    NgayQuyetDinh = r.NgayQuyetDinh,
                    QuocGiaId = r.QuocGiaId,
                    ClientQuocGia = new MODELCombobox
                    {
                        Value = r.QuocGiaId.HasValue ? r.QuocGiaId.Value.ToString() : "",
                        Text = r.QuocGiaId.HasValue ? (listQuocTich.FirstOrDefault(x => x.Id == r.QuocGiaId.Value)?.TenNuoc_TiengViet ?? "") : ""
                    },
                    NgayDi = r.NgayDi,
                    NgayVe = r.NgayVe,
                    TongSoNgay = r.TongSoNgay,
                    MucDichId = r.MucDichId,
                    ClientMucDich = new MODELCombobox
                    {
                        Value = r.MucDichId.HasValue ? r.MucDichId.Value.ToString() : "",
                        Text = r.MucDichId.HasValue ? (CommonConst.NHANSU_DINUOCNGOAI_MUCDICH.FirstOrDefault(x => x.Value == r.MucDichId.Value.ToString())?.Text ?? "") : ""
                    },
                    NhomChucDanhId = r.NhomChucDanhId,
                    ClientNhomChucDanh = new MODELCombobox
                    {
                        Value = r.NhomChucDanhId.HasValue ? r.NhomChucDanhId.Value.ToString() : "",
                        Text = r.NhomChucDanhId.HasValue ? (listNhomChucDanh.FirstOrDefault(x => x.Id == r.NhomChucDanhId.Value)?.TenGoi ?? "") : ""
                    },
                    IsViecRieng = r.IsViecRieng,
                    MoTa = r.MoTa,
                    GhiChu = r.GhiChu
                }).ToList();

            return data;
        }

        private List<PostNhanSu_QuaTrinh_LichSuRequest> GetListQuaTrinhLichSuChiTiet(Guid id)
        {
            var parameter = new[]
            {
                new SqlParameter("@iNhanSuId", id)
            };

            var data = _unitOfWork.GetRepository<PostNhanSu_QuaTrinh_LichSuRequest>()
                .ExcuteStoredProcedure("sp_NHANSU_QUATRINH_LICHSU_GetData", parameter)
                .Select(r => new PostNhanSu_QuaTrinh_LichSuRequest
                {
                    Id = r.Id,
                    NhanSuId = r.NhanSuId,
                    TuNgay = r.TuNgay,
                    DenNgay = r.DenNgay,
                    NoiDungSuKien = r.NoiDungSuKien,
                    DiaDiemCoQuanLienQuan = r.DiaDiemCoQuanLienQuan,
                    ToChucLienQuan = r.ToChucLienQuan,
                    MoTa = r.MoTa,
                    GhiChu = r.GhiChu
                }).ToList();

            return data;
        }

        private void LoadKhenThuongKyLuatTab(PostThongTinNhanSuRequest result)
        {
            try
            {
                var parameter = new[]
                {
                    new SqlParameter("@iNhanSuId", result.Id)
                };

                var data = _unitOfWork.GetRepository<MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Dtos.MODELKhenThuongKyLuat>()
                    .ExcuteStoredProcedure("sp_NHANSU_KHENTHUONGKYLUAT_TABVIEW", parameter)
                    .ToList();

                if (data != null && data.Count > 0)
                {
                    result.ListKhenThuong = data.Where(x => x.LoaiQuyetDinhId == 0).ToList();
                    result.ListKyLuat = data.Where(x => x.LoaiQuyetDinhId == 1).ToList();
                }
            }
            catch
            {
                // Bỏ qua nếu store chưa được thực thi trong database
            }
        }

        public BaseResponse<List<MODELCombobox>> GetAllByPhongBanId(GetByIdRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                .GetAll(x => x.IsActived && !x.IsDeleted && (request.Id == Guid.Empty || x.PhongBanId == request.Id)).ToList();

            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.MaNhanSu + " - " + x.HoTen,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();
            return response;
        }

        public BaseResponse<byte[]> DownloadTemplate()
        {
            var response = new BaseResponse<byte[]>();
            try
            {
                var fileName = "TemplateImport.xlsx";
                string fullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\NhanSu\NhanSu\", fileName);

                if (!System.IO.File.Exists(fullPath))
                    throw new Exception("Không tìm thấy file mẫu.");

                var fileBytes = System.IO.File.ReadAllBytes(fullPath);

                //SAU KHI CHUYỂN SANG KIỂU BYTE THÌ MỞ LÊN ĐỂ GÁN DROPDOWN VÀO TEMPLATE
                using (var ms = new MemoryStream(fileBytes))
                {
                    Workbook workbook = new Workbook(ms);

                    WorkbookDesigner designer = new WorkbookDesigner();
                    designer.Workbook = workbook;

                    designer.SetDataSource("Individual", new List<object>()); // Set danh sách rỗng
                    designer.Process(false);

                    Worksheet sheet = workbook.Worksheets[0];

                    #region THÊM DROWDOWN GIỚI TÍNH  
                    // TẠO 1 SHEET ẨN CHỨA DANH SÁCH 
                    Worksheet SheetAnGioiTinh = workbook.Worksheets.Add("ddlGioiTinh");
                    for (int i = 0; i < MODELS.COMMON.CommonConst.GIOI_TINH.Count; i++)
                    {
                        SheetAnGioiTinh.Cells[i, 1].PutValue(MODELS.COMMON.CommonConst.GIOI_TINH[i].Text);
                    }
                    SheetAnGioiTinh.IsVisible = false;

                    //TẠO NAMED RANGE CỦA SHEET PHỤ (ĐỂ THAM CHIẾU DỮ LIỆU NÀY SANG SHEET CHÍNH)
                    string rangeName_GioiTinh = "GioiTinhRange";
                    int rowCount_GioiTinh = MODELS.COMMON.CommonConst.GIOI_TINH.Count;
                    workbook.Worksheets.Names.Add(rangeName_GioiTinh);
                    workbook.Worksheets.Names[rangeName_GioiTinh].RefersTo = "=ddlGioiTinh!$B$1:$B$" + rowCount_GioiTinh;

                    //VALIDATION CHO DDL SHEET CHÍNH
                    ValidationCollection validationsForGioiTinh = sheet.Validations;
                    Validation validationforGT = validationsForGioiTinh[validationsForGioiTinh.Add()];
                    validationforGT.Type = ValidationType.List;
                    validationforGT.InCellDropDown = true;
                    validationforGT.Formula1 = "=" + rangeName_GioiTinh;
                    validationforGT.ShowError = true;
                    validationforGT.AlertStyle = ValidationAlertType.Stop;
                    validationforGT.ErrorTitle = "Giá trị không hợp lệ";
                    validationforGT.ErrorMessage = "Hãy chọn dữ liệu trong hệ thống!";

                    // CHỌN VÙNG ĐỂ SỬ DỤNG
                    CellArea ChonareaHienThiforGioiTinh;
                    ChonareaHienThiforGioiTinh.StartRow = 1;
                    ChonareaHienThiforGioiTinh.EndRow = 100;
                    ChonareaHienThiforGioiTinh.StartColumn = 2;
                    ChonareaHienThiforGioiTinh.EndColumn = 2;
                    validationforGT.AddArea(ChonareaHienThiforGioiTinh);
                    #endregion

                    // [06/12/2026] CCCD + SĐT bắt buộc khi nhập file: đổi tiêu đề cột (đọc theo vị trí cột nên không ảnh hưởng nhập)
                    // + định dạng VĂN BẢN để Excel giữ số 0 đầu
                    sheet.Cells[0, 3].PutValue("CCCD (*)\n(12 số, CMND cũ 9 số)");
                    sheet.Cells[0, 5].PutValue("Số điện thoại (*)\n(10 số, bắt đầu 0)");
                    Style kieuChu = workbook.CreateStyle();
                    kieuChu.Number = 49;   // "@" = Text
                    StyleFlag coKieuChu = new StyleFlag() { NumberFormat = true };
                    sheet.Cells.CreateRange(1, 3, 1000, 1).ApplyStyle(kieuChu, coKieuChu);
                    sheet.Cells.CreateRange(1, 5, 1000, 1).ApplyStyle(kieuChu, coKieuChu);

                    // Save lại workbook về byte[]
                    using (var outStream = new MemoryStream())
                    {
                        workbook.Save(outStream, SaveFormat.Xlsx);
                        fileBytes = outStream.ToArray();
                    }
                }

                // Ở CHỖ NÀY NÓ ĐANG ENCODE THÀNH BYTE LÚC TỚI PHẦN FE THÌ DECODE
                response.Data = fileBytes;
                response.Message = fileName;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // [06/12/2026] đọc ô CCCD / SĐT khi nhập file: ô kiểu SỐ thì Excel mất số 0 đầu (và có thể hiện dạng 1,2E+11) → đọc số nguyên, bù 0
        private static string ImportOSo(Cell o)
        {
            if (o == null) return "";
            if (o.Type == CellValueType.IsNumeric)
            {
                try { return ((decimal)o.DoubleValue).ToString("0", System.Globalization.CultureInfo.InvariantCulture); } catch { }
            }
            return o.StringValue?.Trim() ?? "";
        }
        private static string ImportOCCCD(Cell o)
        {
            var s = ImportOSo(o);
            if (o != null && o.Type == CellValueType.IsNumeric && (s.Length == 11 || s.Length == 8)) s = "0" + s;   // CCCD 12 số / CMND 9 số bắt đầu bằng 0
            return s;
        }
        private static string ImportOSDT(Cell o)
        {
            var s = ImportOSo(o);
            if (o != null && o.Type == CellValueType.IsNumeric && s.Length == 9) s = "0" + s;   // 912345678 → 0912345678
            return s;
        }

        //IMPORT DỮ LIỆU NHẬP TỪ EXCEL
        public BaseResponse<object> ImportDataExcel(PostImportNhanSuRequest request)
        {
            var response = new BaseResponse<object>();
            try
            {
                if (request.File == null || request.File.Length == 0)
                {
                    throw new Exception("File không hợp lệ.");
                }

                using (var stream = request.File.OpenReadStream())
                {
                    Workbook workbook = new Workbook(stream);
                    Worksheet worksheet = workbook.Worksheets[0];
                    Cells cells = worksheet.Cells;

                    // Header ở row 0, data bắt đầu từ row 1
                    if (cells.MaxDataRow < 1)
                    {
                        throw new Exception("File không có dữ liệu để import.");
                    }

                    bool hasError = false;
                    int errorColumnIndex = Math.Max(cells.MaxDataColumn, 5) + 1; // Cột G (index 6)

                    // Header cột báo lỗi
                    cells[0, errorColumnIndex].PutValue("Ghi chú lỗi import (" + DateTime.Now.ToString("dd/MM/yyyy HH:mm") + ")");
                    Style headerStyle = cells[0, errorColumnIndex].GetStyle();
                    headerStyle.Font.IsBold = true;
                    headerStyle.Font.Color = Color.Red;
                    cells[0, errorColumnIndex].SetStyle(headerStyle);

                    Style errorStyle = workbook.CreateStyle();
                    errorStyle.Font.Color = Color.Red;
                    StyleFlag errorFlag = new StyleFlag() { FontColor = true };

                    // Danh sách mã nhân sự và CCCD hiện có trong DB
                    var existingMaNhanSu = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                        .GetAll(x => !x.IsDeleted && !string.IsNullOrEmpty(x.MaNhanSu))
                        .Select(x => x.MaNhanSu!.Trim().ToLower())
                        .ToHashSet();

                    var existingMaNVInTaiKhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                        .GetAll(x => !x.IsDeleted && !string.IsNullOrEmpty(x.MaNV))
                        .Select(x => x.MaNV!.Trim().ToLower())
                        .ToList();

                    foreach (var ma in existingMaNVInTaiKhoan)
                    {
                        existingMaNhanSu.Add(ma);
                    }

                    var existingCCCD = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                        .GetAll(x => !x.IsDeleted && !string.IsNullOrEmpty(x.CCCD))
                        .Select(x => x.CCCD!.Trim().ToLower())
                        .ToHashSet();
                    existingCCCD.UnionWith(TapCccdToanCsdl());   // [12/12/2026] cả hồ sơ đơn vị khác (RLS ẩn) — một người một hồ sơ
                    // [06/12/2026] so trùng cả dạng chuẩn hoá (bỏ dấu cách/chấm/gạch)
                    foreach (var c in existingCCCD.ToList()) existingCCCD.Add(NhanSuChuanHoa.CCCD(c));

                    var existingUserNames = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                        .GetAll(x => !x.IsDeleted && !string.IsNullOrEmpty(x.UserName))
                        .Select(x => x.UserName.Trim().ToLower())
                        .ToHashSet();

                    // Bắt buộc chọn Đơn vị, Phòng ban, Vai trò (không dùng giá trị default)
                    if (!request.DonViId.HasValue || request.DonViId.Value == Guid.Empty)
                    {
                        throw new Exception("Vui lòng chọn đơn vị.");
                    }

                    if (!request.PhongBanId.HasValue || request.PhongBanId.Value == Guid.Empty)
                    {
                        throw new Exception("Vui lòng chọn phòng ban.");
                    }

                    if (request.IsTaoTaiKhoan)
                    {
                        // 07/12/2026 — để trống vai trò → quyền cơ bản «Nhân viên (cơ bản)» (không còn báo lỗi)
                        if (!request.VaiTroId.HasValue || request.VaiTroId.Value == Guid.Empty)
                            request.VaiTroId = VaiTroMacDinhId() ?? throw new Exception("Vui lòng chọn vai trò.");
                    }

                    // Quét trùng lặp nội bộ trong file Excel
                    var allMaInFile = new List<string>();
                    var allCccdInFile = new List<string>();

                    for (int r = 1; r <= cells.MaxDataRow; r++)
                    {
                        var maVal = cells[r, 0].StringValue?.Trim();
                        if (!string.IsNullOrEmpty(maVal)) allMaInFile.Add(maVal);

                        var cccdVal = NhanSuChuanHoa.CCCD(ImportOCCCD(cells[r, 3]));   // [06/12] chuẩn hoá trước khi so trùng trong file
                        if (!string.IsNullOrEmpty(cccdVal)) allCccdInFile.Add(cccdVal);
                    }

                    var duplicateMaInFile = allMaInFile
                        .GroupBy(x => x.ToLower())
                        .Where(g => g.Count() > 1)
                        .Select(g => g.Key)
                        .ToHashSet();

                    var duplicateCccdInFile = allCccdInFile
                        .GroupBy(x => x.ToLower())
                        .Where(g => g.Count() > 1)
                        .Select(g => g.Key)
                        .ToHashSet();

                    var validListNhanSu = new List<ENTITIES.DBContent.THONGTINNHANSU>();
                    var validListTaiKhoan = new List<ENTITIES.DBContent.TAIKHOAN>();
                    string currentUser = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "admin";

                    for (int i = 1; i <= cells.MaxDataRow; i++)
                    {
                        var maNhanSu = cells[i, 0].StringValue?.Trim();
                        var hoVaTen = cells[i, 1].StringValue?.Trim();
                        var gioiTinhStr = cells[i, 2].StringValue?.Trim();
                        var cccd = NhanSuChuanHoa.CCCD(ImportOCCCD(cells[i, 3]));   // [06/12] chuẩn hoá, ô kiểu số mất số 0 đầu → bù lại
                        var sdt = NhanSuChuanHoa.SDT(ImportOSDT(cells[i, 5]));

                        // Bỏ qua dòng trống hoàn toàn
                        if (string.IsNullOrWhiteSpace(maNhanSu) && string.IsNullOrWhiteSpace(hoVaTen) &&
                            string.IsNullOrWhiteSpace(gioiTinhStr) && string.IsNullOrWhiteSpace(cccd) &&
                            string.IsNullOrWhiteSpace(cells[i, 4].StringValue?.Trim()) && string.IsNullOrWhiteSpace(sdt))
                        {
                            continue;
                        }

                        string errorMsg = "";

                        // 1. Mã nhân sự (Bỏ trống -> tự sinh theo họ tên)
                        if (!string.IsNullOrWhiteSpace(maNhanSu))
                        {
                            if (duplicateMaInFile.Contains(maNhanSu.ToLower()))
                            {
                                errorMsg += $"Mã nhân sự '{maNhanSu}' bị trùng lặp trong file. ";
                            }
                            if (existingMaNhanSu.Contains(maNhanSu.ToLower()))
                            {
                                errorMsg += $"Mã nhân sự '{maNhanSu}' đã tồn tại trong hệ thống. ";
                            }
                            if (!MaNhanSuDungQuyCach(maNhanSu))   // [11/12/2026] quy cách NS01_/NS01_NS_/NS02_CTV_/NS04_
                            {
                                errorMsg += $"Mã nhân sự '{maNhanSu}' chưa đúng quy cách (NS01_ / NS01_NS_ / NS02_CTV_ / NS04_ + tên viết tắt) — để trống để tự sinh. ";
                            }
                            existingMaNhanSu.Add(maNhanSu.ToLower());
                        }
                        else
                        {
                            maNhanSu = GenerateMaNhanSu(hoVaTen, existingMaNhanSu);
                            existingMaNhanSu.Add(maNhanSu.ToLower());
                        }

                        // 2. Họ và tên (*)
                        if (string.IsNullOrWhiteSpace(hoVaTen))
                        {
                            errorMsg += "Họ và tên không được để trống. ";
                        }

                        // 3. Giới tính (*)
                        int? gioiTinhId = null;
                        if (string.IsNullOrWhiteSpace(gioiTinhStr))
                        {
                            errorMsg += "Giới tính không được để trống. ";
                        }
                        else
                        {
                            var gtLower = gioiTinhStr.ToLower().Normalize(System.Text.NormalizationForm.FormC);
                            if (gtLower.Contains("nam")) gioiTinhId = 0;
                            else if (gtLower.Contains("nữ") || gtLower.Contains("nu")) gioiTinhId = 1;
                            else if (gtLower.Contains("khác") || gtLower.Contains("khac")) gioiTinhId = 2;
                            else
                            {
                                errorMsg += "Giới tính không hợp lệ (chọn Nam, Nữ hoặc Khác). ";
                            }
                        }

                        // 4. CCCD (*) + Số điện thoại (*) — [06/12/2026] bắt buộc khi nhập file (chủ dự án quyết), đúng dạng
                        if (string.IsNullOrWhiteSpace(cccd))
                        {
                            errorMsg += "Số CCCD không được để trống. ";
                        }
                        else if (!NhanSuChuanHoa.CCCDHopLe(cccd))
                        {
                            errorMsg += $"Số CCCD '{cccd}' không hợp lệ (12 chữ số, hoặc CMND cũ 9 chữ số). ";
                        }
                        if (string.IsNullOrWhiteSpace(sdt))
                        {
                            errorMsg += "Số điện thoại không được để trống. ";
                        }
                        else if (!NhanSuChuanHoa.SDTHopLe(sdt))
                        {
                            errorMsg += $"Số điện thoại '{sdt}' không hợp lệ (10 chữ số, bắt đầu bằng 0). ";
                        }
                        // CCCD có nhập thì kiểm tra trùng (sẵn có)
                        if (!string.IsNullOrWhiteSpace(cccd))
                        {
                            if (duplicateCccdInFile.Contains(cccd.ToLower()))
                            {
                                errorMsg += $"CCCD '{cccd}' bị trùng lặp trong file. ";
                            }
                            if (existingCCCD.Contains(cccd.ToLower()))
                            {
                                errorMsg += $"CCCD '{cccd}' đã tồn tại trong hệ thống. ";
                            }
                        }

                        // 5. Ngày sinh
                        DateTime? ngaySinh = null;
                        if (cells[i, 4].Type == CellValueType.IsDateTime)
                        {
                            ngaySinh = cells[i, 4].DateTimeValue;
                        }
                        else
                        {
                            var nsStr = cells[i, 4].StringValue?.Trim();
                            if (!string.IsNullOrWhiteSpace(nsStr))
                            {
                                string[] formats = { "dd/MM/yyyy", "d/M/yyyy" };
                                if (DateTime.TryParseExact(nsStr, formats, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out DateTime dt))
                                {
                                    ngaySinh = dt;
                                }
                                else if (DateTime.TryParse(nsStr, out DateTime dt2))
                                {
                                    ngaySinh = dt2;
                                }
                                else
                                {
                                    errorMsg += "Ngày sinh không đúng định dạng (dd/MM/yyyy). ";
                                }
                            }
                        }

                        // Ghi nhận dòng lỗi
                        if (!string.IsNullOrEmpty(errorMsg))
                        {
                            hasError = true;
                            worksheet.Cells.Rows[i].ApplyStyle(errorStyle, errorFlag);
                            cells[i, errorColumnIndex].PutValue(errorMsg.Trim());
                            continue;
                        }

                        // Tách Họ lót & Tên
                        var cleanName = System.Text.RegularExpressions.Regex.Replace(hoVaTen!.Trim(), @"\s+", " ");

                        // Tạo entity THONGTINNHANSU
                        var nhanSu = new ENTITIES.DBContent.THONGTINNHANSU
                        {
                            Id = Guid.NewGuid(),
                            MaNhanSu = maNhanSu,
                            HoTen = cleanName,
                            GioiTinhId = gioiTinhId,
                            CCCD = cccd,
                            NgaySinh = ngaySinh,
                            SoDienThoai = sdt,
                            DonViId = request.DonViId.Value,
                            PhongBanId = request.PhongBanId.Value,
                            NgayTao = DateTime.Now,
                            NguoiTao = currentUser,
                            NgaySua = DateTime.Now,
                            NguoiSua = currentUser,
                            IsActived = true,
                            IsDeleted = false,
                            QuocTichId = 9
                        };

                        validListNhanSu.Add(nhanSu);

                        // Tạo entity TAIKHOAN (nếu có chọn Tạo tài khoản)
                        if (request.IsTaoTaiKhoan)
                        {
                            var lastSpace = cleanName.LastIndexOf(' ');
                            string hoLot = lastSpace > 0 ? cleanName.Substring(0, lastSpace) : string.Empty;
                            string ten = lastSpace > 0 ? cleanName.Substring(lastSpace + 1) : cleanName;

                            // Sinh UserName duy nhất: tên + chữ cái đầu họ lót (ví dụ: annv, annv1...)
                            string finalUserName = SinhUserNameTuDong(cleanName, existingUserNames);
                            existingUserNames.Add(finalUserName.ToLower());

                            var salt = Encrypt_Decrypt.GenerateSalt();
                            var taiKhoan = new ENTITIES.DBContent.TAIKHOAN
                            {
                                Id = Guid.NewGuid(),
                                UserName = finalUserName,
                                MatKhauSalt = salt,
                                MatKhau = MatKhauBam.Tao((System.Environment.GetEnvironmentVariable("SMARTBEE_INITIAL_PASSWORD") ?? throw new System.InvalidOperationException("Set SMARTBEE_INITIAL_PASSWORD")), salt),
                                MaNV = maNhanSu,
                                NhanSuId = nhanSu.Id, // 06/12/2026 — gắn hồ sơ vừa tạo
                                HoLot = hoLot,
                                Ten = ten,
                                NgaySinh = ngaySinh.HasValue ? DateOnly.FromDateTime(ngaySinh.Value) : null,
                                GioiTinh = gioiTinhId ?? 0,
                                SoDienThoai = sdt,
                                DonViId = request.DonViId.Value,
                                PhongBanId = request.PhongBanId.Value,
                                VaiTroId = request.VaiTroId.Value,
                                AnhDaiDien = "Files/no-image.png",
                                IsFirstLogin = true,
                                TimeChangePassword = DateTime.Now,
                                Level = 1,
                                IsActived = true,
                                IsDeleted = false,
                                NgayTao = DateTime.Now,
                                NguoiTao = currentUser,
                                NgaySua = DateTime.Now,
                                NguoiSua = currentUser
                            };

                            validListTaiKhoan.Add(taiKhoan);
                        }
                    }

                    // Lưu dữ liệu vào DB
                    if (validListNhanSu.Count > 0)
                    {
                        foreach (var ns in validListNhanSu)
                        {
                            _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Add(ns);
                        }
                        if (request.IsTaoTaiKhoan && validListTaiKhoan.Count > 0)
                        {
                            foreach (var tk in validListTaiKhoan)
                            {
                                _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Add(tk);
                            }
                        }
                        _unitOfWork.Commit();
                    }

                    // Nếu có lỗi: Xuất file trả về FE để tải xuống
                    if (hasError)
                    {
                        worksheet.AutoFitColumn(errorColumnIndex);

                        using (MemoryStream ms = new MemoryStream())
                        {
                            workbook.Save(ms, SaveFormat.Xlsx);
                            response.Error = true;
                            response.Data = Convert.ToBase64String(ms.ToArray());
                            response.Message = "Có dòng dữ liệu không hợp lệ. Hệ thống đã trả về file chi tiết lỗi.";
                            return response;
                        }
                    }

                    response.Message = request.IsTaoTaiKhoan
                        ? $"Import thành công {validListNhanSu.Count} nhân sự và đã tạo tài khoản tương ứng!"
                        : $"Import thành công {validListNhanSu.Count} nhân sự!";

                    if (request.IsTaoTaiKhoan && validListTaiKhoan.Count > 0)
                    {
                        response.Data = validListTaiKhoan.Select(x => new TaiKhoanImportResultDto
                        {
                            MaNV = x.MaNV,
                            HoTen = (x.HoLot + " " + x.Ten).Trim(),
                            UserName = x.UserName,
                            Password = (System.Environment.GetEnvironmentVariable("SMARTBEE_INITIAL_PASSWORD") ?? throw new System.InvalidOperationException("Set SMARTBEE_INITIAL_PASSWORD"))
                        }).ToList();
                    }
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                if (ex is Microsoft.EntityFrameworkCore.DbUpdateException dbUpdateEx)
                {
                    var innerMsg = dbUpdateEx.InnerException != null ? dbUpdateEx.InnerException.Message : dbUpdateEx.Message;
                    response.Message = "Lỗi lưu Database: " + innerMsg;
                }
                else
                {
                    response.Message = ex.Message;
                }
            }

            return response;
        }

        private string SinhUserNameTuDong(string hoTen, HashSet<string> takenUserNames)
        {
            var parts = hoTen.Split(' ', StringSplitOptions.RemoveEmptyEntries);
            string baseUserName = "";
            if (parts.Length > 0)
            {
                var tenNoSign = CommonFunc.RemoveSign4VietnameseString(parts[^1]).ToLower();
                tenNoSign = new string(tenNoSign.Where(char.IsLetterOrDigit).ToArray());

                var hoLotInitials = "";
                for (int i = 0; i < parts.Length - 1; i++)
                {
                    var wordNoSign = CommonFunc.RemoveSign4VietnameseString(parts[i]).ToLower();
                    var firstChar = wordNoSign.FirstOrDefault(char.IsLetterOrDigit);
                    if (firstChar != '\0')
                    {
                        hoLotInitials += firstChar;
                    }
                }
                baseUserName = tenNoSign + hoLotInitials;
            }

            if (string.IsNullOrWhiteSpace(baseUserName))
            {
                baseUserName = "user";
            }

            string finalUserName = baseUserName;
            int count = 1;
            while (takenUserNames.Contains(finalUserName.ToLower()))
            {
                finalUserName = $"{baseUserName}{count}";
                count++;
            }

            return finalUserName;
        }
        #region Luong

        public BaseResponse<PayrollMonthModel> GetPayrollMonthModelById(GetByIdRequest request)
        {
            BaseResponse<PayrollMonthModel> response = new BaseResponse<PayrollMonthModel>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                var result = _unitOfWork.GetRepository<PayrollMonthModel>()
                    .ExcuteStoredProcedure("sp_HR_BangLuong_GetById", parameters)?
                    .FirstOrDefault();

                response.Data = result ?? new PayrollMonthModel();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }




        public BaseResponse<GetListPagingResponse> GetListConfig(PostPayrollGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iNam", request.Nam.HasValue ? request.Nam : DBNull.Value),
            new SqlParameter("@iThang", request.Thang.HasValue ? request.Thang : DBNull.Value),
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iPageIndex", request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage),
            iTotalRow
        };
                var result = _unitOfWork.GetRepository<PayrollConfigModel>().ExcuteStoredProcedure("sp_HR_CauHinhLuong_GetListPaging", parameters).ToList();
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


        public BaseResponse<PayrollConfigModel> GetConfigById(GetByIdRequest request)
        {
            BaseResponse<PayrollConfigModel> response = new BaseResponse<PayrollConfigModel>();
            try
            {
                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                var result = _unitOfWork.GetRepository<PayrollConfigModel>()
                    .ExcuteStoredProcedure("sp_HR_CauHinhLuong_GetById", parameters)?
                    .FirstOrDefault();

                response.Data = result ?? new PayrollConfigModel();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }


        public BaseResponse<object> SaveConfig(PostPayrollConfigRequest request)
        {
            BaseResponse<object> response = new BaseResponse<object>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
            new SqlParameter("@Nam", request.Nam),
            new SqlParameter("@Thang", request.Thang),

            new SqlParameter("@LuongCoSo", (object?)request.LuongCoSo ?? DBNull.Value),
            new SqlParameter("@LuongToiThieuVung", (object?)request.LuongToiThieuVung ?? DBNull.Value),
            new SqlParameter("@SoNgayCongChuan", (object?)request.SoNgayCongChuan ?? DBNull.Value),

            new SqlParameter("@TyLeBhxhNld", (object?)request.TyLeBhxhNld ?? DBNull.Value),
            new SqlParameter("@TyLeBhytNld", (object?)request.TyLeBhytNld ?? DBNull.Value),
            new SqlParameter("@TyLeBhtnNld", (object?)request.TyLeBhtnNld ?? DBNull.Value),

            new SqlParameter("@TyLeBhxhDv", (object?)request.TyLeBhxhDv ?? DBNull.Value),
            new SqlParameter("@TyLeBhytDv", (object?)request.TyLeBhytDv ?? DBNull.Value),
            new SqlParameter("@TyLeBhtnDv", (object?)request.TyLeBhtnDv ?? DBNull.Value),
            new SqlParameter("@TyLeKpcdDv", (object?)request.TyLeKpcdDv ?? DBNull.Value),

            new SqlParameter("@HeSoOtNgayThuong", (object?)request.HeSoOtNgayThuong ?? DBNull.Value),
            new SqlParameter("@HeSoOtNgayNghi", (object?)request.HeSoOtNgayNghi ?? DBNull.Value),
            new SqlParameter("@HeSoOtNgayLe", (object?)request.HeSoOtNgayLe ?? DBNull.Value),

            new SqlParameter("@GiamTruBanThan", (object?)request.GiamTruBanThan ?? DBNull.Value),
            new SqlParameter("@GiamTruNguoiPhuThuoc", (object?)request.GiamTruNguoiPhuThuoc ?? DBNull.Value),

            new SqlParameter("@TyLeThuViec", (object?)request.TyLeThuViec ?? DBNull.Value),
            new SqlParameter("@ChuyenCanMacDinh", (object?)request.ChuyenCanMacDinh ?? DBNull.Value),

            new SqlParameter("@IsKhoa", request.IsKhoa),
            new SqlParameter("@ChiXangXe", (object?)request.ChiXangXe ?? DBNull.Value),
            new SqlParameter("@GhiChu", (object?)request.GhiChu ?? DBNull.Value),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_CauHinhLuong_Save", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }


        #region
        public BaseResponse<object> DeleteConfig(GetByIdRequest request)
        {
            BaseResponse<object> response = new BaseResponse<object>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_CauHinhLuong_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion

        #region GetFactors
        public BaseResponse<List<PayrollConfigFactorModel>> GetFactors(GetByIdRequest request)
        {
            BaseResponse<List<PayrollConfigFactorModel>> response = new BaseResponse<List<PayrollConfigFactorModel>>();
            try
            {
                var parameters = new[]
                {
            new SqlParameter("@CauHinhLuongId", request.Id)
        };

                var result = _unitOfWork.GetRepository<PayrollConfigFactorModel>()
                    .ExcuteStoredProcedure("sp_HR_CauHinhLuongHeSo_GetByCauHinhId", parameters)
                    .ToList();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion

        #region SaveFactor
        public BaseResponse<object> SaveFactor(PayrollConfigFactorModel request)
        {
            BaseResponse<object> response = new BaseResponse<object>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
            new SqlParameter("@CauHinhLuongId", request.CauHinhLuongId),
            new SqlParameter("@MaHeSo", (object?)request.MaHeSo ?? DBNull.Value),
            new SqlParameter("@TenHeSo", (object?)request.TenHeSo ?? DBNull.Value),
            new SqlParameter("@NhomHeSo", (object?)request.NhomHeSo ?? DBNull.Value),
            new SqlParameter("@GiaTri", (object?)request.GiaTri ?? DBNull.Value),
            new SqlParameter("@ThuTu", (object?)request.ThuTu ?? DBNull.Value),
            new SqlParameter("@GhiChu", (object?)request.GhiChu ?? DBNull.Value),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_CauHinhLuongHeSo_Save", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion

        #region DeleteFactor
        public BaseResponse<object> DeleteFactor(GetByIdRequest request)
        {
            BaseResponse<object> response = new BaseResponse<object>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_CauHinhLuongHeSo_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion


        #region KhoiTao
        public BaseResponse<bool> KhoiTao(KhoiTaoBacLuongRequest request)
        {
            BaseResponse<bool> response = new BaseResponse<bool>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@NhanSuId", request.NhanSuId),
            new SqlParameter("@TuNgay", request.TuNgay),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_KhoiTaoBacLuongNhanSu", parameters)
                    .FirstOrDefault();

                response.Data = result?.Success ?? false;
                response.Message = result?.Message ?? "";
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion


        #region NangBacDinhKy
        public BaseResponse<bool> NangBacDinhKy(NangBacLuongRequest request)
        {
            BaseResponse<bool> response = new BaseResponse<bool>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@NhanSuId", request.NhanSuId),
            new SqlParameter("@TuNgayMoi", request.TuNgayMoi),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_NangBacLuongDinhKy", parameters)
                    .FirstOrDefault();

                response.Data = result?.Success ?? false;
                response.Message = result?.Message ?? "";
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion


        #region CapNhat
        public BaseResponse<bool> CapNhat(CapNhatBacHeSoLuongRequest request)
        {
            BaseResponse<bool> response = new BaseResponse<bool>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@NhanSuId", request.NhanSuId),
            new SqlParameter("@TuNgay", request.TuNgay),
            new SqlParameter("@BacLuong", request.BacLuong),
            new SqlParameter("@HeSoLuong", request.HeSoLuong),
            new SqlParameter("@LyDo", (object?)request.LyDo ?? DBNull.Value),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_NangBacLuongDinhKy", parameters)
                    .FirstOrDefault();

                response.Data = result?.Success ?? false;
                response.Message = result?.Message ?? "Cập nhật bậc lương / hệ số lương thành công";
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion

        #region NangBacDinhKyAll
        public BaseResponse<bool> NangBacDinhKyAll(NangBacLuongAllRequest request)
        {
            BaseResponse<bool> response = new BaseResponse<bool>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {

            new SqlParameter("@TuNgayMoi", request.TuNgayMoi),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_NangBacLuongDinhKy_All", parameters)
                    .FirstOrDefault();

                response.Data = result?.Success ?? false;
                response.Message = result?.Message ?? "Đã thực hiện nâng bậc định kỳ hàng loạt.";
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion

        #endregion


        #region Theo doi luong
        public BaseResponse<List<QuaTrinhLuongModel>> GetQuaTrinhLuongByNhanSuId(GetByIdRequest request)
        {
            BaseResponse<List<QuaTrinhLuongModel>> response = new BaseResponse<List<QuaTrinhLuongModel>>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {

            new SqlParameter("@NhanSuId", request.Id)
        };

                var result = _unitOfWork.GetRepository<QuaTrinhLuongModel>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhLuong_GetByNhanSuId", parameters)
                    .ToList();

                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<PostQuaTrinhLuongRequest> GetLuongById(GetByIdRequest request)
        {
            BaseResponse<PostQuaTrinhLuongRequest> response = new BaseResponse<PostQuaTrinhLuongRequest>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {

            new SqlParameter("@Id", request.Id)
        };

                var result = _unitOfWork.GetRepository<PostQuaTrinhLuongRequest>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhLuong_GetByNhanSuId", parameters)
                    ?.FirstOrDefault() ?? new PostQuaTrinhLuongRequest();

                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<PostQuaTrinhLuongRequest> GetQTLuongById(GetByIdRequest request)
        {
            BaseResponse<PostQuaTrinhLuongRequest> response = new BaseResponse<PostQuaTrinhLuongRequest>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {

            new SqlParameter("@Id", request.Id)
        };

                var result = _unitOfWork.GetRepository<PostQuaTrinhLuongRequest>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhLuong_GetById", parameters)
                    ?.FirstOrDefault() ?? new PostQuaTrinhLuongRequest();

                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<QuaTrinhLuongDefaultModel> GetDefault(GetByIdRequest request)
        {
            BaseResponse<QuaTrinhLuongDefaultModel> response = new BaseResponse<QuaTrinhLuongDefaultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {

            new SqlParameter("@NhanSuId", request.Id),
                    new SqlParameter("@TuNgay", DateTime.Today)
        };

                var result = _unitOfWork.GetRepository<QuaTrinhLuongDefaultModel>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhLuong_GetDefault", parameters)
                    ?.FirstOrDefault() ?? new QuaTrinhLuongDefaultModel();

                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> SaveHeSoLuong(PostQuaTrinhLuongRequest request)
        {
            BaseResponse<StoreResultModel> response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {

           new SqlParameter("@NhanSuId", request.NhanSuId),
                new SqlParameter("@TuNgay", request.TuNgay),
                new SqlParameter("@DenNgay", (object?)request.DenNgay ?? DBNull.Value),
                new SqlParameter("@BacLuong", (object?)request.BacLuong ?? DBNull.Value),
                new SqlParameter("@HeSoLuong", (object?)request.HeSoLuong ?? DBNull.Value),
                new SqlParameter("@MucLuongCoSo", (object?)request.MucLuongCoSo ?? DBNull.Value),
                new SqlParameter("@MucLuongApDung", (object?)request.MucLuongApDung ?? DBNull.Value),
                new SqlParameter("@CongThucLuongId", (object?)request.CongThucLuongId ?? DBNull.Value),
                new SqlParameter("@LoaiCongThuc", (object?)request.LoaiCongThuc ?? DBNull.Value),
                new SqlParameter("@LoaiDieuChinh", request.LoaiDieuChinh),
                new SqlParameter("@LyDo", (object?)request.LyDo ?? DBNull.Value),
                new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhLuong_Save", parameters)
                    .FirstOrDefault();

                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<StoreResultModel> UpdateHeSoLuong(PostQuaTrinhLuongRequest request)
        {
            BaseResponse<StoreResultModel> response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
                    new SqlParameter("@Id", request.Id ?? Guid.Empty),
            new SqlParameter("@TuNgay", request.TuNgay),
            new SqlParameter("@DenNgay",(object?)request.DenNgay ?? DBNull.Value),
            new SqlParameter("@BacLuong", request.BacLuong),
            new SqlParameter("@HeSoLuong", request.HeSoLuong),
            new SqlParameter("@MucLuongCoSo", (object?)request.MucLuongCoSo ?? DBNull.Value),
            new SqlParameter("@MucLuongApDung", (object?)request.MucLuongApDung ?? DBNull.Value),
            new SqlParameter("@LoaiDieuChinh", request.LoaiDieuChinh),
            new SqlParameter("@LyDo", (object?)request.LyDo ?? DBNull.Value),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhLuong_Update", parameters)
                    .FirstOrDefault();

                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> DeleteHeSoLuong(GetByIdRequest request)
        {
            BaseResponse<StoreResultModel> response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
                    new SqlParameter("@Id", request.Id ?? Guid.Empty),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhLuong_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }


        #region NgachLuong / BacLuong Combobox

        public BaseResponse<List<MODELCombobox>> GetListNgachLuongCombobox(PostBacLuongRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@iChucVuId", (object?)request.ChucVuId ?? DBNull.Value),
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim())
        };

                var result = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_DM_NGACHLUONG_GetList_Combobox", parameters)
                    .ToList();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<List<MODELCombobox>> GetListBacLuongByNgachAndChucVu(PostBacLuongRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@iChucVuId", (object?)request.ChucVuId ?? DBNull.Value),
            new SqlParameter("@iNgachLuongId", (object?)request.NgachLuongId ?? DBNull.Value),
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim())
        };

                var result = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_DM_BACLUONG_GetList_ComboboxByNgachAndChucVu", parameters)
                    .ToList();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<PostBacLuongRequest> BacLuongById(GetByIdRequest request)
        {
            var response = new BaseResponse<PostBacLuongRequest>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@iId", request.Id)
        };

                var result = _unitOfWork.GetRepository<PostBacLuongRequest>()
                    .ExcuteStoredProcedure("sp_DM_BacLuong_GetById", parameters)
                    ?.FirstOrDefault() ?? new PostBacLuongRequest();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        #endregion







        public BaseResponse<StoreResultModel> SaveBacLuong(PostBacLuongRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                // Chuẩn hóa dữ liệu
                var bacLuong = request.BacLuong < 0 ? 0 : request.BacLuong;
                var heSoLuong = request.HeSoLuong < 0 ? 0 : request.HeSoLuong;

                int loaiLuong;

                // 🔥 RULE MỚI (quan trọng)
                if (heSoLuong > 0)
                {
                    loaiLuong = 1;
                }
                else
                {
                    loaiLuong = 2;
                }

                // sync lại request (tránh lệch FE/BE)
                request.LoaiLuong = loaiLuong;

                var parameters = new[]
                {
            new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
            new SqlParameter("@ChucVuId", (object?)request.ChucVuId ?? DBNull.Value),
            new SqlParameter("@NgachLuongId", (object?)request.NgachLuongId ?? DBNull.Value),

            new SqlParameter("@MaBacLuong", string.IsNullOrWhiteSpace(request.MaBacLuong)
                ? DBNull.Value : request.MaBacLuong.Trim()),

            new SqlParameter("@TenBacLuong", string.IsNullOrWhiteSpace(request.TenBacLuong)
                ? DBNull.Value : request.TenBacLuong.Trim()),

            new SqlParameter("@LoaiLuong", loaiLuong),
            new SqlParameter("@BacLuong", bacLuong),
            new SqlParameter("@HeSoLuong", heSoLuong),
            new SqlParameter("@SoThangXetNang", request.SoThangXetNang <= 0 ? 36 : request.SoThangXetNang),

            new SqlParameter("@TuNgay", (object?)request.TuNgay ?? DateTime.Now),
            new SqlParameter("@DenNgay", (object?)request.DenNgay ?? DateTime.Now.AddYears(3)),
            new SqlParameter("@ThuTu", (object?)request.ThuTu ?? DBNull.Value),

            new SqlParameter("@GhiChu", string.IsNullOrWhiteSpace(request.GhiChu)
                ? DBNull.Value : request.GhiChu.Trim()),

            new SqlParameter("@IsActived", request.IsActived),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_DM_BacLuong_Save", parameters)
                    ?.FirstOrDefault() ?? new StoreResultModel
                    {
                        Success = false,
                        Message = "Không nhận được kết quả từ store."
                    };

                response.Data = result;

                if (!result.Success)
                {
                    response.Error = true;
                    response.Message = result.Message;
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<StoreResultModel> DeleteBacLuong(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_DM_BacLuong_Delete", parameters)
                    ?.FirstOrDefault() ?? new StoreResultModel
                    {
                        Success = false,
                        Message = "Không nhận được kết quả từ store."
                    };

                response.Data = result;

                if (!result.Success)
                {
                    response.Error = true;
                    response.Message = result.Message;
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<GetListPagingResponse> GetListBacLuong(PostBacLuongGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter iTotalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var pageIndex = request.PageIndex <= 0 ? 1 : request.PageIndex;
                var rowPerPage = request.RowPerPage <= 0 ? 20 : request.RowPerPage;

                var parameters = new[]
                {
            new SqlParameter("@iChucVuId", (object?)request.ChucVuId ?? DBNull.Value),
            new SqlParameter("@iNgachLuongId", (object?)request.NgachLuongId ?? DBNull.Value),
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iPageIndex", pageIndex),
            new SqlParameter("@iRowsPerPage", rowPerPage),
            iTotalRow
        };

                var result = _unitOfWork.GetRepository<BacLuongModel>().ExcuteStoredProcedure("sp_DM_BacLuong_GetListPaging", parameters).ToList();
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
        #endregion

        #region Ngach luong
        public BaseResponse<GetListPagingResponse> GetListNgachLuong(PostNgachLuongGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var pageIndex = request.PageIndex <= 0 ? 1 : request.PageIndex;
                var rowPerPage = request.RowPerPage <= 0 ? 20 : request.RowPerPage;

                var parameters = new[]
                {
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iPageIndex", pageIndex),
            new SqlParameter("@iRowsPerPage", rowPerPage),
            totalRow
        };
                var result = _unitOfWork.GetRepository<NgachLuongModel>().ExcuteStoredProcedure("sp_DM_NgachLuong_GetListPaging", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(totalRow.Value);

                response.Data = resposeData;


            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<PostNgachLuongRequest> NgachLuongById(GetByIdRequest request)
        {
            var response = new BaseResponse<PostNgachLuongRequest>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                response.Data = _unitOfWork.GetRepository<PostNgachLuongRequest>()
                    .ExcuteStoredProcedure("sp_DM_NgachLuong_GetById", parameters)
                    ?.FirstOrDefault() ?? new PostNgachLuongRequest();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> SaveNgachLuong(PostNgachLuongRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
            new SqlParameter("@MaNgach", string.IsNullOrWhiteSpace(request.MaNgach) ? DBNull.Value : request.MaNgach.Trim()),
            new SqlParameter("@TenNgach", string.IsNullOrWhiteSpace(request.TenNgach) ? DBNull.Value : request.TenNgach.Trim()),
            new SqlParameter("@GhiChu", string.IsNullOrWhiteSpace(request.GhiChu) ? DBNull.Value : request.GhiChu.Trim()),
            new SqlParameter("@ThuTu", (object?)request.ThuTu ?? DBNull.Value),
            new SqlParameter("@IsActived", request.IsActived),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_DM_NgachLuong_Save", parameters)
                    ?.FirstOrDefault() ?? new StoreResultModel
                    {
                        Success = false,
                        Message = "Không nhận được kết quả từ store."
                    };

                response.Data = result;

                if (!result.Success)
                {
                    response.Error = true;
                    response.Message = result.Message;
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> DeleteNgachLuong(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                response.Data = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_DM_NgachLuong_Delete", parameters)
                    ?.FirstOrDefault() ?? new StoreResultModel
                    {
                        Success = false,
                        Message = "Không nhận được kết quả từ store."
                    };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<BacLuongDefaultModel> GetDefaultBacLuongByChucVu(GetByIdRequest request)
        {
            var response = new BaseResponse<BacLuongDefaultModel>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@ChucVuId", request.Id)
        };

                var result = _unitOfWork.GetRepository<BacLuongDefaultModel>()
                    .ExcuteStoredProcedure("sp_DM_BacLuong_GetDefaultByChucVu", parameters)
                    ?.FirstOrDefault();

                response.Data = result ?? new BacLuongDefaultModel();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion


        #region Payroll Allowance

        public BaseResponse<GetListPagingResponse> GetListAllowance(PostPayrollAllowanceGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iLoaiPhuCap", (object?)request.LoaiPhuCap ?? DBNull.Value),
            new SqlParameter("@iPageIndex", request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage),
            totalRow
        };

                var result = _unitOfWork.GetRepository<PayrollAllowanceModel>()
                    .ExcuteStoredProcedure("sp_HR_PhuCap_GetListPaging", parameters)
                    .ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(totalRow.Value);

                response.Data = resposeData;


            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<PostPayrollAllowanceRequest> GetAllowanceById(GetByIdRequest request)
        {
            var response = new BaseResponse<PostPayrollAllowanceRequest>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                var result = _unitOfWork.GetRepository<PostPayrollAllowanceRequest>()
                    .ExcuteStoredProcedure("sp_HR_PhuCap_GetById", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new PostPayrollAllowanceRequest();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<PostPayrollAllowanceRequest> GetAllowanceByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostPayrollAllowanceRequest>();

            try
            {
                var result = new PostPayrollAllowanceRequest();
                if (request.Id == Guid.Empty)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                    result.IsActived = true;
                    result.LoaiPhuCap = 1;
                }
                else
                {
                    var parameters = new[]
                    {
                        new SqlParameter("@Id", request.Id)
                    };

                    var data = _unitOfWork.GetRepository<PostPayrollAllowanceRequest>()
                        .ExcuteStoredProcedure("sp_HR_PhuCap_GetById", parameters)
                        .FirstOrDefault();

                    if (data == null)
                    {
                        throw new Exception("Không tìm thấy thông tin phụ cấp");
                    }

                    result = data;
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

        public BaseResponse<StoreResultModel> SaveAllowance(PostPayrollAllowanceRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
                    new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
                    new SqlParameter("@MaPhuCap", (object?)request.MaPhuCap ?? DBNull.Value),
                    new SqlParameter("@TenPhuCap", (object?)request.TenPhuCap ?? DBNull.Value),
                    new SqlParameter("@LoaiPhuCap", request.LoaiPhuCap),
                    new SqlParameter("@GhiChu", (object?)request.GhiChu ?? DBNull.Value),
                    new SqlParameter("@ThuTu", (object?)request.ThuTu ?? DBNull.Value),
                    new SqlParameter("@IsActived", request.IsActived),
                    new SqlParameter("@NguoiThucHien", userName)
                };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_PhuCap_Save", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> DeleteAllowance(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_PhuCap_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<string> DeleteAllowanceList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";
                if (request.Ids != null && request.Ids.Any())
                {
                    foreach (var id in request.Ids)
                    {
                        var parameters = new[]
                        {
                            new SqlParameter("@Id", id),
                            new SqlParameter("@NguoiThucHien", userName)
                        };

                        var result = _unitOfWork.GetRepository<StoreResultModel>()
                            .ExcuteStoredProcedure("sp_HR_PhuCap_Delete", parameters)
                            .FirstOrDefault();

                        if (result != null && !result.Success)
                        {
                            throw new Exception(result.Message);
                        }
                    }
                    response.Data = string.Join(',', request.Ids);
                }
                else
                {
                    throw new Exception("Danh sách xóa rỗng");
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<List<PayrollAllowanceRateModel>> GetAllowanceRates(GetByIdRequest request)
        {
            var response = new BaseResponse<List<PayrollAllowanceRateModel>>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@PhuCapId", request.Id)
        };

                var result = _unitOfWork.GetRepository<PayrollAllowanceRateModel>()
                    .ExcuteStoredProcedure("sp_HR_PhuCapDinhMuc_GetByPhuCapId", parameters)
                    .ToList();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> SaveAllowanceRate(PostPayrollAllowanceRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", (object?)request.RateId ?? DBNull.Value),
            new SqlParameter("@PhuCapId", (object?)request.PhuCapId ?? DBNull.Value),
            new SqlParameter("@KieuTinh", request.KieuTinh),
            new SqlParameter("@TuThang", (object?)request.TuThang ?? DBNull.Value),
            new SqlParameter("@DenThang", (object?)request.DenThang ?? DBNull.Value),
            new SqlParameter("@ChucVuId", (object?)request.ChucVuId ?? DBNull.Value),
            new SqlParameter("@DonViTinh", request.DonViTinh),
            new SqlParameter("@SoTien", request.SoTien ?? 0),
            new SqlParameter("@TyLe", (object?)request.TyLe ?? DBNull.Value),
            new SqlParameter("@IsTinhTheoNgayCong", request.IsTinhTheoNgayCong),
            new SqlParameter("@GhiChu", (object?)request.RateGhiChu ?? DBNull.Value),
            new SqlParameter("@ThuTu", (object?)request.RateThuTu ?? DBNull.Value),
            new SqlParameter("@IsActived", request.RateIsActived),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_PhuCapDinhMuc_Save", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> DeleteAllowanceRate(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_PhuCapDinhMuc_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<List<MODELCombobox>> GetAllowanceCombobox()
        {
            var response = new BaseResponse<List<MODELCombobox>>();

            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.HR_DM_PHUCAP>()
                    .GetAll(x => !x.IsDeleted && x.IsActived)
                    .OrderBy(x => x.ThuTu ?? 999)
                    .ThenBy(x => x.TenPhuCap)
                    .Select(x => new MODELCombobox
                    {
                        Value = x.Id.ToString().ToLower(),
                        Text = x.TenPhuCap
                    })
                    .ToList();

                response.Data = data;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        #endregion


        #region Phu cap com
        public BaseResponse<GetListPagingResponse> GetListPCComTrua(PostComTruaGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iPageIndex", request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage),
            totalRow
        };

                var result = _unitOfWork.GetRepository<PCComTruaModel>()
                    .ExcuteStoredProcedure("sp_HR_PCComTrua_GetList", parameters)
                    .ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(totalRow.Value);

                response.Data = resposeData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<PostPCComTruaRequest> GetPCComTruaById(GetByIdRequest request)
        {
            var response = new BaseResponse<PostPCComTruaRequest>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                var result = _unitOfWork.GetRepository<PostPCComTruaRequest>()
                    .ExcuteStoredProcedure("sp_HR_PCComTrua_GetById", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new PostPCComTruaRequest
                {
                    IsActived = true,
                    IsTinhTheoNgayCong = true
                };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }


        public BaseResponse<StoreResultModel> SavePCComTrua(PostPCComTruaRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
            new SqlParameter("@TuThang", (object?)request.TuThang ?? DBNull.Value),
            new SqlParameter("@DenThang", (object?)request.DenThang ?? DBNull.Value),
            new SqlParameter("@SoTien", request.SoTien),
            new SqlParameter("@IsTinhTheoNgayCong", request.IsTinhTheoNgayCong),
            new SqlParameter("@GhiChu", (object?)request.GhiChu ?? DBNull.Value),
            new SqlParameter("@ThuTu", (object?)request.ThuTu ?? DBNull.Value),
            new SqlParameter("@IsActived", request.IsActived),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_PCComTrua_Save", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<StoreResultModel> DeletePCComTrua(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_PCComTrua_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion

        #region Doc hai
        public BaseResponse<GetListPagingResponse> GetListPCDocHai(PostDocHaiGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iPageIndex", request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage),
            totalRow
        };

                var result = _unitOfWork.GetRepository<PCDocHaiModel>()
                    .ExcuteStoredProcedure("sp_HR_PCDocHai_GetList", parameters)
                    .ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(totalRow.Value);

                response.Data = resposeData;


            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<PostPCDocHaiRequest> GetPCDocHaiById(GetByIdRequest request)
        {
            var response = new BaseResponse<PostPCDocHaiRequest>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                var result = _unitOfWork.GetRepository<PostPCDocHaiRequest>()
                    .ExcuteStoredProcedure("sp_HR_PCDocHai_GetById", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new PostPCDocHaiRequest
                {
                    IsActived = true,
                    IsTinhTheoNgayCong = true,
                    DonViTinh = 2
                };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> SavePCDocHai(PostPCDocHaiRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
            new SqlParameter("@TenGoi", string.IsNullOrWhiteSpace(request.TenGoi) ? DBNull.Value : request.TenGoi.Trim()),
            new SqlParameter("@NgayApDung", (object?)request.NgayApDung ?? DBNull.Value),
            new SqlParameter("@SoTien", request.SoTien),
            new SqlParameter("@TyLe", (object?)request.TyLe ?? DBNull.Value),
            new SqlParameter("@DonViTinh", request.DonViTinh),
            new SqlParameter("@IsTinhTheoNgayCong", request.IsTinhTheoNgayCong),
            new SqlParameter("@GhiChu", (object?)request.GhiChu ?? DBNull.Value),
            new SqlParameter("@ThuTu", (object?)request.ThuTu ?? DBNull.Value),
            new SqlParameter("@IsActived", request.IsActived),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_PCDocHai_Save", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> DeletePCDocHai(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_PCDocHai_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }



        public BaseResponse<List<MODELCombobox>> GetPhuCapCombobox()
        {
            var response = new BaseResponse<List<MODELCombobox>>();

            try
            {
                var result = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_HR_DM_PHUCAP_GetCombobox", null)
                    .ToList();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion

        #region Bao hiem
        public BaseResponse<GetListPagingResponse> GetListInsuranceConfig(PostInsuranceConfigGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iPageIndex", request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage),
            totalRow
        };

                var result = _unitOfWork.GetRepository<InsuranceConfigModel>()
                    .ExcuteStoredProcedure("sp_HR_CauHinhBaoHiem_GetListPaging", parameters)
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(totalRow.Value);

                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<PostInsuranceConfigRequest> GetInsuranceConfigById(GetByIdRequest request)
        {
            var response = new BaseResponse<PostInsuranceConfigRequest>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                var result = _unitOfWork.GetRepository<PostInsuranceConfigRequest>()
                    .ExcuteStoredProcedure("sp_HR_CauHinhBaoHiem_GetById", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new PostInsuranceConfigRequest();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> SaveInsuranceConfig(PostInsuranceConfigRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
            new SqlParameter("@TuNgay", (object?)request.TuNgay ?? DBNull.Value),
            new SqlParameter("@DenNgay", (object?)request.DenNgay ?? DBNull.Value),

            new SqlParameter("@TyLeBhxhNld", request.TyLeBhxhNld),
            new SqlParameter("@TyLeBhxhDv", request.TyLeBhxhDv),

            new SqlParameter("@TyLeBhytNld", request.TyLeBhytNld),
            new SqlParameter("@TyLeBhytDv", request.TyLeBhytDv),

            new SqlParameter("@TyLeBhtnNld", request.TyLeBhtnNld),
            new SqlParameter("@TyLeBhtnDv", request.TyLeBhtnDv),

            new SqlParameter("@TyLeKpcdDv", (object?)request.TyLeKpcdDv ?? DBNull.Value),   // 10/12/2026: thủ tục nay có @TyLeKpcdDv (DOCUMENTS/NhanSu/Luong/cauhinh_baohiem_kpcd_10-12.sql) — trước thiếu → nút Lưu luôn lỗi

            new SqlParameter("@GhiChu", (object?)request.GhiChu ?? DBNull.Value),
            new SqlParameter("@IsActived", request.IsActived),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_CauHinhBaoHiem_Save", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> DeleteInsuranceConfig(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_CauHinhBaoHiem_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion


        #region HR_QUATRINH_BACLUONG

        public BaseResponse<GetListPagingResponse> GetListSalaryGradeHistory(PostSalaryGradeHistoryGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                var totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iNhanSuId", (object?)request.NhanSuId ?? DBNull.Value),
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword)
                ? DBNull.Value
                : request.Keyword.Trim()),
            new SqlParameter("@iPageIndex", request.PageIndex <= 0 ? 1 : request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage <= 0 ? 20 : request.RowPerPage),
            totalRow
        };

                var data = _unitOfWork.GetRepository<SalaryGradeHistoryModel>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhBacLuong_GetListPaging", parameters)
                    ?.ToList() ?? new List<SalaryGradeHistoryModel>();

                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = data;
                resposeData.TotalRow = Convert.ToInt32(totalRow.Value);

                response.Data = resposeData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<SalaryGradeHistoryModel> GetSalaryGradeHistoryById(GetByIdRequest request)
        {
            var response = new BaseResponse<SalaryGradeHistoryModel>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                var data = _unitOfWork.GetRepository<SalaryGradeHistoryModel>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhBacLuong_GetById", parameters)
                    .FirstOrDefault();

                response.Data = data ?? new SalaryGradeHistoryModel();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> SaveSalaryGradeHistory(SalaryGradeHistoryModel request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
            new SqlParameter("@NhanSuId", (object?)request.NhanSuId ?? DBNull.Value),

            new SqlParameter("@TuNgay", (object?)request.TuNgay ?? DBNull.Value),
            new SqlParameter("@DenNgay", (object?)request.DenNgay ?? DBNull.Value),

            new SqlParameter("@BacSo", (object?)request.BacSo ?? DBNull.Value),
            new SqlParameter("@TongBac", (object?)request.TongBac ?? DBNull.Value),
            new SqlParameter("@HeSoLuong", request.HeSoLuong ),

            new SqlParameter("@LyDo", (object?)request.LyDo ?? DBNull.Value),
            new SqlParameter("@IsActived", request.IsActived),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhBacLuong_Save", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> DeleteSalaryGradeHistory(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhBacLuong_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<SalaryGradeDashboardSummaryModel> GetSalaryGradeDashboardSummary()
        {
            var response = new BaseResponse<SalaryGradeDashboardSummaryModel>();

            try
            {
                var data = _unitOfWork.GetRepository<SalaryGradeDashboardSummaryModel>()
                    .ExcuteStoredProcedure("sp_HR_BacLuong_DashboardSummary")
                    .FirstOrDefault();

                response.Data = data ?? new SalaryGradeDashboardSummaryModel();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<GetListPagingResponse> GetSalaryGradeAISuggestions(PostPayrollGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter oTotalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iPageIndex", request.PageIndex <= 0 ? 1 : request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage <= 0 ? 20 : request.RowPerPage),
            oTotalRow
        };

                var result = _unitOfWork.GetRepository<SalaryGradeAlertModel>()
                    .ExcuteStoredProcedure("sp_HR_BacLuong_GetAIDeXuat", parameters)
                    .ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(oTotalRow.Value);

                response.Data = resposeData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }


        public BaseResponse<List<SalaryGradeHistoryModel>> GetSalaryGradeTimeline(GetByIdRequest request)
        {
            var response = new BaseResponse<List<SalaryGradeHistoryModel>>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@NhanSuId", request.Id)
        };

                response.Data = _unitOfWork.GetRepository<SalaryGradeHistoryModel>()
                    .ExcuteStoredProcedure("sp_HR_BacLuong_Timeline", parameters)
                    .ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> ApproveSalaryGrade(ApproveSalaryGradeRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@NhanSuId", request.NhanSuId),
            new SqlParameter("@NgayApDung", request.NgayApDung),
            new SqlParameter("@BacSoMoi", request.BacSoMoi),
            new SqlParameter("@TongBac", request.TongBac),
            new SqlParameter("@HeSoLuongMoi", request.HeSoLuongMoi),
            new SqlParameter("@LyDo", (object?)request.LyDo ?? DBNull.Value),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_BacLuong_DuyetNangBac", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion

        #region MucLuongCoSo
        public BaseResponse<GetListPagingResponse> GetListMucLuongCoSo(PostMucLuongCoSoGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iPageIndex", request.PageIndex <= 0 ? 1 : request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage <= 0 ? 20 : request.RowPerPage),
            totalRow
        };

                var result = _unitOfWork.GetRepository<MucLuongCoSoModel>()
                    .ExcuteStoredProcedure("sp_HR_MucLuongCoSo_GetListPaging", parameters)
                    .ToList();

                response.Data = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = totalRow.Value == DBNull.Value ? 0 : Convert.ToInt32(totalRow.Value)
                };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<MucLuongCoSoModel> GetMucLuongCoSoById(GetByIdRequest request)
        {
            var response = new BaseResponse<MucLuongCoSoModel>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                var result = _unitOfWork.GetRepository<MucLuongCoSoModel>()
                    .ExcuteStoredProcedure("sp_HR_MucLuongCoSo_GetById", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new MucLuongCoSoModel
                {
                    TuNgay = DateTime.Now.Date,
                    IsActived = true
                };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> SaveMucLuongCoSo(PostMucLuongCoSoRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
            new SqlParameter("@TuNgay", (object?)request.TuNgay ?? DBNull.Value),
            new SqlParameter("@DenNgay", (object?)request.DenNgay ?? DBNull.Value),
            new SqlParameter("@MucLuongCoSo", (object?)request.MucLuongCoSo ?? DBNull.Value),
            new SqlParameter("@CanCuPhapLy", string.IsNullOrWhiteSpace(request.CanCuPhapLy) ? DBNull.Value : request.CanCuPhapLy.Trim()),
            new SqlParameter("@GhiChu", string.IsNullOrWhiteSpace(request.GhiChu) ? DBNull.Value : request.GhiChu.Trim()),
            // 10/12/2026: bỏ @IsActived — sp_HR_MucLuongCoSo_Save không có tham số này («too many arguments», nút Lưu luôn hỏng).
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_MucLuongCoSo_Save", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> DeleteMucLuongCoSo(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_MucLuongCoSo_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        #endregion



        #region Luong khoan
        public BaseResponse<GetListPagingResponse> GetListKhoanNgayNghiTangThem(PostKhoanNgayNghiTangThemGetListRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iNam", (object?)request.Nam ?? DBNull.Value),
            new SqlParameter("@iThang", (object?)request.Thang ?? DBNull.Value),
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iPageIndex", request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage),
            totalRow
        };

                var result = _unitOfWork.GetRepository<KhoanNgayNghiTangThemModel>()
                    .ExcuteStoredProcedure("sp_HR_KhoanNgayNghiTangThem_GetListPaging", parameters)
                    .ToList();

                response.Data = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = totalRow.Value == DBNull.Value ? 0 : Convert.ToInt32(totalRow.Value)
                };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<LuongKhoanModel> GetKhoanNgayNghiTangThemById(GetByIdRequest request)
        {
            var response = new BaseResponse<LuongKhoanModel>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                response.Data = _unitOfWork.GetRepository<LuongKhoanModel>()
                    .ExcuteStoredProcedure("sp_HR_KhoanNgayNghiTangThem_GetById", parameters)
                    .FirstOrDefault() ?? new LuongKhoanModel();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> SaveKhoanNgayNghiTangThem(PostKhoanNgayNghiTangThemRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                if (request == null)
                {
                    response.Error = true;
                    response.Message = "Dữ liệu điều chỉnh không hợp lệ.";
                    return response;
                }

                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
            new SqlParameter("@NhanSuId", request.NhanSuId),
            new SqlParameter("@Nam", request.Nam),
            new SqlParameter("@Thang", request.Thang),
            new SqlParameter("@SoTien", request.SoTien),
            new SqlParameter("@GhiChu", string.IsNullOrWhiteSpace(request.GhiChu) ? DBNull.Value : request.GhiChu.Trim()),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_KhoanNgayNghiTangThem_Save", parameters)
                    ?.FirstOrDefault();

                response.Data = result ?? new StoreResultModel
                {
                    Success = false,
                    Message = "Store không trả về dữ liệu."
                };

                response.Message = response.Data.Message;
                response.Error = !response.Data.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> DeleteKhoanNgayNghiTangThem(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_KhoanNgayNghiTangThem_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }


        /// <summary>
        /// Nhan su khoan
        /// </summary>
        /// <returns></returns>
        public BaseResponse<List<MODELCombobox>> GetAllForComboboxLuongKhoan(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var result = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_THONGTINNHANSU_Khoan_GetCombobox")
                    .ToList();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;



        }


        public BaseResponse<LuongKhoanCheckExistsModel> CheckLuongKhoanExists(PostLuongKhoanGetListPagingRequest request)
        {
            var response = new BaseResponse<LuongKhoanCheckExistsModel>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@iNam", request.Nam ?? DateTime.Now.Year),
            new SqlParameter("@iThang", request.Thang ?? DateTime.Now.Month),
            new SqlParameter("@iPhongBanId", (object?)request.PhongBanId ?? DBNull.Value)
        };

                var result = _unitOfWork
                    .GetRepository<LuongKhoanCheckExistsModel>()
                    .ExcuteStoredProcedure("sp_HR_LuongKhoan_CheckExists", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new LuongKhoanCheckExistsModel();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> TinhLuongKhoanThang(PostTinhLuongKhoanThangRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@iNam", request.Nam),
            new SqlParameter("@iThang", request.Thang),
            new SqlParameter("@iPhongBanId", (object?)request.PhongBanId ?? DBNull.Value),
            new SqlParameter("@iChinhSachNgayCongId", (object?)request.ChinhSachNgayCongId ?? DBNull.Value),
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iGhiDe", request.GhiDe),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_LuongKhoan_TinhThang", parameters)
                    .FirstOrDefault();

                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<GetListPagingResponse> GetListLuongKhoan(PostLuongKhoanGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                var totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iNam", (object?)request.Nam ?? DBNull.Value),
            new SqlParameter("@iThang", (object?)request.Thang ?? DBNull.Value),
            new SqlParameter("@iPhongBanId", (object?)request.PhongBanId ?? DBNull.Value),
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iPageIndex", request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage),
            totalRow
        };

                var result = _unitOfWork
                    .GetRepository<LuongKhoanModel>()
                    .ExcuteStoredProcedure("sp_HR_LuongKhoan_GetListPaging", parameters)
                    ?.ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(totalRow.Value);

                response.Data = resposeData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> SaveLuongKhoan(PostLuongKhoanSaveRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                if (request == null || request.NhanSuId == Guid.Empty)
                {
                    response.Error = true;
                    response.Message = "Dữ liệu lương khoán không hợp lệ.";
                    return response;
                }

                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id == Guid.Empty ? DBNull.Value : request.Id),
            new SqlParameter("@NhanSuId", request.NhanSuId),
            new SqlParameter("@Nam", request.Nam),
            new SqlParameter("@Thang", request.Thang),
            new SqlParameter("@LoaiNhanVienId", request.LoaiNhanVienId),
            new SqlParameter("@MucTienCongKhoan", (object?)request.MucTienCongKhoan ?? DBNull.Value),
            new SqlParameter("@SoNgayCong", (object?)request.SoNgayCong ?? DBNull.Value),
            new SqlParameter("@NgayNghiTangThem", request.NgayNghiTangThem),
            new SqlParameter("@GhiChu", string.IsNullOrWhiteSpace(request.GhiChu) ? DBNull.Value : request.GhiChu.Trim()),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_LuongKhoan_Save", parameters)
                    .FirstOrDefault();
                result.Success = true;
                response.Data = result;


            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }



        #endregion


        #region Tinh luong
        /*
      SoThangLamViec         = số tháng công tác/thâm niên
SoNgayLamViecQuyDinh  = tổng ngày quy định trong tháng
SoNgayLamViecNhanSu   = ngày công tự động của nhân sự
SoNgayDieuChinh       = ngày HR chốt/chỉnh tay
NgayLamViec           = ngày dùng tính lương
      */

        /* =========================================================
   Store       : sp_HR_TinhLuongNhanSu
   Author      : Hồ Hữu Hiếu
   Create date : 09/05/2026
   Description :
       Tính lương cho 1 nhân sự.

       Công thức ngày công:
       - SoNgayLamViecNhanSu   = dbo.fn_HR_GetSoNgayLamViecNhanSu(@NhanSuId, @Nam, @Thang)
       - SoNgayLamViecQuyDinh  = dbo.fn_GetTongNgayTrongThang(@Nam, @Thang)
       - SoNgayDieuChinh       = HR_NHANSU_NGAYLAMVIEC_THANG.SoNgayDieuChinh
       - SoNgayCongThucTe      = SoNgayDieuChinh nếu > 0,
                                  ngược lại lấy SoNgayLamViecNhanSu
       - SoNgayCongChuan       = SoNgayLamViecQuyDinh
       - SoThangLamViec        = số tháng công tác/thâm niên
   ========================================================= */
        public BaseResponse<PayrollMonthModel> Calculate(PayrollCalculateRequest request)
        {
            var response = new BaseResponse<PayrollMonthModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                if (request == null || request.NhanSuId == null || request.NhanSuId == Guid.Empty)
                {
                    response.Error = true;
                    response.Message = "Chưa chọn nhân sự cần tính lương.";
                    response.Data = new PayrollMonthModel();
                    return response;
                }

                var namTinh = request.Nam <= 0 ? DateTime.Now.Year : request.Nam;
                var thangTinh = request.Thang <= 0 ? DateTime.Now.Month : request.Thang;
                if (_unitOfWork.GetRepository<HR_BANGLUONG_THANG>()
                    .GetAll(x => !x.IsDeleted && x.NhanSuId == request.NhanSuId.Value && x.Nam == namTinh && x.Thang == thangTinh && x.TrangThaiDuyet >= 2)
                    .Any())
                {
                    throw new Exception("Lương tháng này của nhân sự đã chốt hoặc đã chi. Hãy bỏ chốt trước khi tính lại.");
                }

                var parameters = new[]
                {
            new SqlParameter("@NhanSuId", request.NhanSuId.Value),
            new SqlParameter("@Nam", request.Nam <= 0 ? DateTime.Now.Year : request.Nam),
            new SqlParameter("@Thang", request.Thang <= 0 ? DateTime.Now.Month : request.Thang),
            new SqlParameter("@NguoiThucHien", userName),
            new SqlParameter("@IsReturnResult", true)
        };

                var result = _unitOfWork.GetRepository<PayrollMonthModel>()
                    .ExcuteStoredProcedure("sp_HR_TinhLuongNhanSu", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new PayrollMonthModel();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
                response.Data = new PayrollMonthModel();
            }

            return response;
        }
        /* =========================================================
   Store       : sp_HR_TinhLuongTatCaNhanSu
   Author      : Hồ Hữu Hiếu
   Create date : 09/05/2026
   Description :
       - Tính lương toàn bộ nhân sự chính thức LoaiNhanVienId = 1.
       - Gọi sp_HR_TinhLuongNhanSu cho từng nhân sự.
       - Các hàm ngày công được xử lý tập trung trong sp_HR_TinhLuongNhanSu:
           dbo.fn_HR_GetSoNgayLamViecNhanSu
           dbo.fn_GetTongNgayTrongThang
   ========================================================= */
        /* [10/12/2026] Chống đệ quy vô hạn: CalculateAll → GhiLuongTheoMau → GetListPayroll → (còn người chưa có bảng lương) → CalculateAll …
           BE sập «Stack overflow» khi job PayrollSchedulerService tính T11/2026 (10 người trong roster mà sp_HR_TinhLuongTatCaNhanSu không tạo dòng).
           Đang ở trong CalculateAll thì GetListPayroll KHÔNG tự tính lại — chỉ trả danh sách như hiện có. */
        private int _dangTinhLuong;

        public BaseResponse<StoreResultModel> CalculateAll(PayrollCalculateRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();
            _dangTinhLuong++;
            try
            {
                if (request == null)
                {
                    response.Error = true;
                    response.Message = "Dữ liệu tính lương không hợp lệ.";
                    return response;
                }

                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var nam = request.Nam <= 0 ? DateTime.Now.Year : request.Nam;
                var thang = request.Thang <= 0 ? DateTime.Now.Month : request.Thang;

                // [05/12/2026 phase28] Tháng chưa tới: chỉ xem trước (màn Bảng lương / Sổ lương), không lưu bảng lương / lương khoán
                if (nam * 100 + thang > DateTime.Now.Year * 100 + DateTime.Now.Month)
                {
                    response.Error = true;
                    response.Message = $"Tháng {thang:00}/{nam} chưa tới — lương tháng tương lai chỉ xem trước, không lưu. Tính và lưu từ tháng hiện tại trở về trước.";
                    return response;
                }

                // Lương CTV (sheet «CTV <tháng>»): tháng chưa có lương khoán thì tự phát sinh theo mức khoán gần nhất
                var ctvMoi = 0;
                try
                {
                    ctvMoi = _unitOfWork.GetRepository<LuongKhoanPhatSinhModel>().ExcuteStoredProcedure("sp_HR_LuongKhoan_TuPhatSinh",
                        new[] { new SqlParameter("@iNam", nam), new SqlParameter("@iThang", thang), new SqlParameter("@iNguoi", userName) })
                        .FirstOrDefault()?.SoDong ?? 0;
                }
                catch { /* CSDL chưa có SP → bỏ qua */ }
                LuuVetNhanSu(null);   // bắt mọi thay đổi hồ sơ từ các màn khác trước khi tính lương
                // Nhân viên khoán theo dự án: tiền công tháng = bảng lương chỉnh lý (giờ/khối lượng × đơn giá + thưởng) — chinhly_vao_luong_01-12.sql
                try
                {
                    _unitOfWork.GetRepository<LuongKhoanPhatSinhModel>().ExcuteStoredProcedure("sp_HR_LuongKhoan_TuChinhLy",
                        new[] { new SqlParameter("@iNam", nam), new SqlParameter("@iThang", thang), new SqlParameter("@iNguoi", userName) }).ToList();
                }
                catch { /* CSDL chưa có SP → bỏ qua */ }
                // Lương CTV theo công thức sheet CTV: Thực lãnh = Mức khoán + ngày nghỉ/tăng thêm − tạm ứng (luong_congthuc_dauvao_01-12.sql)
                try
                {
                    _unitOfWork.GetRepository<LuongKhoanPhatSinhModel>().ExcuteStoredProcedure("sp_HR_LuongKhoan_TinhCongThuc",
                        new[] { new SqlParameter("@iNam", nam), new SqlParameter("@iThang", thang), new SqlParameter("@iNhanSuId", DBNull.Value), new SqlParameter("@iNguoi", userName) }).ToList();
                }
                catch { /* CSDL chưa có SP → bỏ qua */ }

                var parameters = new[]
                {
            new SqlParameter("@Nam", nam),
            new SqlParameter("@Thang", thang),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_TinhLuongTatCaNhanSu", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new StoreResultModel
                {
                    Success = false,
                    Message = "Store không trả về dữ liệu."
                };

                response.Message = response.Data.Message;
                response.Error = !response.Data.Success;
                if (!response.Error)
                {
                    // Lương theo công thức mẫu (NS 3341): số lưu = số trên màn Bảng lương (roster), không đụng bảng đã chốt
                    var mau = GhiLuongTheoMau(nam, thang, userName);
                    // MỘT NGUỒN: dòng nhóm khoán (CTV/khoán/thời vụ) trong bảng lương = bản sao lương khoán (dongbo_khoan_bangluong_01-12.sql)
                    try
                    {
                        _unitOfWork.GetRepository<LuongKhoanPhatSinhModel>().ExcuteStoredProcedure("sp_HR_BangLuong_DongBoKhoan",
                            new[] { new SqlParameter("@iNam", nam), new SqlParameter("@iThang", thang), new SqlParameter("@iNguoi", userName) }).ToList();
                    }
                    catch { /* CSDL chưa có SP → bỏ qua */ }
                    if (ctvMoi > 0) mau += $" Tự phát sinh lương khoán {ctvMoi} CTV.";
                    if (!string.IsNullOrEmpty(mau)) { response.Data.Message += mau; response.Message = response.Data.Message; }
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            finally { _dangTinhLuong--; }

            return response;
        }

        /* LƯƠNG THEO CÔNG THỨC MẪU «Bảng thanh toán tiền lương và phụ cấp» (sheet NS 3341 của kế toán, 30/11/2026)
           Roster (sp_HR_BangLuong_GetListPaging, bước 13a) tính E/F/H/I/J/K theo tham số HR_LUONG_THAMSO_NHANSU.
           Hàm này ghi đúng các số đó vào HR_BANGLUONG_THANG cho người có tham số: thêm dòng còn thiếu, cập nhật dòng
           chưa chốt; dòng đã chốt / đã chi (TrangThaiDuyet ≥ 2) giữ nguyên. SQL: DOCUMENTS/NhanSu/Luong/LuongMau_NS3341.sql */
        public string GhiLuongTheoMau(int nam, int thang, string? nguoi = null)
        {
            // [05/12/2026 phase28] không lưu lương cho tháng chưa tới
            if (nam * 100 + thang > DateTime.Now.Year * 100 + DateTime.Now.Month) return string.Empty;
            try
            {
                nguoi = string.IsNullOrWhiteSpace(nguoi) ? "system" : nguoi;
                List<LuongMauDongModel> ds;
                try
                {
                    ds = _unitOfWork.GetRepository<LuongMauDongModel>().ExcuteStoredProcedure("sp_HR_LuongMau_DanhSach",
                        new[] { new SqlParameter("@iNam", nam), new SqlParameter("@iThang", thang) }).ToList();
                }
                catch { return string.Empty; }   // CSDL chưa có bảng tham số → giữ cách cũ
                if (ds.Count == 0) return string.Empty;
                var khoanDong = ds.GroupBy(x => x.NhanSuId).ToDictionary(g => g.Key, g => g.First());
                var khoan = khoanDong.ToDictionary(x => x.Key, x => x.Value.KhoanKhac);

                var roster = GetListPayroll(new PostPayrollGetListPagingRequest { Nam = nam, Thang = thang, PageIndex = 1, RowPerPage = 5000 });
                if (roster.Error) return " Lương theo mẫu chưa ghi được: " + roster.Message;
                var dong = ((roster.Data?.Data as IEnumerable<PayrollMonthModel>) ?? Enumerable.Empty<PayrollMonthModel>())
                    .Where(x => khoan.ContainsKey(x.NhanSuId)).GroupBy(x => x.NhanSuId).Select(g => g.First()).ToList();
                if (dong.Count == 0) return string.Empty;

                var repo = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>();
                // lấy cả dòng đã xoá mềm (khoá duy nhất NhanSuId+Nam+Thang): người quay lại danh sách thì dùng lại dòng đó
                var co = repo.GetAll(x => x.Nam == nam && x.Thang == thang).ToList()
                    .GroupBy(x => x.NhanSuId).ToDictionary(g => g.Key, g => g.OrderBy(x => x.IsDeleted).ThenByDescending(x => x.TrangThaiDuyet).First());
                int them = 0, sua = 0, giu = 0;
                foreach (var r in dong)
                {
                    var moi = !co.TryGetValue(r.NhanSuId, out var bl);
                    if (!moi && !bl!.IsDeleted && bl.TrangThaiDuyet >= LUONG_DA_CHOT) { giu++; continue; }
                    if (!moi && bl!.IsDeleted) { bl.IsDeleted = false; bl.TrangThaiDuyet = 0; }
                    if (moi)
                        bl = new HR_BANGLUONG_THANG { Id = Guid.NewGuid(), NhanSuId = r.NhanSuId, Nam = nam, Thang = thang, TrangThaiDuyet = 0, IsActived = true, IsDeleted = false, NgayTao = DateTime.Now, NguoiTao = nguoi };
                    var k = khoan[r.NhanSuId];
                    var kd = khoanDong[r.NhanSuId];
                    var themGio = kd.ThemGio;   // K nằm trong khoản khác (N = khoản khác − K)
                    var bh = r.TruBaoHiem;
                    bl!.SoNgayCongChuan = r.SoNgayCongChuan;
                    bl.SoNgayCongThucTe = r.NgayLamViec;
                    bl.LuongHopDong = r.ThanhTien;
                    bl.LuongTinhLuong = r.ThanhTien;
                    bl.LuongTheoNgayCong = r.LuongTinhLuong;
                    bl.PhuCapAnTrua = r.PCComTrua;
                    bl.PhuCapXangXe = r.PC - k;
                    bl.ThuongKhac = themGio;        // K Thêm giờ / Mừng SN
                    bl.PhuCapKhac = k - themGio;     // N Tạm ứng dự án (± hoàn ứng)
                    bl.PhuCapDocHai = 0;
                    bl.TongThuNhap = r.TongThuNhap;
                    bl.BhxhNlD = Math.Round(bh * 8m / 10.5m, 0);
                    bl.BhytNlD = Math.Round(bh * 1.5m / 10.5m, 0);
                    bl.BhtnNlD = bh - bl.BhxhNlD - bl.BhytNlD;
                    bl.TongBaoHiemNlD = bh;
                    bl.ThuNhapChiuThue = r.TongThuNhap;
                    // O Thực nhận = roster; Q Thanh toán = O − P. Điều chỉnh có đánh dấu "ThucLinh" (13b) là số thanh toán trước tạm ứng
                    var thucNhan = r.LuongCanBanThucLanhVaPhuCap;
                    bl.TamUng = kd.TamUngLuong;
                    bl.ThucLinh = r.ThucLinh - kd.TamUngLuong;
                    bl.KhauTruKhac = Math.Max(0, thucNhan - kd.TamUngLuong - bl.ThucLinh);
                    bl.SoThangLamViec = r.SoThangLamViec;
                    if (moi) { repo.Add(bl); them++; }
                    else { bl.NgaySua = DateTime.Now; bl.NguoiSua = nguoi; repo.Update(bl); sua++; }
                }
                _unitOfWork.Commit();
                return $" Lương theo mẫu: thêm {them}, cập nhật {sua}" + (giu > 0 ? $", giữ {giu} dòng đã chốt" : "") + ".";
            }
            catch (Exception ex)
            {
                return " Lương theo mẫu chưa ghi được: " + (ex.InnerException?.Message ?? ex.Message);
            }
        }
        /* =========================================================
      Store       : sp_HR_BangLuong_GetListPaging
      Author      : Hồ Hữu Hiếu
      Create date : 09/05/2026
      Description :
          Hiển thị bảng lương tháng.

          Công thức ngày công:
          - SoNgayLamViecNhanSu   = dbo.fn_HR_GetSoNgayLamViecNhanSu(NhanSuId, Nam, Thang)
          - SoNgayLamViecQuyDinh  = dbo.fn_GetTongNgayTrongThang(Nam, Thang)
          - SoNgayDieuChinh       = HR_NHANSU_NGAYLAMVIEC_THANG.SoNgayDieuChinh
          - NgayLamViec           = SoNgayDieuChinh nếu > 0,
                                     ngược lại lấy SoNgayLamViecNhanSu
          - SoThangLamViec        = số tháng công tác/thâm niên
      ========================================================= */


        public BaseResponse<GetListPagingResponse> GetListPayroll(
     PostPayrollGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                request ??= new PostPayrollGetListPagingRequest();

                var nam =
                    request.Nam ?? DateTime.Now.Year;

                var thang =
                    request.Thang ?? DateTime.Now.Month;

                var pageIndex =
                    request.PageIndex <= 0
                        ? 1
                        : request.PageIndex;

                var rowPerPage =
                    request.RowPerPage <= 0
                        ? 20
                        : request.RowPerPage;

                SqlParameter[] BuildParameters(
                    out SqlParameter totalRow)
                {
                    totalRow =
                        new SqlParameter
                        {
                            ParameterName = "@oTotalRow",
                            SqlDbType = SqlDbType.BigInt,
                            Direction = ParameterDirection.Output
                        };

                    return new[]
                    {
                new SqlParameter(
                    "@iNam",
                    SqlDbType.Int)
                {
                    Value = nam
                },

                new SqlParameter(
                    "@iThang",
                    SqlDbType.Int)
                {
                    Value = thang
                },

                new SqlParameter(
                    "@iPhongBanId",
                    SqlDbType.UniqueIdentifier)
                {
                    Value =
                        request.PhongBanId.HasValue
                            ? request.PhongBanId.Value
                            : DBNull.Value
                },

                new SqlParameter(
                    "@iKeyword",
                    SqlDbType.NVarChar,
                    255)
                {
                    Value =
                        string.IsNullOrWhiteSpace(request.Keyword)
                            ? DBNull.Value
                            : request.Keyword.Trim()
                },

                new SqlParameter(
                    "@iPageIndex",
                    SqlDbType.Int)
                {
                    Value = pageIndex
                },

                new SqlParameter(
                    "@iRowsPerPage",
                    SqlDbType.Int)
                {
                    Value = rowPerPage
                },

                totalRow
            };
                }

                /* =====================================================
                   QUERY LẦN 1
                   ===================================================== */

                var parameters =
                    BuildParameters(
                        out var totalRow
                    );

                var result =
                    _unitOfWork
                        .GetRepository<PayrollMonthModel>()
                        .ExcuteStoredProcedure(
                            "sp_HR_BangLuong_GetListPaging",
                            parameters)
                        ?.ToList()
                    ?? new List<PayrollMonthModel>();

                /* =====================================================
                   KIỂM TRA CÓ DÒNG CHƯA ĐƯỢC TẠO BẢNG LƯƠNG HAY KHÔNG

                   Lỗi cũ:
                   chỉ kiểm tra result.Any()

                   Nhưng store luôn trả nhân sự,
                   Id có thể = Guid.Empty.
                   ===================================================== */

                var chuaCoBangLuong =
                    result.Any(
                        x =>
                            x.Id == Guid.Empty
                    );

                /* =====================================================
                   NẾU CÓ NHÂN SỰ CHƯA CÓ BẢNG LƯƠNG
                   THÌ TÍNH LƯƠNG TOÀN BỘ
                   ===================================================== */

                if (chuaCoBangLuong && _dangTinhLuong == 0)   // [10/12/2026] đang trong CalculateAll → không gọi lại (chống đệ quy)
                {
                    var calculateResponse =
                        CalculateAll(
                            new PayrollCalculateRequest
                            {
                                Nam = nam,
                                Thang = thang
                            }
                        );

                    if (calculateResponse.Error)
                    {
                        response.Error = true;
                        response.Message =
                            calculateResponse.Message;

                        return response;
                    }

                    /* =================================================
                       QUERY LẠI SAU KHI TÍNH
                       ================================================= */

                    parameters =
                        BuildParameters(
                            out totalRow
                        );

                    result =
                        _unitOfWork
                            .GetRepository<PayrollMonthModel>()
                            .ExcuteStoredProcedure(
                                "sp_HR_BangLuong_GetListPaging",
                                parameters)
                            ?.ToList()
                        ?? new List<PayrollMonthModel>();
                }

                /* =====================================================
                   RESPONSE
                   ===================================================== */

                response.Data =
                    new GetListPagingResponse
                    {
                        PageIndex =
                            pageIndex,

                        Data =
                            result,

                        TotalRow =
                            totalRow.Value == null
                            || totalRow.Value == DBNull.Value
                                ? 0
                                : Convert.ToInt32(
                                    totalRow.Value
                                )
                    };

                response.Error = false;
            }
            catch (Exception ex)
            {
                response.Error = true;

                response.Message =
                    ex.InnerException?.Message
                    ?? ex.Message;
            }

            return response;
        }

        /* =========================================================
           CHI LƯƠNG THÁNG
           Trạng thái trên HR_BANGLUONG_THANG.TrangThaiDuyet:
             0/1 chưa chốt → 2 đã chốt → 3 đã chi
           Số tiền lấy từ sp_HR_BangLuong_GetListPaging (LuongCanBanThucLanhVaPhuCap) để khớp bảng lương và phiếu lương.
           ========================================================= */
        private const int LUONG_DA_CHOT = 2;
        private const int LUONG_DA_CHI = 3;

        public int SoDongLuongDaKhoa(int nam, int thang)
        {
            return _unitOfWork.GetRepository<HR_BANGLUONG_THANG>()
                .GetAll(x => !x.IsDeleted && x.Nam == nam && x.Thang == thang && x.TrangThaiDuyet >= LUONG_DA_CHOT)
                .Count();
        }

        /* TÍNH LƯƠNG TỰ ĐỘNG HÀNG THÁNG (PayrollSchedulerService gọi mỗi ngày một lần)
           - Kỳ lương là tháng liền trước.
           - Từ ngày 1 đến ngày 10: tính lại mỗi đêm để nhận công, phép, điều chỉnh nhập muộn.
           - Sau ngày 10: chỉ tính khi tháng đó chưa có bảng lương (máy chủ tắt đúng dịp đầu tháng).
           - Đã chốt hoặc chi dù một dòng thì không đụng tới nữa. Tăng ca chỉ tính khi tháng đó chưa có dòng nào. */
        private const int NGAY_CUOI_TU_TINH_LUONG = 10;

        public BaseResponse<string> TuDongTinhLuong(DateTime bayGio, bool tinhLaiThangDaCo = false)
        {
            var response = new BaseResponse<string>();
            try
            {
                var ky = new DateTime(bayGio.Year, bayGio.Month, 1).AddMonths(-1);
                var trangThai = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>()
                    .GetAll(x => !x.IsDeleted && x.Nam == ky.Year && x.Thang == ky.Month)
                    .Select(x => x.TrangThaiDuyet).ToList();
                var tenKy = $"tháng {ky.Month}/{ky.Year}";

                var bu = PhatSinhLuongThieu(ky);
                if (trangThai.Any(x => x >= LUONG_DA_CHOT) || ThangDaKhoa(ky.Year, ky.Month))
                {
                    response.Data = $"Lương {tenKy} đã chốt, không tính lại.{bu}";
                    return response;
                }
                // 14/12/2026 (Đợt 0): tháng ĐÃ CÓ bảng lương (nhập file, sửa tay, tính bằng nút) thì job KHÔNG tự tính lại — sự cố 10/12 job ghi đè
                // 13 dòng T11 đã nhập từ file. Tính lại tháng đã có chỉ bằng nút ở phân hệ Lương. Muốn như cũ (tự tính lại tới ngày 10):
                // cấu hình "TinhLuongTuDong:TinhLaiThangDaCo": "true".
                if (trangThai.Count > 0 && !tinhLaiThangDaCo)
                {
                    response.Data = $"Lương {tenKy} đã có — job không tự tính lại (tính lại bằng nút ở phân hệ Lương).{bu}";
                    return response;
                }
                if (trangThai.Count > 0 && bayGio.Day > NGAY_CUOI_TU_TINH_LUONG)
                {
                    response.Data = $"Lương {tenKy} đã có, quá ngày {NGAY_CUOI_TU_TINH_LUONG} nên không tính lại.{bu}";
                    return response;
                }

                var ghiChu = bu;
                var tangCa = GetListTangCa(new PostTangCaGetListPagingRequest { Nam = ky.Year, Thang = ky.Month, PageIndex = 1, RowPerPage = 1 });
                if (!tangCa.Error && (tangCa.Data?.Data as IEnumerable<TangCaThangModel>)?.Any() != true)
                {
                    var tinhTangCa = CalculateTangCa(new PostTangCaGetListPagingRequest { Nam = ky.Year, Thang = ky.Month, PageIndex = 1, RowPerPage = 1 });
                    if (tinhTangCa.Error) ghiChu = " Tăng ca chưa tính được: " + tinhTangCa.Message;
                }

                var luong = CalculateAll(new PayrollCalculateRequest { Nam = ky.Year, Thang = ky.Month });
                if (luong.Error) throw new Exception(luong.Message + ghiChu);
                response.Data = $"Đã tính lương {tenKy}.{ghiChu}";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        /* Tháng cũ chưa có bảng lương nào thì phát sinh mặc định (chưa chốt) để lợi nhuận, quỹ lương, hiệu suất có số.
           Chỉ lùi 12 tháng và không trước tháng đầu tiên có giờ công; tháng đã có dù một dòng thì giữ nguyên. */
        private string PhatSinhLuongThieu(DateTime ky)
        {
            var dau = ky.AddMonths(-11);
            var gio = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.IsDeleted != true && x.NgayHoanThanh >= dau).Select(x => (DateTime?)x.NgayHoanThanh).Min();
            if (gio == null) return string.Empty;
            if (gio.Value > dau) dau = new DateTime(gio.Value.Year, gio.Value.Month, 1);
            var daCo = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>().GetAll(x => !x.IsDeleted && x.Nam >= dau.Year).Select(x => new { x.Nam, x.Thang }).Distinct().ToList().Select(x => (x.Nam, x.Thang)).ToHashSet();
            var xong = new List<string>(); var loi = new List<string>();
            for (var t = dau; t < ky; t = t.AddMonths(1))
            {
                if (daCo.Contains((t.Year, t.Month)))
                {
                    // [02/12/2026] tháng đã chốt / đã chi (dù một dòng) hoặc kỳ đã xác nhận chi trả: KHÔNG bổ sung / ghi đè (giữ số thực chi)
                    if (ThangDaKhoa(t.Year, t.Month)) continue;
                    // Tháng đã có bảng lương: bổ sung người áp công thức mẫu còn thiếu (không tính lại người đã có)
                    if (ThieuNguoiLuongMau(t.Year, t.Month))
                    {
                        var bs = GhiLuongTheoMau(t.Year, t.Month, "system");
                        if (bs.Contains("thêm")) xong.Add($"{t.Month}/{t.Year} (bổ sung người)");
                    }
                    continue;
                }
                var r = CalculateAll(new PayrollCalculateRequest { Nam = t.Year, Thang = t.Month });
                if (r.Error) loi.Add($"{t.Month}/{t.Year}: {r.Message}"); else xong.Add($"{t.Month}/{t.Year}");
            }
            return (xong.Count > 0 ? " Đã phát sinh lương tháng cũ: " + string.Join(", ", xong) + "." : "") + (loi.Count > 0 ? " Chưa phát sinh được: " + string.Join("; ", loi) + "." : "");
        }

        // [02/12/2026] tháng khoá: có dòng bảng lương đã chốt / đã chi, hoặc kỳ đã xác nhận chi trả (HR_LUONG_KY_CHITRA, SP sổ lương)
        private bool ThangDaKhoa(int nam, int thang)
        {
            if (_unitOfWork.GetRepository<HR_BANGLUONG_THANG>().GetAll(x => !x.IsDeleted && x.Nam == nam && x.Thang == thang && x.TrangThaiDuyet >= LUONG_DA_CHOT).Any()) return true;
            try
            {
                var kq = _unitOfWork.GetRepository<LuongMauDongModel>().ExcuteStoredProcedure("sp_HR_LUONG_KyChiTra_LaKhoa",
                    new[] { new SqlParameter("@Nam", nam), new SqlParameter("@Thang", thang) }).ToList();
                return kq.Count > 0;
            }
            catch { return false; }
        }

        // Tháng có người áp công thức mẫu (có tham số, đang làm trong tháng) mà chưa có dòng bảng lương
        private bool ThieuNguoiLuongMau(int nam, int thang)
        {
            try
            {
                var ds = _unitOfWork.GetRepository<LuongMauDongModel>().ExcuteStoredProcedure("sp_HR_LuongMau_DanhSach",
                    new[] { new SqlParameter("@iNam", nam), new SqlParameter("@iThang", thang) }).Select(x => x.NhanSuId).ToList();
                if (ds.Count == 0) return false;
                var dau = new DateTime(nam, thang, 1); var cuoi = dau.AddMonths(1).AddDays(-1);
                var dangLam = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                    .GetAll(x => !x.IsDeleted && ds.Contains(x.Id) && (x.NgayVaoCty == null || x.NgayVaoCty <= cuoi) && (x.NgayKetThucHopDong == null || x.NgayKetThucHopDong >= dau) && (x.IsActived || x.NgayKetThucHopDong != null))
                    .Select(x => x.Id).ToList();
                if (dangLam.Count == 0) return false;
                var coLuong = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>().GetAll(x => !x.IsDeleted && x.Nam == nam && x.Thang == thang && dangLam.Contains(x.NhanSuId)).Select(x => x.NhanSuId).Distinct().Count();
                return coLuong < dangLam.Count;
            }
            catch { return false; }
        }

        private static decimal TienLuongThucChi(PayrollMonthModel x)
        {
            return x.LuongCanBanThucLanhVaPhuCap > 0 ? x.LuongCanBanThucLanhVaPhuCap : x.ThucLinh;
        }

        public BaseResponse<List<ChiLuongModel>> GetListChiLuong(PostPayrollGetListPagingRequest request)
        {
            var response = new BaseResponse<List<ChiLuongModel>>();
            try
            {
                request.Nam ??= DateTime.Now.Year;
                request.Thang ??= DateTime.Now.Month;
                request.PageIndex = 1;
                request.RowPerPage = 5000;

                var bangLuong = GetListPayroll(request);
                if (bangLuong.Error)
                    throw new Exception(bangLuong.Message);

                var dong = ((bangLuong.Data?.Data as IEnumerable<PayrollMonthModel>) ?? Enumerable.Empty<PayrollMonthModel>())
                    .Where(x => x.Id != Guid.Empty)
                    .GroupBy(x => x.Id).Select(g => g.First())
                    .ToList();

                int nam = request.Nam.Value, thang = request.Thang.Value;
                int namTruoc = thang == 1 ? nam - 1 : nam, thangTruoc = thang == 1 ? 12 : thang - 1;
                var nhanSuIds = dong.Select(x => x.NhanSuId).Distinct().ToList();

                var luong = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>()
                    .GetAll(x => !x.IsDeleted && x.Nam == nam && x.Thang == thang)
                    .ToList().GroupBy(x => x.Id).ToDictionary(g => g.Key, g => g.First());
                var luongTruoc = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>()
                    .GetAll(x => !x.IsDeleted && x.Nam == namTruoc && x.Thang == thangTruoc)
                    .ToList().GroupBy(x => x.NhanSuId).ToDictionary(g => g.Key, g => g.First().ThucLinh);
                var nhanSu = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                    .GetAll(x => nhanSuIds.Contains(x.Id))
                    .Select(x => new { x.Id, x.NganHang, x.SoTaiKhoan, x.ChuTaiKhoan })
                    .ToList().ToDictionary(x => x.Id);
                var taiKhoan = _unitOfWork.GetRepository<V_TAIKHOAN_NHANSU>()
                    .GetAll(x => nhanSuIds.Contains(x.NhanSuId))
                    .Select(x => new { x.NhanSuId, x.TaiKhoanId })
                    .ToList().GroupBy(x => x.NhanSuId).ToDictionary(g => g.Key, g => g.First().TaiKhoanId);

                response.Data = dong.Select(x =>
                {
                    luong.TryGetValue(x.Id, out var e);
                    nhanSu.TryGetValue(x.NhanSuId, out var ns);
                    var thucLinh = TienLuongThucChi(x);
                    var thuong = e?.ThuongKhac ?? 0;
                    var khauTru = e?.KhauTruKhac ?? 0;
                    return new ChiLuongModel
                    {
                        Id = x.Id,
                        NhanSuId = x.NhanSuId,
                        TaiKhoanId = taiKhoan.TryGetValue(x.NhanSuId, out var tk) ? tk : null,
                        MaNhanSu = x.MaNhanSu,
                        HoTen = x.HoTen,
                        TenChucVu = x.TenChucVu,
                        NgayLamViec = x.NgayLamViec,
                        ThucLinh = thucLinh,
                        Thuong = thuong,
                        KhauTru = khauTru,
                        TongChi = thucLinh + thuong - khauTru,
                        // So trên cùng một cột của bảng lương để hai tháng cùng cách tính
                        ThangTruoc = e != null && luongTruoc.TryGetValue(x.NhanSuId, out var truoc) && truoc > 0 && e.ThucLinh > 0
                            ? Math.Round(thucLinh * truoc / e.ThucLinh)
                            : null,
                        NganHang = ns?.NganHang,
                        SoTaiKhoan = ns?.SoTaiKhoan,
                        ChuTaiKhoan = string.IsNullOrWhiteSpace(ns?.ChuTaiKhoan) ? x.HoTen : ns!.ChuTaiKhoan,
                        TrangThaiDuyet = e?.TrangThaiDuyet ?? x.TrangThaiDuyet ?? 0,
                        NgayChotLuong = e?.NgayChotLuong,
                        NguoiChotLuong = e?.NguoiChotLuong,
                        GhiChu = e?.GhiChu ?? x.GhiChu,
                        ChuaXetLuong = x.ChuaXetLuong,
                        NgayTinh = e == null ? null : e.NgaySua ?? e.NgayTao,
                        NguoiTinh = e == null ? null : e.NguoiSua ?? e.NguoiTao,
                        BacLuongText = x.BacLuongText,
                        HeSoLuong = x.HeSoLuong,
                        MucLuongCoSo = x.MucLuongCoSo,
                        ThanhTien = x.ThanhTien,
                        TruBaoHiem = x.TruBaoHiem,
                        SoNgayCongChuan = x.SoNgayCongChuan,
                        PCComTrua = x.PCComTrua,
                        PCXangXe = x.PC
                    };
                }).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // Trả về danh sách tài khoản cần báo (chỉ khi CHI)
        // duocDuyetChi: người chi lương cũng được duyệt phiếu chi thì phiếu lập ra là phiếu đã duyệt, ngược lại để chờ duyệt
        public BaseResponse<List<string>> ChiLuong(ChiLuongRequest request, bool duocDuyetChi = false)
        {
            var response = new BaseResponse<List<string>> { Data = new List<string>() };
            try
            {
                var thaoTac = (request.ThaoTac ?? string.Empty).Trim().ToUpperInvariant();
                if (thaoTac is not ("CHOT" or "BOCHOT" or "CHI" or "BOCHI"))
                    throw new Exception("Thao tác không hợp lệ.");

                var chiTiet = (request.ChiTiet ?? new List<ChiLuongDongRequest>())
                    .GroupBy(x => x.Id).ToDictionary(g => g.Key, g => g.First());
                if (chiTiet.Count == 0)
                    throw new Exception("Chưa chọn nhân sự.");
                if (request.NgayChi.HasValue && request.NgayChi.Value.Date > DateTime.Today)
                    throw new Exception("Ngày chi không được sau hôm nay.");

                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";
                var ids = chiTiet.Keys.ToList();
                var repo = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>();
                var ds = repo.GetAll(x => !x.IsDeleted && ids.Contains(x.Id) && x.Nam == request.Nam && x.Thang == request.Thang).ToList();
                if (ds.Count != ids.Count)
                    throw new Exception("Danh sách lương đã thay đổi. Hãy tải lại rồi thao tác lại.");

                // Kiểm tra trước toàn bộ: hoặc làm hết, hoặc không làm dòng nào
                var sai = thaoTac switch
                {
                    "CHOT" => ds.Count(x => x.TrangThaiDuyet >= LUONG_DA_CHOT),
                    "BOCHI" => ds.Count(x => x.TrangThaiDuyet != LUONG_DA_CHI),
                    _ => ds.Count(x => x.TrangThaiDuyet != LUONG_DA_CHOT)
                };
                if (sai > 0)
                    throw new Exception($"Có {sai} dòng không còn ở trạng thái phù hợp. Hãy tải lại rồi thao tác lại.");

                var now = DateTime.Now;
                var soPhieu = string.Empty;
                if (thaoTac == "CHI")
                {
                    if (chiTiet.Values.Any(x => x.Thuong < 0 || x.KhauTru < 0))
                        throw new Exception("Tiền thưởng và khấu trừ không được âm.");
                    if (request.LapPhieuChi || request.TongTien.HasValue)
                    {
                        var tien = TienPhaiChi(request.Nam, request.Thang, ds.Select(x => x.Id).ToHashSet(), request.GopKpiTangCa,
                            x => (chiTiet[x.Id].Thuong, chiTiet[x.Id].KhauTru));
                        if (tien.Count != ds.Count)
                            throw new Exception("Bảng lương đang hiển thị thiếu người. Hãy tải lại rồi thao tác lại.");
                        var tong = tien.Values.Sum();
                        if (request.TongTien.HasValue && Math.Abs(request.TongTien.Value - tong) > ds.Count)
                            throw new Exception($"Số tiền đã thay đổi: máy chủ tính {tong:N0} đ. Hãy tải lại rồi thao tác lại.");
                        if (request.LapPhieuChi)
                        {
                            if (tien.Values.Any(x => x < 0) || tong <= 0)
                                throw new Exception("Tổng chi phải lớn hơn 0 và không ai được âm thì mới lập được phiếu chi.");
                            soPhieu = SoPhieuLuongTiep(request.Nam, request.Thang);
                            TaoPhieuChiLuong(soPhieu, $"Chi lương tháng {request.Thang}/{request.Nam}, {ds.Count} người", tong, request.NgayChi ?? now, request.HinhThuc,
                                new[] { ("334", tong, "Trả lương người lao động") }, duocDuyetChi, userName);
                        }
                    }
                }
                else if (thaoTac == "BOCHI")
                {
                    HuyPhieuChiLuong(ds, request.Nam, request.Thang, userName, now);
                }

                foreach (var e in ds)
                {
                    var dong = chiTiet[e.Id];
                    switch (thaoTac)
                    {
                        case "CHOT":
                            e.TrangThaiDuyet = LUONG_DA_CHOT;
                            e.NgayChotLuong = now;
                            e.NguoiChotLuong = userName;
                            break;
                        case "BOCHOT":
                            e.TrangThaiDuyet = 1;
                            e.NgayChotLuong = null;
                            e.NguoiChotLuong = null;
                            break;
                        case "CHI":
                            if (dong.Thuong < 0 || dong.KhauTru < 0)
                                throw new Exception("Tiền thưởng và khấu trừ không được âm.");
                            e.TrangThaiDuyet = LUONG_DA_CHI;
                            e.ThuongKhac = dong.Thuong;
                            e.KhauTruKhac = dong.KhauTru;
                            e.GhiChu = NoiGhiChu(e.GhiChu, $"Chi {(request.NgayChi ?? now):dd/MM/yyyy}, {(request.HinhThuc == 2 ? "tiền mặt" : "chuyển khoản")}, {userName}"
                                + (string.IsNullOrWhiteSpace(request.GhiChu) ? "" : ", " + request.GhiChu.Trim())
                                + (request.GopKpiTangCa && request.GhiChu?.Contains(GHI_CHU_GOP) != true ? ", " + GHI_CHU_GOP : "")
                                + (soPhieu.Length == 0 ? "" : ", phiếu " + soPhieu));
                            break;
                        case "BOCHI":
                            e.TrangThaiDuyet = LUONG_DA_CHOT;
                            e.GhiChu = NoiGhiChu(e.GhiChu, $"Huỷ chi {now:dd/MM/yyyy}, {userName}");
                            break;
                    }
                    e.NgaySua = now;
                    e.NguoiSua = userName;
                    repo.Update(e);
                }
                _unitOfWork.Commit();

                if (thaoTac == "CHI")
                {
                    var nhanSuIds = ds.Select(x => x.NhanSuId).Distinct().ToList();
                    response.Data = _unitOfWork.GetRepository<V_TAIKHOAN_NHANSU>()
                        .GetAll(x => nhanSuIds.Contains(x.NhanSuId))
                        .Select(x => x.UserName).Distinct().ToList();
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        /* =========================================================
           KẾ TOÁN LƯƠNG – nối bảng lương với phiếu chi, sổ kế toán. Không cần thêm bảng:
             - Số phiếu là khoá nối: PL{yyyyMM}-{nn} chi lương, BH{yyyyMM} nộp bảo hiểm, CTV{yyyyMM} chi cộng tác viên.
             - Dòng lương ghi số phiếu ở cuối ghi chú. Phiếu chỉ ghi tổng tiền, không ghi lương từng người.
             - Bút toán trích lương, bảo hiểm tính lại mỗi lần xem nên luôn khớp bảng lương.
           ========================================================= */
        public static readonly System.Text.RegularExpressions.Regex MauPhieuLuong = new(@"^PL\d{6}-\d{2,}$");
        private static readonly System.Text.RegularExpressions.Regex MauPhieuTrongGhiChu = new(@"PL\d{6}-\d{2,}");

        private static string KyPhieu(int nam, int thang) => $"{nam:0000}{thang:00}";

        private static string? PhieuCuaDong(HR_BANGLUONG_THANG e)
        {
            if (e.TrangThaiDuyet != LUONG_DA_CHI) return null;
            var m = MauPhieuTrongGhiChu.Matches(GhiChuLanChi(e));
            return m.Count == 0 ? null : m[^1].Value;
        }

        // Phần ghi chú của lần chi sau cùng, bỏ những lần đã huỷ
        private static string GhiChuLanChi(HR_BANGLUONG_THANG e)
        {
            var ghiChu = e.GhiChu ?? string.Empty;
            var huy = ghiChu.LastIndexOf("Huỷ chi", StringComparison.Ordinal);
            return huy < 0 ? ghiChu : ghiChu[huy..];
        }

        private const string GHI_CHU_GOP = "gồm KPI dự án và tăng ca";

        private string SoPhieuLuongTiep(int nam, int thang)
        {
            var dau = "PL" + KyPhieu(nam, thang) + "-";
            // Tính cả phiếu đã huỷ để không dùng lại số
            var so = _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().GetAll(x => x.SoPhieu != null && x.SoPhieu.StartsWith(dau))
                .Select(x => x.SoPhieu).ToList()
                .Select(x => int.TryParse(x![dau.Length..], out var n) ? n : 0).DefaultIfEmpty(0).Max();
            return dau + (so + 1).ToString("00");
        }

        private List<T> DocTrang<T>(BaseResponse<GetListPagingResponse> kq, string ten)
        {
            if (kq.Error) throw new Exception($"Không đọc được {ten}: {kq.Message}");
            return (kq.Data?.Data as IEnumerable<T>)?.ToList() ?? new List<T>();
        }

        private Dictionary<Guid, decimal> KpiDuAnThang(int nam, int thang) =>
            DocTrang<ChiTamUngNhanSuModel>(GetListChiTamUng(new PostChiTamUngGetListRequest { Nam = nam, Thang = thang, LoaiNhanVienId = 1, PageIndex = 1, RowPerPage = 5000 }), "KPI dự án")
                .GroupBy(x => x.NhanSuId).ToDictionary(g => g.Key, g => g.Sum(x => x.SoTien));

        private Dictionary<Guid, decimal> TangCaDaDuyet(int nam, int thang) =>
            DocTrang<TangCaThangModel>(GetListTangCa(new PostTangCaGetListPagingRequest { Nam = nam, Thang = thang, PageIndex = 1, RowPerPage = 5000 }), "tăng ca")
                .Where(x => x.TrangThaiDuyet == 2).GroupBy(x => x.NhanSuId).ToDictionary(g => g.Key, g => g.Sum(x => x.TongThucLanh));

        private Dictionary<Guid, decimal> TienPhaiChi(int nam, int thang, HashSet<Guid> ids, bool gop, Func<ChiLuongModel, (decimal Thuong, decimal KhauTru)> dieuChinh)
        {
            var ds = GetListChiLuong(new PostPayrollGetListPagingRequest { Nam = nam, Thang = thang });
            if (ds.Error) throw new Exception(ds.Message);
            var kpi = gop ? KpiDuAnThang(nam, thang) : new Dictionary<Guid, decimal>();
            var tangCa = gop ? TangCaDaDuyet(nam, thang) : new Dictionary<Guid, decimal>();
            return ds.Data.Where(x => ids.Contains(x.Id)).ToDictionary(x => x.Id, x =>
            {
                var dc = dieuChinh(x);
                return Math.Round(x.ThucLinh + dc.Thuong - dc.KhauTru + kpi.GetValueOrDefault(x.NhanSuId) + tangCa.GetValueOrDefault(x.NhanSuId));
            });
        }

        // Tài khoản chi tiết trước, không có thì lấy tài khoản cấp trên: 6421 → 642
        private static DM_TAIKHOANKETOAN? TimTaiKhoan(List<DM_TAIKHOANKETOAN> ds, string ma)
        {
            for (var m = ma; m.Length >= 3; m = m[..^1])
            {
                var tk = ds.FirstOrDefault(x => x.MaTaiKhoan?.Trim() == m);
                if (tk != null) return tk;
            }
            return null;
        }

        private List<DM_TAIKHOANKETOAN> DanhMucTaiKhoan() =>
            _unitOfWork.GetRepository<DM_TAIKHOANKETOAN>().GetAll(x => !x.IsDeleted && x.IsActived).ToList();

        private void TaoPhieuChiLuong(string soPhieu, string noiDung, decimal tong, DateTime ngay, int hinhThuc, IEnumerable<(string No, decimal Tien, string DienGiai)> dinhKhoan, bool daDuyet, string userName)
        {
            var now = DateTime.Now;
            var taiKhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName && !x.IsDeleted);
            bool LaLuong(string? ten) => (ten ?? "").ToLower().Contains("lương");
            var hangMuc = _unitOfWork.GetRepository<DM_LOAICHIPHI>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenGoi }).ToList().FirstOrDefault(x => LaLuong(x.TenGoi));
            var phanLoai = _unitOfWork.GetRepository<DM_PHANLOAITHUCHI>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenGoi }).ToList().FirstOrDefault(x => LaLuong(x.TenGoi));
            // Dự án mặc định của các phiếu chung toàn công ty; chưa có thì để trống
            var duAnChung = new Guid("bb3f63b5-5c6f-4b3d-883c-13c8475cd589");
            var coDuAnChung = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => x.Id == duAnChung).Select(x => x.Id).Any();

            var phieu = new TAICHINH_QUANLYCHI
            {
                Id = Guid.NewGuid(), SoPhieu = soPhieu, NoiDungChi = noiDung, MoTaChiTiet = "Lập từ bảng lương", DuAnId = coDuAnChung ? duAnChung : Guid.Empty,
                LoaiPhieuChiId = 1, NguonChiId = 2, HangMucChiPhiId = hangMuc?.Id, PhanLoaiThuChiId = phanLoai?.Id,
                PhuongThucThanhToan = hinhThuc == 2 ? 2 : 1, TongTien = tong, TongTienTruocThue = (double)tong, TienThueVAT = 0, IsHoaDonVAT = false,
                NgayChungTu = ngay, NguoiDuyetId = taiKhoan?.Id, IsDuyet = daDuyet && taiKhoan != null,
                NgayTao = now, NguoiTao = userName, NgaySua = now, NguoiSua = userName, IsActived = true, IsDeleted = false
            };
            _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().Add(phieu);
            _unitOfWork.GetRepository<TAICHINH_QUANLYCHI_CHITIET>().Add(new TAICHINH_QUANLYCHI_CHITIET
            {
                Id = Guid.NewGuid(), PhieuChiId = phieu.Id, STT = 1, NoiDungChiPhi = noiDung, KhoiLuong = 1, DonGia = (double)tong, SoTien = tong, PhanTramThueVAT = 0, TienThueVAT = 0, ThanhTienSauThue = (double)tong,
                NgayTao = now, NguoiTao = userName, NgaySua = now, NguoiSua = userName, IsDeleted = false
            });

            var danhMuc = DanhMucTaiKhoan();
            var co = TimTaiKhoan(danhMuc, hinhThuc == 2 ? "1111" : "1121");
            var stt = 0;
            foreach (var (no, tien, dienGiai) in dinhKhoan.Where(x => x.Tien > 0))
            {
                var tkNo = TimTaiKhoan(danhMuc, no);
                if (tkNo == null || co == null) continue; // thiếu tài khoản: phiếu vẫn lập, sổ kế toán sẽ báo phiếu cần định khoản
                _unitOfWork.GetRepository<TAICHINH_QUANLYCHI_DINHKHOAN>().Add(new TAICHINH_QUANLYCHI_DINHKHOAN
                {
                    Id = Guid.NewGuid(), PhieuChiId = phieu.Id, STT = ++stt, TaiKhoanNoId = tkNo.Id, TaiKhoanCoId = co.Id, SoTien = (double)tien, DienGiai = dienGiai,
                    NgayTao = now, NguoiTao = userName, NgaySua = now, NguoiSua = userName, IsDeleted = false
                });
            }
        }

        // Huỷ chi: phiếu là một chứng từ nên phải huỷ đủ người trên phiếu, không sửa số tiền của phiếu đã lập
        private void HuyPhieuChiLuong(List<HR_BANGLUONG_THANG> ds, int nam, int thang, string userName, DateTime now)
        {
            var chon = ds.Select(x => x.Id).ToHashSet();
            var tatCa = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>()
                .GetAll(x => !x.IsDeleted && x.Nam == nam && x.Thang == thang && x.TrangThaiDuyet == LUONG_DA_CHI).ToList();
            foreach (var so in ds.Select(PhieuCuaDong).Where(x => x != null).Distinct().ToList())
            {
                var cungPhieu = tatCa.Where(x => PhieuCuaDong(x) == so).ToList();
                if (cungPhieu.Any(x => !chon.Contains(x.Id)))
                    throw new Exception($"Phiếu chi {so} gồm {cungPhieu.Count} người. Muốn huỷ phải chọn đủ {cungPhieu.Count} người của phiếu này.");
                foreach (var phieu in _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().GetAll(x => !x.IsDeleted && x.SoPhieu == so).ToList())
                {
                    phieu.IsDeleted = true;
                    phieu.NgayXoa = now;
                    phieu.NguoiXoa = userName;
                    _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().Update(phieu);
                }
            }
        }

        // Chi phí kế hoạch lấy từ bảng lương mới nhất đã tính (tháng này, chưa có thì lùi tối đa hai tháng)
        public BaseResponse<TongQuanNhanSuModel> TongQuanNhanSu(bool xemLuong)
        {
            var response = new BaseResponse<TongQuanNhanSuModel>();
            try
            {
                var kq = new TongQuanNhanSuModel
                {
                    ThieuBaoHiem = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().GetAll(x => !x.IsDeleted && x.IsActived && x.LoaiNhanVienId == 1 && (x.MaSoBHXH == null || x.MaSoBHXH == ""))
                        .Select(x => x.Id).ToList()
                };
                for (var i = 0; xemLuong && i < 3; i++)
                {
                    var ky = DateTime.Today.AddMonths(-i);
                    var ds = GetListChiLuong(new PostPayrollGetListPagingRequest { Nam = ky.Year, Thang = ky.Month });
                    if (ds.Error) throw new Exception(ds.Message);
                    if (ds.Data.Count == 0) continue;
                    var kpi = KpiDuAnThang(ky.Year, ky.Month);
                    var baoHiem = DocTrang<BaoHiemTrichNopModel>(GetBaoHiemTrichNop(new PostPayrollGetListPagingRequest { Nam = ky.Year, Thang = ky.Month, PageIndex = 1, RowPerPage = 5000 }), "bảo hiểm")
                        .Where(x => x.NhanSuId.HasValue).GroupBy(x => x.NhanSuId!.Value).ToDictionary(g => g.Key, g => g.Sum(x => x.BHXH_DV + x.BHYT_DV + x.BHTN_DV));
                    kq.Ky = $"{ky.Month:00}/{ky.Year}";
                    kq.ChiPhi = ds.Data.GroupBy(x => x.NhanSuId).Select(g =>
                    {
                        var thuong = g.Sum(x => x.Thuong) + kpi.GetValueOrDefault(g.Key);
                        return new ChiPhiKeHoachNhanSuModel { NhanSuId = g.Key, Thuong = thuong, TongChiPhi = g.Sum(x => x.ThucLinh + x.TruBaoHiem) + baoHiem.GetValueOrDefault(g.Key) + thuong };
                    }).ToList();
                    break;
                }
                response.Data = kq;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<KeToanLuongModel> KeToanLuong(int nam, int thang)
        {
            var response = new BaseResponse<KeToanLuongModel>();
            try
            {
                if (thang is < 1 or > 12) throw new Exception("Tháng phải từ 1 đến 12.");
                var kq = new KeToanLuongModel { Nam = nam, Thang = thang };
                var ky = KyPhieu(nam, thang);
                void Nhac(string mucDo, string noiDung, string? lap = null) => kq.KiemTra.Add(new KiemTraLuongModel { MucDo = mucDo, NoiDung = noiDung, Lap = lap });

                var ds = GetListChiLuong(new PostPayrollGetListPagingRequest { Nam = nam, Thang = thang });
                if (ds.Error) throw new Exception(ds.Message);
                var dong = ds.Data;
                var kpi = KpiDuAnThang(nam, thang);
                var tangCa = TangCaDaDuyet(nam, thang);
                var baoHiem = DocTrang<BaoHiemTrichNopModel>(GetBaoHiemTrichNop(new PostPayrollGetListPagingRequest { Nam = nam, Thang = thang, PageIndex = 1, RowPerPage = 5000 }), "bảo hiểm");
                kq.CongTacVien = DocTrang<ChiTamUngNhanSuModel>(GetListChiTamUng(new PostChiTamUngGetListRequest { Nam = nam, Thang = thang, LoaiNhanVienId = 2, PageIndex = 1, RowPerPage = 5000 }), "cộng tác viên").Sum(x => x.SoTien);
                var bangLuong = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>().GetAll(x => !x.IsDeleted && x.Nam == nam && x.Thang == thang).ToList()
                    .GroupBy(x => x.Id).ToDictionary(g => g.Key, g => g.First());
                var dauPL = "PL" + ky + "-"; var soBH = "BH" + ky; var soCTV = "CTV" + ky;
                var phieu = _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().GetAll(x => !x.IsDeleted && x.SoPhieu != null && (x.SoPhieu.StartsWith(dauPL) || x.SoPhieu == soBH || x.SoPhieu == soCTV))
                    .Select(x => new { x.Id, x.SoPhieu, x.NoiDungChi, x.NgayChungTu, x.NgayTao, x.TongTien, x.IsDuyet }).ToList();

                // Lương trả kèm KPI, tăng ca hay không tuỳ lần chi; dòng chưa chi tính theo mặc định là có kèm
                bool CoGop(ChiLuongModel x) => x.TrangThaiDuyet != LUONG_DA_CHI || (bangLuong.TryGetValue(x.Id, out var e) && GhiChuLanChi(e).Contains(GHI_CHU_GOP));
                decimal Them(ChiLuongModel x) => CoGop(x) ? kpi.GetValueOrDefault(x.NhanSuId) + tangCa.GetValueOrDefault(x.NhanSuId) : 0;
                decimal PhaiChi(ChiLuongModel x) => x.ThucLinh + x.Thuong - x.KhauTru + Them(x);

                kq.SoNguoi = dong.Count;
                kq.SoDaChot = dong.Count(x => x.TrangThaiDuyet >= LUONG_DA_CHOT);
                kq.SoDaChi = dong.Count(x => x.TrangThaiDuyet == LUONG_DA_CHI);
                kq.BaoHiemNguoiLaoDong = dong.Sum(x => x.TruBaoHiem);
                // Thực lĩnh = lương − bảo hiểm người lao động + phụ cấp, nên cộng ngược bảo hiểm là quỹ lương
                kq.QuyLuong = dong.Sum(x => x.ThucLinh) + kq.BaoHiemNguoiLaoDong;
                kq.KpiTangCaThuong = dong.Sum(x => x.Thuong + Them(x));
                kq.KhauTru = dong.Sum(x => x.KhauTru);
                kq.PhaiTra = dong.Sum(PhaiChi);

                decimal xhDv = baoHiem.Sum(x => x.BHXH_DV), ytDv = baoHiem.Sum(x => x.BHYT_DV), tnDv = baoHiem.Sum(x => x.BHTN_DV);
                decimal xhNld = baoHiem.Sum(x => x.BHXH_NLD), ytNld = baoHiem.Sum(x => x.BHYT_NLD), tnNld = baoHiem.Sum(x => x.BHTN_NLD);
                var ngayKy = new DateOnly(nam, thang, 1);
                var cauHinh = _unitOfWork.GetRepository<HR_CAUHINH_BAOHIEM>().GetAll(x => !x.IsDeleted).ToList()
                    .Where(x => x.TuNgay <= ngayKy && (x.DenNgay == null || x.DenNgay >= ngayKy)).OrderByDescending(x => x.TuNgay).FirstOrDefault();
                var kpcd = cauHinh?.TyLeBhxhDv > 0 && cauHinh.TyLeKpcdDv > 0 ? Math.Round(xhDv / cauHinh.TyLeBhxhDv * cauHinh.TyLeKpcdDv.Value) : 0;
                kq.BaoHiemCongTy = xhDv + ytDv + tnDv + kpcd;

                // Số trừ trên bảng lương là số thật, bảng trích nộp chỉ để chia ba loại bảo hiểm
                var tongNld = xhNld + ytNld + tnNld;
                var truYt = tongNld > 0 ? Math.Round(kq.BaoHiemNguoiLaoDong * ytNld / tongNld) : 0;
                var truTn = tongNld > 0 ? Math.Round(kq.BaoHiemNguoiLaoDong * tnNld / tongNld) : 0;
                var truXh = kq.BaoHiemNguoiLaoDong - truYt - truTn;

                kq.DaTra = phieu.Where(x => x.SoPhieu!.StartsWith(dauPL)).Sum(x => x.TongTien ?? 0);
                kq.DaNopBaoHiem = phieu.Where(x => x.SoPhieu == soBH).Sum(x => x.TongTien ?? 0);
                kq.DaChiCongTacVien = phieu.Where(x => x.SoPhieu == soCTV).Sum(x => x.TongTien ?? 0);
                kq.CoPhieuLuong = phieu.Any(x => x.SoPhieu!.StartsWith(dauPL));
                var chuaCoPhieu = dong.Where(x => x.TrangThaiDuyet == LUONG_DA_CHI && (!bangLuong.TryGetValue(x.Id, out var e) || PhieuCuaDong(e) == null)).ToList();
                kq.SoDaChiChuaCoPhieu = chuaCoPhieu.Count;
                kq.Phieu = phieu.Select(x => new PhieuLuongModel
                {
                    Id = x.Id, SoPhieu = x.SoPhieu!, NoiDung = x.NoiDungChi ?? "", Ngay = x.NgayChungTu ?? x.NgayTao, SoTien = x.TongTien ?? 0, DaDuyet = x.IsDuyet == true,
                    SoNguoi = bangLuong.Values.Count(e => PhieuCuaDong(e) == x.SoPhieu)
                }).OrderBy(x => x.Ngay).ThenBy(x => x.SoPhieu).ToList();

                // ----- Bút toán
                kq.TyLeDuAn = TyLeGioDuAn(nam, thang);
                var danhMuc = DanhMucTaiKhoan();
                var thieu = new HashSet<string>();
                (string Ma, string Ten) Tk(string ma)
                {
                    var tk = TimTaiKhoan(danhMuc, ma);
                    if (tk == null) thieu.Add(ma);
                    return tk == null ? (ma, "Chưa có trong danh mục") : (tk.MaTaiKhoan.Trim(), tk.TenTaiKhoan);
                }
                void Ghi(string dienGiai, string no, string co, decimal tien)
                {
                    if (tien <= 0) return;
                    var n = Tk(no); var c = Tk(co);
                    kq.ButToan.Add(new ButToanLuongModel { DienGiai = dienGiai, No = n.Ma, TenNo = n.Ten, Co = c.Ma, TenCo = c.Ten, SoTien = tien });
                }
                void GhiChiPhi(string dienGiai, string co, decimal tien)
                {
                    var duAn = Math.Round(tien * kq.TyLeDuAn / 100);
                    Ghi(dienGiai + " – người làm dự án", "622", co, duAn);
                    Ghi(dienGiai + " – quản lý", "6421", co, tien - duAn);
                }
                GhiChiPhi("Lương và phụ cấp", "334", kq.QuyLuong);
                GhiChiPhi("KPI dự án, tăng ca, thưởng", "334", kq.KpiTangCaThuong);
                Ghi("Thù lao cộng tác viên", "622", "334", kq.CongTacVien);
                GhiChiPhi("BHXH công ty đóng", "3383", xhDv);
                GhiChiPhi("BHYT công ty đóng", "3384", ytDv);
                GhiChiPhi("BHTN công ty đóng", "3386", tnDv);
                GhiChiPhi("Kinh phí công đoàn", "3382", kpcd);
                Ghi("Trừ BHXH vào lương", "334", "3383", truXh);
                Ghi("Trừ BHYT vào lương", "334", "3384", truYt);
                Ghi("Trừ BHTN vào lương", "334", "3386", truTn);
                Ghi("Khấu trừ, trừ tạm ứng", "334", "141", kq.KhauTru);
                var phieuIds = phieu.Select(x => x.Id).ToList();
                var theoId = danhMuc.ToDictionary(x => x.Id);
                foreach (var x in _unitOfWork.GetRepository<TAICHINH_QUANLYCHI_DINHKHOAN>().GetAll(x => !x.IsDeleted && phieuIds.Contains(x.PhieuChiId)).ToList())
                {
                    theoId.TryGetValue(x.TaiKhoanNoId, out var n); theoId.TryGetValue(x.TaiKhoanCoId, out var c);
                    kq.ButToan.Add(new ButToanLuongModel
                    {
                        DienGiai = $"{x.DienGiai} ({phieu.First(p => p.Id == x.PhieuChiId).SoPhieu})", No = n?.MaTaiKhoan ?? "?", TenNo = n?.TenTaiKhoan ?? "", Co = c?.MaTaiKhoan ?? "?", TenCo = c?.TenTaiKhoan ?? "",
                        SoTien = (decimal)x.SoTien, TuPhieuChi = true
                    });
                }

                // ----- Đối chiếu
                if (kq.SoNguoi == 0) Nhac("warn", "Chưa có bảng lương tháng này.");
                if (kq.SoNguoi > kq.SoDaChot) Nhac("warn", $"{kq.SoNguoi - kq.SoDaChot} người chưa chốt, số liệu còn thay đổi.");
                if (kq.SoDaChot > kq.SoDaChi) Nhac("warn", $"{kq.SoDaChot - kq.SoDaChi} người đã chốt nhưng chưa chi.");
                if (chuaCoPhieu.Count > 0) Nhac("bad", $"{chuaCoPhieu.Count} người đã chi {chuaCoPhieu.Sum(PhaiChi):N0} đ nhưng chưa có phiếu chi, sổ thu chi đang thiếu khoản này.", "LUONG");
                var coPhieu = dong.Where(x => x.TrangThaiDuyet == LUONG_DA_CHI).Except(chuaCoPhieu).Sum(PhaiChi);
                if (Math.Abs(coPhieu - kq.DaTra) > Math.Max(1, kq.SoDaChi)) Nhac("bad", $"Phiếu chi lương {kq.DaTra:N0} đ, bảng lương của người đã chi {coPhieu:N0} đ, lệch {Math.Abs(coPhieu - kq.DaTra):N0} đ.");
                var choDuyet = kq.Phieu.Count(x => !x.DaDuyet);
                if (choDuyet > 0) Nhac("warn", $"{choDuyet} phiếu lương, bảo hiểm đang chờ duyệt nên chưa vào sổ kế toán.");
                if (tongNld > 0 && Math.Abs(tongNld - kq.BaoHiemNguoiLaoDong) > Math.Max(1, kq.SoNguoi)) Nhac("bad", $"Bảo hiểm trừ trên bảng lương {kq.BaoHiemNguoiLaoDong:N0} đ, bảng trích nộp {tongNld:N0} đ, lệch {Math.Abs(tongNld - kq.BaoHiemNguoiLaoDong):N0} đ.");
                if (tongNld == 0 && kq.BaoHiemNguoiLaoDong > 0) Nhac("bad", "Bảng lương có trừ bảo hiểm nhưng chưa có bảng trích nộp bảo hiểm.");
                if (kq.SoDaChot > 0 && kq.PhaiNopBaoHiem > 0)
                {
                    if (!phieu.Any(x => x.SoPhieu == soBH)) Nhac("warn", $"Chưa lập phiếu nộp bảo hiểm {kq.PhaiNopBaoHiem:N0} đ.", "BH");
                    else if (Math.Abs(kq.DaNopBaoHiem - kq.PhaiNopBaoHiem) > Math.Max(1, kq.SoNguoi)) Nhac("bad", $"Phiếu nộp bảo hiểm {kq.DaNopBaoHiem:N0} đ, phải nộp {kq.PhaiNopBaoHiem:N0} đ.");
                }
                if (kq.CongTacVien > 0)
                {
                    if (!phieu.Any(x => x.SoPhieu == soCTV)) Nhac("warn", $"Chưa lập phiếu chi cộng tác viên {kq.CongTacVien:N0} đ.", "CTV");
                    else if (Math.Abs(kq.DaChiCongTacVien - kq.CongTacVien) > 1) Nhac("bad", $"Phiếu chi cộng tác viên {kq.DaChiCongTacVien:N0} đ, danh sách {kq.CongTacVien:N0} đ.");
                }
                if (thieu.Count > 0) Nhac("bad", "Danh mục tài khoản kế toán thiếu: " + string.Join(", ", thieu.OrderBy(x => x)) + ".");
                if (kq.SoNguoi > 0 && kq.KiemTra.Count == 0) Nhac("ok", "Bảng lương, phiếu chi và bảo hiểm đã khớp.");
                response.Data = kq;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Phần giờ công ghi cho dự án trên tổng giờ công chuẩn của tháng, không quá 100%
        private decimal TyLeGioDuAn(int nam, int thang)
        {
            var tu = new DateTime(nam, thang, 1); var den = tu.AddMonths(1);
            var gio = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>()
                .GetAll(x => x.IsDeleted != true && x.NgayHoanThanh >= tu && x.NgayHoanThanh < den).Select(x => x.SoGioCong ?? 0).ToList().Sum();
            var chuan = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>().GetAll(x => !x.IsDeleted && x.Nam == nam && x.Thang == thang)
                .Select(x => new { x.SoNgayCongThucTe, x.SoNgayCongChuan }).ToList()
                .Sum(x => (x.SoNgayCongThucTe > 0 ? x.SoNgayCongThucTe : x.SoNgayCongChuan) * 8);
            if (gio <= 0) return 0;
            return chuan <= 0 ? 100 : Math.Min(100, Math.Round((decimal)gio / chuan * 100, 1));
        }

        /* =========================================================
           ĐÁNH GIÁ HIỆU SUẤT THÁNG – từ chấm công, giờ công, công việc, lỗi và đơn nghỉ đang có
             Chuyên cần 25 · Giờ công 25 · Đúng hạn 30 · Chất lượng 20.
             Tiêu chí không có dữ liệu thì bỏ và chia lại trọng số; cần ít nhất hai tiêu chí mới xếp hạng.
           ========================================================= */
        private const double TS_CHUYENCAN = 25, TS_GIOCONG = 25, TS_DUNGHAN = 30, TS_CHATLUONG = 20;

        public BaseResponse<List<DanhGiaHieuSuatModel>> DanhGiaHieuSuat(int nam, int thang, bool xemBangLuong, Guid? chiNguoiQuanLy = null)
        {
            var response = new BaseResponse<List<DanhGiaHieuSuatModel>>();
            try
            {
                if (thang is < 1 or > 12) throw new Exception("Tháng phải từ 1 đến 12.");
                var tu = new DateTime(nam, thang, 1);
                if (tu > DateTime.Today) throw new Exception("Tháng này chưa tới.");
                var ds = ChamDiem(tu);
                var truoc = ChamDiem(tu.AddMonths(-1)).Where(x => x.TaiKhoanId.HasValue).ToDictionary(x => x.TaiKhoanId!.Value, x => x.Diem);
                foreach (var x in ds) if (x.TaiKhoanId.HasValue) x.DiemTruoc = truoc.GetValueOrDefault(x.TaiKhoanId.Value);

                if (chiNguoiQuanLy.HasValue)
                {
                    var duoc = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => !x.IsDeleted && (x.Id == chiNguoiQuanLy || x.NguoiQuanLyId == chiNguoiQuanLy))
                        .Select(x => x.Id).ToList().ToHashSet();
                    ds = ds.Where(x => x.TaiKhoanId.HasValue && duoc.Contains(x.TaiKhoanId.Value)).ToList();
                }
                else if (xemBangLuong)
                {
                    var luong = GetListChiLuong(new PostPayrollGetListPagingRequest { Nam = nam, Thang = thang });
                    if (luong.Error) throw new Exception(luong.Message);
                    var theoTk = luong.Data.Where(x => x.TaiKhoanId.HasValue).GroupBy(x => x.TaiKhoanId!.Value).ToDictionary(g => g.Key, g => g.First());
                    foreach (var x in ds.Where(x => x.TaiKhoanId.HasValue && theoTk.ContainsKey(x.TaiKhoanId.Value)))
                    {
                        x.NhanSuId = theoTk[x.TaiKhoanId!.Value].NhanSuId;
                        x.NgayBangLuong = (double)theoTk[x.TaiKhoanId!.Value].NgayLamViec;
                        if (Math.Abs(x.LechCong!.Value) >= 1) x.CanXuLy.Add($"Bảng lương {x.NgayBangLuong:0.#} ngày, chấm công và phép {x.NgayCong + x.NgayPhep:0.#} ngày");
                    }
                }
                response.Data = ds.OrderByDescending(x => x.Diem.HasValue).ThenByDescending(x => x.Diem).ThenBy(x => x.HoTen, StringComparer.CurrentCulture).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        private List<DanhGiaHieuSuatModel> ChamDiem(DateTime tu)
        {
            var den = tu.AddMonths(1);
            // Tháng đang chạy: chỉ chấm đến hôm nay, ngày và giờ chuẩn tính theo phần đã qua
            var homNay = DateTime.Today;
            var dangChay = homNay >= tu && homNay < den;
            var moc = dangChay ? homNay.AddDays(1) : den;
            int NgayLam(DateTime a, DateTime b) { var n = 0; for (var d = a; d < b; d = d.AddDays(1)) if (d.DayOfWeek is not (DayOfWeek.Saturday or DayOfWeek.Sunday)) n++; return n; }
            var phanDaQua = dangChay ? (double)NgayLam(tu, moc) / Math.Max(1, NgayLam(tu, den)) : 1;

            var cong = DocTrang<MODELThongKeSoGioCong>(ThongKeSoGioCongNhanVien(new MODELS.THONGKE.THONGKESOGIOCONG.Requests.GetListThongKeSoGioCongRequest { TuNgay = tu, DenNgay = den.AddDays(-1), PageIndex = 1, RowPerPage = 5000 }), "giờ công")
                .Where(x => x.TaiKhoanId.HasValue).GroupBy(x => x.TaiKhoanId!.Value).Select(g => g.First()).ToList();
            var xong = (int)TrangThaiCongViec.HOANTHANH;
            var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>()
                .GetAll(x => !x.IsDeleted && x.NguoiThucHienId != null && ((x.DuKienDenNgay >= tu && x.DuKienDenNgay < moc) || (x.NgayHoanThanh >= tu && x.NgayHoanThanh < moc) || x.TrangThaiId != xong))
                .Select(x => new { x.Id, Nguoi = x.NguoiThucHienId!.Value, x.TrangThaiId, x.DuKienDenNgay, x.NgayHoanThanh }).ToList().ToLookup(x => x.Nguoi);
            var viecXong = viec.SelectMany(x => x).Where(x => x.TrangThaiId == xong && x.NgayHoanThanh >= tu && x.NgayHoanThanh < moc).Select(x => x.Id).ToHashSet();
            var viecLoi = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LOI>().GetAll(x => !x.IsDeleted && x.IsCoLoi && x.NgayTao < moc).Select(x => x.CongViecId).Distinct().ToList().Where(viecXong.Contains).ToHashSet();
            var ca = _unitOfWork.GetRepository<DM_CALAMVIEC>().GetAll().Select(x => new { x.Id, x.ThoiGianBatDau }).ToList().ToDictionary(x => x.Id, x => x.ThoiGianBatDau);
            var chamCong = _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONG>().GetAll(x => !x.IsDeleted && x.NgayThang >= tu && x.NgayThang < moc)
                .Select(x => new { x.NhanVienId, x.NgayThang, x.CaLamViecId, x.GioVao, x.GioRa }).ToList().ToLookup(x => x.NhanVienId);
            var donNghi = _unitOfWork.GetRepository<NS_NGHIPHEP>().GetAll(x => !x.IsDeleted && x.TrangThaiDuyetId == 1 && x.TuNgay < den && x.DenNgay >= tu).Select(x => x.UserId).ToList()
                .Concat(_unitOfWork.GetRepository<NS_LAMVIECTAINHA>().GetAll(x => !x.IsDeleted && x.TrangThaiDuyetId == 1 && x.ThoiGian >= tu && x.ThoiGian < den).Select(x => x.UserId).ToList())
                .GroupBy(x => x).ToDictionary(g => g.Key, g => g.Count());

            static double Tran(double v) => Math.Round(Math.Max(0, Math.Min(100, v)), 1);
            return cong.Select(x =>
            {
                var id = x.TaiKhoanId!.Value;
                var cua = viec[id].ToList();
                var m = new DanhGiaHieuSuatModel
                {
                    TaiKhoanId = id, HoTen = x.HoTen ?? "", PhongBan = x.TenPhongBan ?? "",
                    NgayCong = x.SoNgayChamCong, NgayChuan = Math.Round((x.TongSoNgayCongTieuChuan ?? 0) * phanDaQua, 1), NgayPhep = Math.Round(x.TongNgayHuongLuong ?? 0, 1), SoGio = Math.Round(x.SoGioCong ?? 0, 1),
                    ViecXong = cua.Count(v => viecXong.Contains(v.Id)), ViecLoi = cua.Count(v => viecLoi.Contains(v.Id)),
                    ViecDangLam = cua.Count(v => v.TrangThaiId != xong), DonChoDuyet = donNghi.GetValueOrDefault(id)
                };
                // Đúng hạn: việc đến hạn trong tháng, xong trước hạn mới tính; việc chưa tới hạn chưa xét
                var denHan = cua.Where(v => v.DuKienDenNgay >= tu && v.DuKienDenNgay < moc && (v.TrangThaiId == xong || v.DuKienDenNgay.Value.Date < homNay)).ToList();
                var dungHan = denHan.Count(v => v.TrangThaiId == xong && v.NgayHoanThanh.HasValue && v.NgayHoanThanh.Value.Date <= v.DuKienDenNgay!.Value.Date);
                m.ViecTre = denHan.Count - dungHan;
                var quet = chamCong[id].ToList();
                m.SoLanTre = quet.Count(c => c.GioVao.HasValue && ca.TryGetValue(c.CaLamViecId, out var batDau) && batDau.HasValue && TimeOnly.FromDateTime(c.GioVao.Value) > batDau.Value.AddMinutes(5));
                m.ThieuGioRa = quet.Count(c => c.GioVao.HasValue && !c.GioRa.HasValue && c.NgayThang.Date < homNay);

                var coCham = x.SoNgayChamCong > 0 || quet.Count > 0 || (x.TongNgayHuongLuong ?? 0) > 0;
                if (coCham && m.NgayChuan > 0) m.ChuyenCan = Tran((m.NgayCong + m.NgayPhep) / m.NgayChuan * 100 - m.SoLanTre * 2);
                var gioChuan = (x.TongSoGioCongTieuChuan ?? 0) * phanDaQua;
                if (gioChuan > 0 && (m.SoGio > 0 || (x.TongGioHuongLuong ?? 0) > 0)) m.GioCong = Tran((m.SoGio + (x.TongGioHuongLuong ?? 0)) / gioChuan * 100);
                if (denHan.Count > 0) m.DungHan = Tran(dungHan * 100.0 / denHan.Count);
                if (m.ViecXong > 0) m.ChatLuong = Tran((m.ViecXong - m.ViecLoi) * 100.0 / m.ViecXong);

                var tc = new[] { (m.ChuyenCan, TS_CHUYENCAN), (m.GioCong, TS_GIOCONG), (m.DungHan, TS_DUNGHAN), (m.ChatLuong, TS_CHATLUONG) }.Where(t => t.Item1.HasValue).ToList();
                if (tc.Count >= 2)
                {
                    m.Diem = Math.Round(tc.Sum(t => t.Item1!.Value * t.Item2) / tc.Sum(t => t.Item2), 1);
                    m.Hang = m.Diem >= 90 ? "A" : m.Diem >= 75 ? "B" : m.Diem >= 60 ? "C" : "D";
                }
                if (m.ChuyenCan >= 98 && m.SoLanTre == 0) m.NhanXet.Add("Chuyên cần tốt");
                if (m.DungHan >= 95 && denHan.Count >= 5) m.NhanXet.Add($"Đúng hạn {dungHan}/{denHan.Count} việc");
                if (m.ChatLuong >= 95 && m.ViecXong >= 5) m.NhanXet.Add("Ít lỗi");
                if (m.SoLanTre >= 3) m.NhanXet.Add($"Đi trễ {m.SoLanTre} lần");
                if (m.ViecTre >= 3) m.NhanXet.Add($"{m.ViecTre} việc trễ hạn");
                if (m.ChatLuong < 70) m.NhanXet.Add($"{m.ViecLoi}/{m.ViecXong} việc có lỗi");
                if (m.GioCong < 70) m.NhanXet.Add("Giờ công thấp");
                if (m.Diem == null) m.NhanXet.Add("Chưa đủ dữ liệu để xếp hạng");
                if (m.ThieuGioRa > 0) m.CanXuLy.Add($"{m.ThieuGioRa} ngày thiếu giờ ra");
                if (m.DonChoDuyet > 0) m.CanXuLy.Add($"{m.DonChoDuyet} đơn nghỉ, làm ở nhà chưa duyệt");
                return m;
            }).ToList();
        }

        public BaseResponse<string> LapPhieuLuong(LapPhieuLuongRequest request, bool duocDuyetChi = false)
        {
            var response = new BaseResponse<string>();
            try
            {
                var loai = (request.Loai ?? "").Trim().ToUpperInvariant();
                if (request.NgayChi.HasValue && request.NgayChi.Value.Date > DateTime.Today)
                    throw new Exception("Ngày chi không được sau hôm nay.");
                var kt = KeToanLuong(request.Nam, request.Thang);
                if (kt.Error) throw new Exception(kt.Message);
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";
                var ngay = request.NgayChi ?? DateTime.Now;
                var ky = KyPhieu(request.Nam, request.Thang);
                string so;

                if (loai == "LUONG")
                {
                    var repo = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>();
                    var ds = repo.GetAll(x => !x.IsDeleted && x.Nam == request.Nam && x.Thang == request.Thang && x.TrangThaiDuyet == LUONG_DA_CHI).ToList()
                        .Where(x => PhieuCuaDong(x) == null).ToList();
                    if (ds.Count == 0) throw new Exception("Người đã chi đều đã có phiếu chi.");
                    var gop = ds.Where(x => GhiChuLanChi(x).Contains(GHI_CHU_GOP)).Select(x => x.Id).ToHashSet();
                    var tien = TienPhaiChi(request.Nam, request.Thang, ds.Where(x => gop.Contains(x.Id)).Select(x => x.Id).ToHashSet(), true, x => (x.Thuong, x.KhauTru)).Values.Sum()
                        + TienPhaiChi(request.Nam, request.Thang, ds.Where(x => !gop.Contains(x.Id)).Select(x => x.Id).ToHashSet(), false, x => (x.Thuong, x.KhauTru)).Values.Sum();
                    if (tien <= 0) throw new Exception("Tổng chi phải lớn hơn 0 thì mới lập được phiếu chi.");
                    so = SoPhieuLuongTiep(request.Nam, request.Thang);
                    TaoPhieuChiLuong(so, $"Chi lương tháng {request.Thang}/{request.Nam}, {ds.Count} người (lập bổ sung)", tien, ngay, request.HinhThuc, new[] { ("334", tien, "Trả lương người lao động") }, duocDuyetChi, userName);
                    foreach (var e in ds)
                    {
                        e.GhiChu = NoiGhiChu(e.GhiChu, "Lập bổ sung phiếu " + so);
                        e.NgaySua = DateTime.Now;
                        e.NguoiSua = userName;
                        repo.Update(e);
                    }
                }
                else if (loai is "BH" or "CTV")
                {
                    so = loai + ky;
                    if (_unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().GetAll(x => !x.IsDeleted && x.SoPhieu == so).Any())
                        throw new Exception($"Đã có phiếu {so}.");
                    if (loai == "BH")
                    {
                        if (kt.Data.SoDaChot < kt.Data.SoNguoi || kt.Data.SoNguoi == 0) throw new Exception("Hãy chốt lương cho tất cả rồi mới lập phiếu nộp bảo hiểm.");
                        if (kt.Data.PhaiNopBaoHiem <= 0) throw new Exception("Tháng này không có bảo hiểm phải nộp.");
                        var dk = kt.Data.ButToan.Where(x => !x.TuPhieuChi && x.Co.StartsWith("338")).GroupBy(x => x.Co).Select(g => (g.Key, g.Sum(x => x.SoTien), "Nộp " + g.First().TenCo)).ToList();
                        TaoPhieuChiLuong(so, $"Nộp bảo hiểm, kinh phí công đoàn tháng {request.Thang}/{request.Nam}", kt.Data.PhaiNopBaoHiem, ngay, request.HinhThuc, dk, duocDuyetChi, userName);
                    }
                    else
                    {
                        if (kt.Data.CongTacVien <= 0) throw new Exception("Tháng này không có thù lao cộng tác viên.");
                        TaoPhieuChiLuong(so, $"Chi thù lao cộng tác viên tháng {request.Thang}/{request.Nam}", kt.Data.CongTacVien, ngay, request.HinhThuc, new[] { ("334", kt.Data.CongTacVien, "Trả thù lao cộng tác viên") }, duocDuyetChi, userName);
                    }
                }
                else throw new Exception("Loại phiếu không hợp lệ.");

                _unitOfWork.Commit();
                response.Data = so;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Giữ phần mới nhất khi ghi chú quá dài
        private static string NoiGhiChu(string? cu, string moi)
        {
            var s = string.IsNullOrWhiteSpace(cu) ? moi : cu.Trim() + "; " + moi;
            return s.Length <= 450 ? s : s[^450..];
        }

        public BaseResponse<StoreResultModel> PayrollApprove(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var entity = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                if (entity == null)
                {
                    response.Error = true;
                    response.Message = "Không tìm thấy bảng lương.";
                    return response;
                }

                if (entity.TrangThaiDuyet >= 3)
                    throw new Exception("Bảng lương này đã chi, không chốt lại được.");

                entity.TrangThaiDuyet = 2;
                entity.NgayChotLuong = DateTime.Now;
                entity.NguoiChotLuong = userName;
                entity.NgaySua = DateTime.Now;
                entity.NguoiSua = userName;

                _unitOfWork.GetRepository<HR_BANGLUONG_THANG>().Update(entity);
                _unitOfWork.Commit();

                response.Data = new StoreResultModel { Success = true, Message = "Đã chốt bảng lương.", Id = entity.Id };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        #endregion


        #region Ngay lam viec
        public BaseResponse<GetListPagingResponse> GetListThangCong(PostThangCongGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
                new SqlParameter("@iNam", (object?)request.Nam ?? DBNull.Value),
                new SqlParameter("@iThang", (object?)request.Thang ?? DBNull.Value),
                new SqlParameter("@iChinhSachNgayCongId", (object?)request.ChinhSachNgayCongId ?? DBNull.Value),
                new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                totalRow
            };

                var result = _unitOfWork
                    .GetRepository<ThangCongModel>()
                    .ExcuteStoredProcedure("sp_HR_ThangCong_GetListPaging", parameters)
                    .ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(totalRow.Value);

                response.Data = resposeData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<List<ThangCongDetailModel>> GetDetailThangCong(PostThangCongDetailRequest request)
        {
            var response = new BaseResponse<List<ThangCongDetailModel>>();

            try
            {
                var parameters = new[]
                {
                new SqlParameter("@Nam", request.Nam),
                new SqlParameter("@Thang", request.Thang),
                new SqlParameter("@ChinhSachNgayCongId", request.ChinhSachNgayCongId)
            };

                var result = _unitOfWork
                    .GetRepository<ThangCongDetailModel>()
                    .ExcuteStoredProcedure("sp_HR_ThangCong_GetDetail", parameters)
                    .ToList();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> GenerateThangCong(PostGenerateThangCongRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
                new SqlParameter("@TuNam", request.TuNam),
                new SqlParameter("@DenNam", request.DenNam),
                new SqlParameter("@ChinhSachNgayCongId", (object?)request.ChinhSachNgayCongId ?? DBNull.Value),
                new SqlParameter("@NguoiThucHien", userName)
            };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_GenerateThangCong", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message ?? "Sinh tháng công thành công.";
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> LockThangCong(PostLockThangCongRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
                new SqlParameter("@Id", request.Id),
                new SqlParameter("@IsKhoa", request.IsKhoa),
                new SqlParameter("@NguoiThucHien", userName)
            };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_ThangCong_Lock", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<List<MODELCombobox>> GetChinhSachNgayCongCombobox()
        {
            var response = new BaseResponse<List<MODELCombobox>>();

            try
            {
                var result = _unitOfWork
                    .GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_HR_ChinhSachNgayCong_GetCombobox")
                    .ToList();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<GetListPagingResponse> GetListNgayNghiLe(PostNgayNghiLeGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
                new SqlParameter("@iNam", (object?)request.Nam ?? DBNull.Value),
                new SqlParameter("@iLoaiNgay", (object?)request.LoaiNgay ?? DBNull.Value),
                new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                totalRow
            };

                var result = _unitOfWork
                    .GetRepository<NgayNghiLeModel>()
                    .ExcuteStoredProcedure("sp_HR_NgayNghiLe_GetListPaging", parameters)
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(totalRow.Value);

                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> SaveNgayNghiLe(PostNgayNghiLeRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
                new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
                new SqlParameter("@Ngay", request.Ngay),
                new SqlParameter("@TenNgay", (object?)request.TenNgay ?? DBNull.Value),
                new SqlParameter("@LoaiNgay", request.LoaiNgay),
                new SqlParameter("@GhiChu", (object?)request.GhiChu ?? DBNull.Value),
                new SqlParameter("@NguoiThucHien", userName)
            };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_NgayNghiLe_Save", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> DeleteNgayNghiLe(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
                new SqlParameter("@Id", request.Id),
                new SqlParameter("@NguoiThucHien", userName)
            };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_NgayNghiLe_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<NgayNghiLeModel> GetNgayNghiLeById(GetByIdRequest request)
        {
            var response = new BaseResponse<NgayNghiLeModel>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                var result = _unitOfWork
                    .GetRepository<NgayNghiLeModel>()
                    .ExcuteStoredProcedure("sp_HR_NgayNghiLe_GetById", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new NgayNghiLeModel();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion


        #region Tinh so ngay cong của nhân sự
        /*
         fn_GetTongNgayTrongThang
- Chức năng: Lấy tổng số ngày tự nhiên của một tháng theo năm/tháng truyền vào.
- Kết quả: Trả về 28, 29, 30 hoặc 31 ngày.
- Mục đích: Làm căn cứ lưu vào cột SoNgayLamViecQuyDinh để biết tháng đó có bao nhiêu ngày theo lịch.

fn_HR_GetSoNgayLamViecNhanSu
- Chức năng: Tính số ngày làm việc tiêu chuẩn của một nhân sự trong tháng.
- Cách tính: Lấy số ngày công chuẩn của tháng trừ đi số giờ nghỉ không hưởng lương quy đổi theo ngày.
- Kết quả: Trả về số ngày làm việc dùng để tính lương cho nhân sự.
- Mục đích: Làm dữ liệu tự động ban đầu trước khi HR điều chỉnh hoặc chốt công.

sp_HR_NhanSu_NgayLamViec_GenerateOne
- Chức năng: Sinh hoặc cập nhật dữ liệu ngày làm việc cho một nhân sự trong một tháng.
- Khi chưa có dữ liệu: Tạo mới bản ghi.
- Khi đã có dữ liệu và chưa khóa: Cập nhật lại số ngày làm việc.
- Khi đã khóa: Không cập nhật để tránh làm thay đổi dữ liệu đã chốt.
- Mục đích: Dùng khi cần tính lại ngày công cho riêng một nhân sự.

sp_HR_NhanSu_NgayLamViec_GenerateAll
- Chức năng: Sinh dữ liệu ngày làm việc cho toàn bộ nhân sự đang hoạt động trong một tháng.
- Cách hoạt động: Duyệt danh sách nhân sự đang làm việc và gọi GenerateOne cho từng người.
- Mục đích: Dùng đầu kỳ hoặc trước khi tính lương để tạo bảng ngày công hàng tháng.

sp_HR_NhanSu_NgayLamViec_GetListPaging
- Chức năng: Lấy danh sách ngày làm việc nhân sự theo tháng, có phân trang.
- Bộ lọc: Năm, tháng, phòng ban, từ khóa tìm kiếm.
- Kết quả: Trả dữ liệu để hiển thị lên Kendo Grid.
- Mục đích: Phục vụ màn hình quản lý, kiểm tra, điều chỉnh, chốt công và chốt lương.

sp_HR_NhanSu_NgayLamViec_Update
- Chức năng: Cho phép HR điều chỉnh số ngày làm việc của nhân sự trước khi chốt.
- Dữ liệu cập nhật: Số ngày điều chỉnh, lý do điều chỉnh, ghi chú.
- Điều kiện: Chỉ được cập nhật khi bản ghi chưa khóa.
- Mục đích: Xử lý các trường hợp đặc biệt như đi làm nửa tháng, nghỉ không lương, nghỉ đặc biệt hoặc cần điều chỉnh thủ công.

sp_HR_NhanSu_NgayLamViec_ChotCong
- Chức năng: Chốt công của nhân sự trong tháng.
- Kết quả: Đặt TrangThaiChot = 1 và IsKhoa = 1.
- Ý nghĩa: Sau khi chốt công, dữ liệu ngày làm việc không được sửa nếu chưa mở khóa.
- Mục đích: Đóng dữ liệu công để chuyển sang bước tính lương.

sp_HR_NhanSu_NgayLamViec_ChotLuong
- Chức năng: Chốt lương của nhân sự trong tháng.
- Kết quả: Đặt TrangThaiChot = 2 và IsKhoa = 1.
- Ý nghĩa: Dữ liệu đã được sử dụng để tính/chốt lương, không cho thay đổi tự do.
- Mục đích: Bảo vệ dữ liệu sau khi bảng lương đã được xác nhận.

sp_HR_NhanSu_NgayLamViec_MoKhoa
- Chức năng: Mở khóa dữ liệu ngày làm việc đã chốt.
- Điều kiện: Chỉ người có quyền như CEO/Admin hoặc người được phân quyền mới được mở khóa.
- Yêu cầu: Phải nhập lý do mở khóa.
- Mục đích: Cho phép sửa lại dữ liệu trong các trường hợp đặc biệt, đồng thời lưu vết người mở khóa và lý do.

sp_HR_NhanSu_NgayLamViec_GetById
- Chức năng: Lấy chi tiết một bản ghi ngày làm việc theo Id.
- Kết quả: Trả về đầy đủ thông tin nhân sự, tháng, số ngày, trạng thái chốt và ghi chú.
- Mục đích: Dùng để mở popup xem/sửa chi tiết trên giao diện quản lý.
         */



        public BaseResponse<GetListPagingResponse> GetListNhanSuNgayLamViec(PostNhanSuNgayLamViecGetListRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iNam", (object?)request.Nam ?? DBNull.Value),
            new SqlParameter("@iThang", (object?)request.Thang ?? DBNull.Value),
            new SqlParameter("@iPhongBanId", (object?)request.PhongBanId ?? DBNull.Value),
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iPageIndex", request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage),
            totalRow
        };

                var result = _unitOfWork
                    .GetRepository<NhanSuNgayLamViecThangModel>()
                    .ExcuteStoredProcedure("sp_HR_NhanSu_NgayLamViec_GetListPaging", parameters)
                    .ToList();

                response.Data = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = totalRow.Value == DBNull.Value ? 0 : Convert.ToInt32(totalRow.Value)
                };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<NhanSuNgayLamViecThangModel> GetNhanSuNgayLamViecById(GetByIdRequest request)
        {
            var response = new BaseResponse<NhanSuNgayLamViecThangModel>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                var result = _unitOfWork
                    .GetRepository<NhanSuNgayLamViecThangModel>()
                    .ExcuteStoredProcedure("sp_HR_NhanSu_NgayLamViec_GetById", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new NhanSuNgayLamViecThangModel();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<StoreResultModel> GenerateNhanSuNgayLamViec(PostGenerateNhanSuNgayLamViecRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                if (request.NhanSuId.HasValue && request.NhanSuId.Value != Guid.Empty)
                {
                    var parameters = new[]
                    {
                new SqlParameter("@NhanSuId", request.NhanSuId.Value),
                new SqlParameter("@Nam", request.Nam),
                new SqlParameter("@Thang", request.Thang),
                new SqlParameter("@NguoiThucHien", userName)
            };

                    var result = _unitOfWork
                        .GetRepository<StoreResultModel>()
                        .ExcuteStoredProcedure("sp_HR_NhanSu_NgayLamViec_GenerateOne", parameters)
                        .FirstOrDefault();

                    response.Data = result;
                    response.Message = result?.Message;
                    response.Error = result == null || !result.Success;
                }
                else
                {
                    var parameters = new[]
                    {
                new SqlParameter("@Nam", request.Nam),
                new SqlParameter("@Thang", request.Thang),
                new SqlParameter("@NguoiThucHien", userName)
            };

                    var result = _unitOfWork
                        .GetRepository<StoreResultModel>()
                        .ExcuteStoredProcedure("sp_HR_NhanSu_NgayLamViec_GenerateAll", parameters)
                        .FirstOrDefault();

                    response.Data = result;
                    response.Message = result?.Message;
                    response.Error = result == null || !result.Success;
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<StoreResultModel> UpdateNhanSuNgayLamViec(PostUpdateNhanSuNgayLamViecRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@SoNgayDieuChinh", (object?)request.SoNgayDieuChinh ?? DBNull.Value),
            new SqlParameter("@LyDoDieuChinh", (object?)request.LyDoDieuChinh ?? DBNull.Value),
            new SqlParameter("@GhiChu", (object?)request.GhiChu ?? DBNull.Value),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_NhanSu_NgayLamViec_Update", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<StoreResultModel> ChotCongNhanSuNgayLamViec(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_NhanSu_NgayLamViec_ChotCong", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<StoreResultModel> ChotLuongNhanSuNgayLamViec(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_NhanSu_NgayLamViec_ChotLuong", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<StoreResultModel> MoKhoaNhanSuNgayLamViec(PostMoKhoaNhanSuNgayLamViecRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@LyDoMoKhoa", (object?)request.LyDoMoKhoa ?? DBNull.Value),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_NhanSu_NgayLamViec_MoKhoa", parameters)
                    .FirstOrDefault();

                response.Data = result;
                response.Message = result?.Message;
                response.Error = result == null || !result.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        #endregion

        #region Thong ke luong
        public BaseResponse<List<PayrollMonthlyTrackingModel>> GetPayrollMonthlyTracking(PostPayrollTrackingRequest request)
        {
            var response = new BaseResponse<List<PayrollMonthlyTrackingModel>>();

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@iNam", request.Nam),
            new SqlParameter("@iPhongBanId", (object?)request.PhongBanId ?? DBNull.Value),
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim())
        };

                var result = _unitOfWork
                    .GetRepository<PayrollMonthlyTrackingModel>()
                    .ExcuteStoredProcedure("sp_HR_PayrollMonthlyTracking", parameters)
                    .ToList();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion

        #region Bao hiem
        public BaseResponse<GetListPagingResponse> GetBaoHiemTrichNop(PostPayrollGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                request ??= new PostPayrollGetListPagingRequest();

                var nam = request.Nam ?? DateTime.Now.Year;
                var thang = request.Thang ?? DateTime.Now.Month;
                var pageIndex = request.PageIndex <= 0 ? 1 : request.PageIndex;
                var rowPerPage = request.RowPerPage <= 0 ? 20 : request.RowPerPage;

                SqlParameter[] BuildParameters(out SqlParameter totalRow)
                {
                    totalRow = new SqlParameter
                    {
                        ParameterName = "@oTotalRow",
                        SqlDbType = SqlDbType.BigInt,
                        Direction = ParameterDirection.Output
                    };

                    return new[]
                    {
                new SqlParameter("@iNam", nam),
                new SqlParameter("@iThang", thang),
                new SqlParameter("@iPhongBanId", request.PhongBanId.HasValue ? request.PhongBanId.Value : DBNull.Value),
                new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
                new SqlParameter("@iPageIndex", pageIndex),
                new SqlParameter("@iRowsPerPage", rowPerPage),
                totalRow
            };
                }

                var parameters = BuildParameters(out var totalRow);

                var result = _unitOfWork
                    .GetRepository<BaoHiemTrichNopModel>()
                    .ExcuteStoredProcedure("sp_HR_BaoHiem_TrichNop_GetList", parameters)
                    ?.ToList() ?? new List<BaoHiemTrichNopModel>();

                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(totalRow.Value);

                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion


        #region Tam ung
        public BaseResponse<GetListPagingResponse> GetListChiTamUng(PostChiTamUngGetListRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter totalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iNam", (object?)request.Nam ?? DBNull.Value),
            new SqlParameter("@iThang", (object?)request.Thang ?? DBNull.Value),
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iPageIndex", request.PageIndex),
            new SqlParameter("@iLoaiNhanVienId", (object?)request.LoaiNhanVienId ??1),
            new SqlParameter("@iRowsPerPage", request.RowPerPage),
            totalRow
        };

                var result = _unitOfWork.GetRepository<ChiTamUngNhanSuModel>()
                    .ExcuteStoredProcedure("sp_HR_ChiTamUng_GetListPaging", parameters)
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(totalRow.Value);

                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<StoreResultModel> GenerateChiTamUng(PostChiTamUngGetListRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor.HttpContext.User.Identity.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@iNam", request.Nam ?? DateTime.Now.Year),
            new SqlParameter("@iThang", request.Thang ?? DateTime.Now.Month),
            new SqlParameter("@iNguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_ChiTamUng_GenerateFromNhanSu", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new StoreResultModel
                {
                    Success = false,
                    Message = "Store không trả về dữ liệu."
                };

                response.Message = response.Data.Message;
                response.Error = !response.Data.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> SaveChiTamUng(PostChiTamUngSaveRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor.HttpContext.User.Identity.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", (object?)request.Id ?? DBNull.Value),
            new SqlParameter("@NhanSuId", request.NhanSuId),
            new SqlParameter("@Nam", request.Nam),
            new SqlParameter("@Thang", request.Thang),
            new SqlParameter("@NgayChi", (object?)request.NgayChi ?? DBNull.Value),
            new SqlParameter("@SoTaiKhoan", (object?)request.SoTaiKhoan ?? DBNull.Value),
            new SqlParameter("@TenDonViThuHuong", (object?)request.TenDonViThuHuong ?? DBNull.Value),
            new SqlParameter("@NganHangThuHuong", (object?)request.NganHangThuHuong ?? DBNull.Value),
            new SqlParameter("@SoTien", request.SoTien),
            new SqlParameter("@ChiTietThanhToan", (object?)request.ChiTietThanhToan ?? DBNull.Value),
            new SqlParameter("@GhiChu", (object?)request.GhiChu ?? DBNull.Value),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_ChiTamUng_Save", parameters)
                    .FirstOrDefault();



                response.Data = result ?? new StoreResultModel
                {
                    Success = false,
                    Message = "Store không trả về dữ liệu."
                };

                response.Message = response.Data.Message;
                response.Error = !response.Data.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<StoreResultModel> DeleteChiTamUng(GetByIdRequest request)
        {
            BaseResponse<StoreResultModel> response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_ChiTamUng_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new StoreResultModel
                {
                    Success = false,
                    Message = "Store không trả về dữ liệu."
                };

                response.Message = response.Data.Message;
                response.Error = !response.Data.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<ChiTamUngNhanSuModel> GetChiTamUngById(GetByIdRequest request)
        {
            BaseResponse<ChiTamUngNhanSuModel> response = new BaseResponse<ChiTamUngNhanSuModel>();

            try
            {
                if (request == null || request.Id == Guid.Empty)
                {
                    response.Error = true;
                    response.Message = "Thiếu Id dữ liệu chi tạm ứng.";
                    response.Data = new ChiTamUngNhanSuModel();
                    return response;
                }

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id)
        };

                var result = _unitOfWork.GetRepository<ChiTamUngNhanSuModel>()
                    .ExcuteStoredProcedure("sp_HR_ChiTamUng_GetById", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new ChiTamUngNhanSuModel();

                if (result == null)
                {
                    response.Error = true;
                    response.Message = "Không tìm thấy dữ liệu chi tạm ứng.";
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
                response.Data = new ChiTamUngNhanSuModel();
            }

            return response;
        }
        #endregion

        #region ThongKeSoGioCongNhanVien
        public BaseResponse<GetListPagingResponse> ThongKeSoGioCongNhanVien(GetListThongKeSoGioCongRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

            try
            {
                var parameters = new[]
            {
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iPhongBanId", request.PhongBanId)
            };

                var result = _unitOfWork.GetRepository<MODELThongKeSoGioCong>().ExcuteStoredProcedure("sp_ThongKe_SoGioCongNhanVien_MoRong", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        #endregion

        #region TangCaThang

        public BaseResponse<GetListPagingResponse> GetListTangCa(PostTangCaGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter oTotalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iNam", (object?)request.Nam ?? DBNull.Value),
            new SqlParameter("@iThang", (object?)request.Thang ?? DBNull.Value),
            new SqlParameter("@iPhongBanId", (object?)request.PhongBanId ?? DBNull.Value),
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iPageIndex", request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage),
            oTotalRow
        };

                var result = _unitOfWork.GetRepository<TangCaThangModel>()
                    .ExcuteStoredProcedure("sp_HR_TangCa_Thang_GetListPaging", parameters)
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> CalculateTangCa(PostTangCaGetListPagingRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@iNam", (object?)request.Nam ?? DBNull.Value),
            new SqlParameter("@iThang", (object?)request.Thang ?? DBNull.Value),
            new SqlParameter("@iPhongBanId", (object?)request.PhongBanId ?? DBNull.Value),
            new SqlParameter("@iChinhSachNgayCongId", (object?)request.ChinhSachNgayCongId ?? DBNull.Value),
            new SqlParameter("@iNguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_TangCa_Thang_Calculate", parameters)
                    .FirstOrDefault();

                response.Data = result;

                if (!result.Success)
                {
                    response.Error = true;
                    response.Message = result.Message;
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> ApproveTangCa(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_TangCa_Thang_Approve", parameters)
                    .FirstOrDefault();

                response.Data = result;

                if (!result.Success)
                {
                    response.Error = true;
                    response.Message = result.Message;
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<StoreResultModel> DeleteTangCa(GetByIdRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", request.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_TangCa_Thang_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result;

                if (!result.Success)
                {
                    response.Error = true;
                    response.Message = result.Message;
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        #endregion

        #region Luong mac dinh
        public BaseResponse<GetListPagingResponse> GetListCauHinhLuongNhanSu(PostCauHinhLuongNhanSuGetListRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter totalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
            new SqlParameter("@iKeyword", string.IsNullOrWhiteSpace(request.Keyword) ? DBNull.Value : request.Keyword.Trim()),
            new SqlParameter("@iPhongBanId", (object?)request.PhongBanId ?? DBNull.Value),
            new SqlParameter("@iPageIndex", request.PageIndex <= 0 ? 1 : request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage <= 0 ? 20 : request.RowPerPage),
            totalRow
        };

                var result = _unitOfWork
                    .GetRepository<HRCauHinhLuongNhanSuModel>()
                    .ExcuteStoredProcedure("sp_HR_CauHinhLuongNhanSu_GetListPaging", parameters)
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(totalRow.Value);

                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<StoreResultModel> UpdateCauHinhLuongNhanSu(PostCauHinhLuongNhanSuUpdateRequest request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";
                var parameters = new[]
{
    new SqlParameter("@NhanSuId", request.NhanSuId),
    new SqlParameter("@LoaiNhanVienId", request.LoaiNhanVienId),
    new SqlParameter("@BacLuong", (object?)request.BacLuong ?? DBNull.Value),
    new SqlParameter("@HeSoLuong", (object?)request.HeSoLuong ?? DBNull.Value),
    new SqlParameter("@MucLuongCoSo", (object?)request.MucLuongCoSo ?? DBNull.Value),
    new SqlParameter("@MucLuong", (object?)request.MucLuong ?? DBNull.Value),
    new SqlParameter("@IsChamCong", (object?)request.IsChamCong ?? DBNull.Value),
    new SqlParameter("@NguoiThucHien", userName)
};


                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_CauHinhLuongNhanSu_Update", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new StoreResultModel
                {
                    Success = false,
                    Message = "Store không trả về dữ liệu."
                };

                response.Message = response.Data.Message;
                response.Error = !response.Data.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion

        #region dashboard ca nhan
        public BaseResponse<PersonalDashboardModel> GetPersonalDashboard(PostLuongCaNhanGetListPagingRequest param)
        {
            var response = new BaseResponse<PersonalDashboardModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@UserName", userName),
            new SqlParameter("@Nam", (object?)param.Nam ?? DBNull.Value),
            new SqlParameter("@Thang", (object?)param.Thang ?? DBNull.Value)
        };

                var result = _unitOfWork
                    .GetRepository<PersonalDashboardModel>()
                    .ExcuteStoredProcedure("sp_HR_Dashboard_CaNhan_GetData", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new PersonalDashboardModel();
                response.Error = result == null || !result.Success;
                response.Message = result?.Message;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<List<PersonalDashboardChartModel>> GetPersonalDashboardChart(PostLuongCaNhanGetListPagingRequest param)
        {
            var response = new BaseResponse<List<PersonalDashboardChartModel>>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@UserName", userName),
            new SqlParameter("@Nam", (object?)param.Nam ?? DBNull.Value)
        };

                var result = _unitOfWork
                    .GetRepository<PersonalDashboardChartModel>()
                    .ExcuteStoredProcedure("sp_HR_Dashboard_CaNhan_Chart12Thang", parameters)
                    .ToList();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion


        #region Thang bang luong
        public BaseResponse<SalaryScaleSheetVm> GetSalaryScaleSheet(
    PostSalaryScaleRequest request)
        {
            var response = new BaseResponse<SalaryScaleSheetVm>();

            try
            {
                var ngayApDung = request?.NgayApDung?.Date
                                 ?? DateTime.Today;

                var parameters = new[]
                {
            new SqlParameter
            {
                ParameterName = "@iNgayApDung",
                SqlDbType = SqlDbType.Date,
                Value = ngayApDung.Date
            }
        };

                var rows = _unitOfWork
                    .GetRepository<SalaryScaleRowModel>()
                    .ExcuteStoredProcedure(
                        "sp_HR_ThangBangLuong_GetDetail",
                        parameters
                    )
                    ?.ToList()
                    ?? new List<SalaryScaleRowModel>();

                var first = rows.FirstOrDefault();

                response.Data = new SalaryScaleSheetVm
                {
                    Header = new SalaryScaleHeaderModel
                    {
                        /*
                         * Ngày áp dụng là ngày người dùng chọn,
                         * không phải ngày bắt đầu hiệu lực của bản ghi.
                         */
                        NgayApDung = ngayApDung,

                        MucLuongCoSoId = first?.MucLuongCoSoId,
                        TuNgay = first?.TuNgay,
                        DenNgay = first?.DenNgay,
                        MucLuongCoSo = first?.MucLuongCoSo ?? 0,
                        CanCuPhapLy = first?.CanCuPhapLy,
                        GhiChu = first?.GhiChu
                    },

                    Rows = rows
                };

                if (first == null)
                {
                    response.Message =
                        "Không tìm thấy dữ liệu thang bảng lương.";
                }
                else if (!first.MucLuongCoSoId.HasValue)
                {
                    response.Message =
                        $"Không tìm thấy mức lương cơ sở có hiệu lực " +
                        $"tại ngày {ngayApDung:dd/MM/yyyy}.";
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;

                response.Data = new SalaryScaleSheetVm
                {
                    Header = new SalaryScaleHeaderModel
                    {
                        NgayApDung = request?.NgayApDung?.Date
                    },
                    Rows = new List<SalaryScaleRowModel>()
                };
            }

            return response;
        }


        public BaseResponse<SalaryScaleVtvlModel> GetSalaryScaleVTVLById(
     GetByIdRequest param)
        {
            var response = new BaseResponse<SalaryScaleVtvlModel>();

            try
            {
                Guid? id = param?.Id;

                if (id == Guid.Empty)
                {
                    id = null;
                }

                var parameters = new[]
                {
            new SqlParameter(
                "@Id",
                SqlDbType.UniqueIdentifier)
            {
                Value = (object?)id ?? DBNull.Value
            }
        };

                var model = _unitOfWork
                    .GetRepository<SalaryScaleVtvlModel>()
                    .ExcuteStoredProcedure(
                        "sp_HR_ThangBangLuong_VTVL_GetById",
                        parameters)
                    ?.FirstOrDefault()
                    ?? new SalaryScaleVtvlModel
                    {
                        Bac1 = 1M,
                        MucTangMoiBac = 0.05M,
                        SoBacLuong = 7
                    };

                var chucVuQuery = _unitOfWork
                    .GetRepository<DM_CHUCVU>()
                    .GetAll()
                    .Where(x => !x.IsDeleted);

                /*
                 * Nguồn dữ liệu cho MultiSelect.
                 *
                 * Nên giữ lại:
                 * - Chức vụ đang hoạt động.
                 * - Chức vụ đã được gắn với VTVL hiện tại.
                 *
                 * Nhờ vậy, khi một chức vụ đã ngừng hoạt động nhưng vẫn đang gắn,
                 * màn hình cập nhật vẫn hiển thị được chức vụ đó để người dùng xử lý.
                 */
                model.DanhSachChucVuOptions = chucVuQuery
                    .Where(x =>
                        x.IsActived ||
                        (
                            id.HasValue &&
                            x.ThangBangLuongVTVLId == id.Value
                        ))
                    .OrderBy(x => x.CapDo)
                    .ThenBy(x => x.TenChucVu)
                    .Select(x => new SalaryScaleChucVuOptionModel
                    {
                        Id = x.Id,
                        MaChucVu = x.MaChucVu,
                        TenChucVu = x.TenChucVu
                    })
                    .ToList();

                model.ChucVuIds = id.HasValue
                    ? chucVuQuery
                        .Where(x => x.ThangBangLuongVTVLId == id.Value)
                        .OrderBy(x => x.CapDo)
                        .ThenBy(x => x.TenChucVu)
                        .Select(x => x.Id)
                        .ToList()
                    : new List<Guid>();

                model.SoLuongChucVu = model.ChucVuIds.Count;

                response.Data = model;
                response.Error = false;
                response.Message = "Lấy dữ liệu thành công.";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;

                response.Data = new SalaryScaleVtvlModel
                {
                    Bac1 = 1M,
                    MucTangMoiBac = 0.05M,
                    SoBacLuong = 7,
                    ChucVuIds = new List<Guid>(),
                    DanhSachChucVuOptions =
                        new List<SalaryScaleChucVuOptionModel>()
                };
            }

            return response;
        }
        public BaseResponse<StoreResultModel> SaveSalaryScaleVTVL(
    SalaryScaleVtvlModel request)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                if (request == null)
                {
                    response.Error = true;
                    response.Message = "Dữ liệu gửi lên không hợp lệ.";
                    response.Data = new StoreResultModel
                    {
                        Success = false,
                        Message = response.Message
                    };

                    return response;
                }

                request.MaVTVL = request.MaVTVL?.Trim();
                request.TenVTVL = request.TenVTVL?.Trim();
                request.GhiChu = request.GhiChu?.Trim();

                if (string.IsNullOrWhiteSpace(request.MaVTVL))
                {
                    response.Error = true;
                    response.Message = "Vui lòng nhập mã vị trí việc làm.";
                    response.Data = new StoreResultModel
                    {
                        Success = false,
                        Message = response.Message
                    };

                    return response;
                }

                if (string.IsNullOrWhiteSpace(request.TenVTVL))
                {
                    response.Error = true;
                    response.Message = "Vui lòng nhập tên vị trí việc làm.";
                    response.Data = new StoreResultModel
                    {
                        Success = false,
                        Message = response.Message
                    };

                    return response;
                }

                if (request.Bac1 <= 0)
                {
                    response.Error = true;
                    response.Message = "Giá trị bậc 1 phải lớn hơn 0.";
                    response.Data = new StoreResultModel
                    {
                        Success = false,
                        Message = response.Message
                    };

                    return response;
                }

                if (request.MucTangMoiBac < 0)
                {
                    response.Error = true;
                    response.Message =
                        "Mức tăng mỗi bậc không được nhỏ hơn 0.";

                    response.Data = new StoreResultModel
                    {
                        Success = false,
                        Message = response.Message
                    };

                    return response;
                }

                if (request.SoBacLuong < 1 ||
                    request.SoBacLuong > 50)
                {
                    response.Error = true;
                    response.Message = "Số bậc phải từ 1 đến 50.";
                    response.Data = new StoreResultModel
                    {
                        Success = false,
                        Message = response.Message
                    };

                    return response;
                }

                var userName = _contextAccessor?
                    .HttpContext?
                    .User?
                    .Identity?
                    .Name ?? "system";

                /*
                 * Loại GUID rỗng và loại trùng trước khi gửi xuống SQL.
                 */
                var chucVuIds = request.ChucVuIds
                    ?.Where(x => x != Guid.Empty)
                    .Distinct()
                    .ToList()
                    ?? new List<Guid>();

                var chucVuIdsText = string.Join(
                    ",",
                    chucVuIds.Select(x => x.ToString()));

                var parameters = new[]
                {
            new SqlParameter(
                "@Id",
                SqlDbType.UniqueIdentifier)
            {
                Value = request.Id.HasValue &&
                        request.Id.Value != Guid.Empty
                    ? request.Id.Value
                    : DBNull.Value
            },

            new SqlParameter(
                "@MaVTVL",
                SqlDbType.NVarChar,
                100)
            {
                Value = request.MaVTVL
            },

            new SqlParameter(
                "@TenVTVL",
                SqlDbType.NVarChar,
                500)
            {
                Value = request.TenVTVL
            },

            new SqlParameter(
                "@Bac1",
                SqlDbType.Decimal)
            {
                Precision = 18,
                Scale = 4,
                Value = request.Bac1
            },

            new SqlParameter(
                "@MucTangMoiBac",
                SqlDbType.Decimal)
            {
                Precision = 18,
                Scale = 4,
                Value = request.MucTangMoiBac
            },

            new SqlParameter(
                "@SoBacLuong",
                SqlDbType.Int)
            {
                Value = request.SoBacLuong
            },

            new SqlParameter(
                "@ThuTu",
                SqlDbType.Int)
            {
                Value = Math.Max(request.ThuTu, 0)
            },

            new SqlParameter(
                "@GhiChu",
                SqlDbType.NVarChar,
                1000)
            {
                Value = string.IsNullOrWhiteSpace(request.GhiChu)
                    ? DBNull.Value
                    : request.GhiChu
            },

            new SqlParameter(
                "@ChucVuIds",
                SqlDbType.NVarChar,
                -1)
            {
                /*
                 * Truyền chuỗi rỗng thay vì NULL.
                 * Chuỗi rỗng có nghĩa là người dùng bỏ chọn toàn bộ chức vụ.
                 */
                Value = chucVuIdsText
            },

            new SqlParameter(
                "@NguoiThucHien",
                SqlDbType.NVarChar,
                256)
            {
                Value = userName
            }
        };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure(
                        "sp_HR_ThangBangLuong_VTVL_Save",
                        parameters)
                    ?.FirstOrDefault();

                response.Data = result ?? new StoreResultModel
                {
                    Success = false,
                    Message = "Store không trả về dữ liệu."
                };

                response.Error = !response.Data.Success;
                response.Message = response.Data.Message;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;

                response.Data = new StoreResultModel
                {
                    Success = false,
                    Message = ex.Message
                };
            }

            return response;
        }

        public BaseResponse<StoreResultModel> DeleteSalaryScaleVTVL(GetByIdRequest param)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
            new SqlParameter("@Id", param.Id),
            new SqlParameter("@NguoiThucHien", userName)
        };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_ThangBangLuong_VTVL_Delete", parameters)
                    ?.FirstOrDefault();

                response.Data = result ?? new StoreResultModel
                {
                    Success = false,
                    Message = "Store không trả về dữ liệu."
                };

                response.Message = response.Data.Message;
                response.Error = !response.Data.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        #endregion


        #region Qua Trinh Tang Luong
        public BaseResponse<List<QuaTrinhTangLuongReportModel>> GetReportQTTL(
     PostPayrollGetListPagingRequest request)
        {
            var response = new BaseResponse<List<QuaTrinhTangLuongReportModel>>
            {
                Data = new List<QuaTrinhTangLuongReportModel>()
            };

            try
            {
                var parameters = new[]
                {
            new SqlParameter("@iKeyword", SqlDbType.NVarChar, 255)
            {
                Value = string.IsNullOrWhiteSpace(request.Keyword)
                    ? DBNull.Value
                    : request.Keyword.Trim()
            },

            new SqlParameter("@iPhongBanId", SqlDbType.UniqueIdentifier)
            {
                Value = request.PhongBanId.HasValue
                    ? request.PhongBanId.Value
                    : DBNull.Value
            },

            new SqlParameter("@iSoThangXetNangMacDinh", SqlDbType.Int)
            {
                Value = 12
            }
        };

                var data = _unitOfWork
                    .GetRepository<QuaTrinhTangLuongReportModel>()
                    .ExcuteStoredProcedure(
                        "sp_HR_QuaTrinhTangLuong_GetReport",
                        parameters)
                    ?.ToList();

                response.Data = data ?? new List<QuaTrinhTangLuongReportModel>();
                response.Error = false;
                response.Message = $"Đã tải {response.Data.Count} dòng quá trình lương.";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.InnerException?.Message ?? ex.Message;
                response.Data = new List<QuaTrinhTangLuongReportModel>();
            }

            return response;
        }
        public BaseResponse<QuaTrinhBacLuongModel> GetByIdQTTL(GetByIdRequest param)
        {
            var response = new BaseResponse<QuaTrinhBacLuongModel>();

            try
            {
                var parameters = new[]
                {
                new SqlParameter("@Id", param.Id)
            };

                var data = _unitOfWork.GetRepository<QuaTrinhBacLuongModel>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhBacLuong_GetById", parameters)
                    .FirstOrDefault();

                response.Data = data ?? new QuaTrinhBacLuongModel();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public static class SqlParamHelper
        {
            public static object DbValue<T>(T? value) where T : struct
            {
                return value.HasValue ? value.Value : DBNull.Value;
            }

            public static object DbValue(string? value)
            {
                return string.IsNullOrWhiteSpace(value)
                    ? DBNull.Value
                    : value.Trim();
            }
        }
        public BaseResponse<StoreResultModel> SaveQTTL(
    PostQuaTrinhBacLuongSaveRequest request
)
        {
            var response =
                new BaseResponse<StoreResultModel>();

            try
            {
                var userName =
                    _contextAccessor?
                        .HttpContext?
                        .User?
                        .Identity?
                        .Name
                    ?? "system";

                var parameters = new[]
                {
            new SqlParameter(
                "@Id",
                SqlParamHelper.DbValue(request.Id)
            ),

            new SqlParameter(
                "@NhanSuId",
                request.NhanSuId
            ),

            new SqlParameter(
                "@ChucVuId",
                request.ChucVuId
            ),

            new SqlParameter(
                "@ThangBangLuongVTVLId",
                request.ThangBangLuongVTVLId
            ),

            new SqlParameter(
                "@TuNgay",
                request.TuNgay
            ),

            new SqlParameter(
                "@DenNgay",
                SqlParamHelper.DbValue(request.DenNgay)
            ),

            new SqlParameter(
                "@BacLuong",
                request.BacLuong
            ),

            new SqlParameter(
                "@HeSoLuong",
                SqlParamHelper.DbValue(request.HeSoLuong)
            ),

            new SqlParameter(
                "@MucLuongCoSo",
                SqlParamHelper.DbValue(request.MucLuongCoSo)
            ),

            new SqlParameter(
                "@MucLuongApDung",
                SqlParamHelper.DbValue(request.MucLuongApDung)
            ),

            new SqlParameter(
                "@LoaiDieuChinh",
                request.LoaiDieuChinh
            ),

            new SqlParameter(
                "@LyDo",
                SqlParamHelper.DbValue(request.LyDo)
            ),

            new SqlParameter(
                "@TuDongTang",
                request.TuDongTang
            ),

            new SqlParameter(
                "@NguoiThucHien",
                userName
            )
        };

                var result = _unitOfWork
                    .GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure(
                        "sp_HR_QuaTrinhBacLuong_Save",
                        parameters
                    )
                    .FirstOrDefault();

                response.Data =
                    result ?? new StoreResultModel
                    {
                        Success = false,
                        Message = "Store không trả về dữ liệu."
                    };

                response.Message =
                    response.Data.Message;

                response.Error =
                    !response.Data.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<StoreResultModel> DeleteQTTL(GetByIdRequest param)
        {
            var response = new BaseResponse<StoreResultModel>();

            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "system";

                var parameters = new[]
                {
                new SqlParameter("@Id", param.Id),
                new SqlParameter("@NguoiThucHien", userName)
            };

                var result = _unitOfWork.GetRepository<StoreResultModel>()
                    .ExcuteStoredProcedure("sp_HR_QuaTrinhBacLuong_Delete", parameters)
                    .FirstOrDefault();

                response.Data = result ?? new StoreResultModel
                {
                    Success = false,
                    Message = "Store không trả về dữ liệu."
                };

                response.Message = response.Data.Message;
                response.Error = !response.Data.Success;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<NhanSuLuongInfoModel> GetNhanSuLuongInfo(GetByIdRequest param)
        {
            var response = new BaseResponse<NhanSuLuongInfoModel>();

            try
            {
                var data =
                    (from ns in _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().GetAll(x => !x.IsDeleted)
                     join cv in _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCVU>().GetAll(x => !x.IsDeleted)
                        on ns.ChucVuId equals cv.Id into cvJoin
                     from cv in cvJoin.DefaultIfEmpty()
                     join vtvl in _unitOfWork.GetRepository<ENTITIES.DBContent.HR_DM_THANGBANG_LUONG_VTVL>().GetAll(x => !x.IsDeleted && x.IsActived)
                        on cv.ThangBangLuongVTVLId equals vtvl.Id into vtvlJoin
                     from vtvl in vtvlJoin.DefaultIfEmpty()
                     where ns.Id == param.Id
                     select new NhanSuLuongInfoModel
                     {
                         NhanSuId = ns.Id,
                         ChucVuId = ns.ChucVuId,
                         TenChucVu = cv != null ? cv.TenChucVu : "",
                         ThangBangLuongVTVLId = cv != null ? cv.ThangBangLuongVTVLId : null,
                         MaVTVL = vtvl != null ? vtvl.MaVTVL : "",
                         TenVTVL = vtvl != null ? vtvl.TenVTVL : "",
                         SoBacLuong = vtvl != null ? vtvl.SoBacLuong : 0
                     }).FirstOrDefault();

                response.Data = data ?? new NhanSuLuongInfoModel();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion

        #region Cư trú, nhân thân & liên hệ
        public BaseResponse<List<MODELCombobox>> GetDataTinhTrangHonNhanForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_NHANSU_TINHTRANGHONNHAN>()
                .GetAll(x => !x.IsDeleted && x.IsActived).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }
        #endregion

        #region Tổ chức, vị trí công việc & hợp đồng
        public BaseResponse<List<MODELCombobox>> GetDataChucDanhForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCDANH_LUONG>()
                .GetAll(x => !x.IsDeleted && x.IsActived).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenChucDanh,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }
        #endregion

        #region TRÌNH ĐỘ HỌC VẤN & CHUYÊN MÔN
        public BaseResponse<List<MODELCombobox>> GetDataQuanLyNhaNuocForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_NHANSU_QUANLYNHANUOC>()
                .GetAll(x => !x.IsDeleted && x.IsActived).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }

        public BaseResponse<List<MODELCombobox>> GetDataTrinhDoChuyenMonForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_NHANSU_TRINHDOCHUYENMON>()
                .GetAll(x => !x.IsDeleted && x.IsActived).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }
        #endregion
    }
}


