using Aspose.Pdf.Operators;
using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Dtos;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.BANGCONG.Request;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests;
using MODELS.QUANLYNHANSUCHINHLY.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using static System.Runtime.InteropServices.JavaScript.JSType;

namespace REPONSITORY.QUANLYNHANSUCHINHLY.CHAMCONG
{
    [RegisterClassAsTransient]
    public class ChamCongNhanSuDuAnService: IChamCongNhanSuDuAnService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;
        public ChamCongNhanSuDuAnService(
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
        public BaseResponse<GetListPagingResponse> GetList(GetThongTinChamCongRequest request)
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
                    new SqlParameter("@iNgayChamCong", request.NgayChamCong.HasValue ? request.NgayChamCong : DBNull.Value),
                    new SqlParameter("@iPhongBanId", request.PhongBanId.HasValue ? request.PhongBanId : DBNull.Value),
                    new SqlParameter("@iNoiLamViecId", request.NoiLamViecId.HasValue ? request.NoiLamViecId : DBNull.Value),
                    new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELChamCongNhanSuDuAn>().ExcuteStoredProcedure("sp_CHAMCONGNHANSUCHINHLY_GetListPaging", parameters).ToList();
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
        public BaseResponse<GetListPagingResponse> GetListNew(GetThongTinChamCongRequest request)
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
                    new SqlParameter("@iNgayChamCong", request.NgayChamCong.HasValue ? request.NgayChamCong : DBNull.Value),
                    new SqlParameter("@iNoiLamViecId", request.NoiLamViecId.HasValue ? request.NoiLamViecId : DBNull.Value),
                    new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELChamCongNhanSuDuAn_Grid>().ExcuteStoredProcedure("sp_CHAMCONGNHANSUCHINHLY_CHAMCONG_GetListPaging", parameters).ToList();
                GanTrangThaiChi(result, request.DuAnId, request.NoiLamViecId, request.NgayChamCong);   // 07/12/2026 — tháng đã chốt / chi + dòng đã sửa sau chi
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
        public BaseResponse<PostChamCongNhanSuDuAnRequest> GetByPost(GetThongTinChamCongPost request)
        {
            var response = new BaseResponse<PostChamCongNhanSuDuAnRequest>();

            try
            {
                var result = new PostChamCongNhanSuDuAnRequest();
                //Lấy thông tin chung
                var duan = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == request.DuAnId);
                //var phongban = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>().Find(x => x.Id == request.PhongBanId);
                var nhansu = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Find(x => x.Id == request.NhanSuId);
                var noilamviec = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_NOILAMVIECCHINHLY>().Find(x => x.Id == request.NoiLamViecId);

                result.DuAn = duan.TenDuAn;
                //result.PhongBan = phongban.TenGoi;
                result.MaNhanSu = nhansu.MaNhanSu;
                result.HoTen = nhansu.HoTen;
                result.NgayChamCong = request.NgayChamCong;
                result.DuAnId = request.DuAnId;
                result.PhongBanId = request.PhongBanId;
                result.NhanSuId = request.NhanSuId;
                result.NgayChamCong = request.NgayChamCong;
                result.NoiLamViecId = request.NoiLamViecId;
                result.NoiLamViec = noilamviec.TenGoi;

                //Lấy thông tin chấm công - Id
                var dataChamCong = _unitOfWork.GetRepository<CHAMCONGNHANSUCHINHLY>()
                    .Find(x => x.NhanSuId == request.NhanSuId
                               && x.DuAnId == request.DuAnId
                               //&& x.PhongBanId == request.PhongBanId
                               && x.NoiLamViecId == request.NoiLamViecId
                               && x.NgayChamCong.Value.Date == request.NgayChamCong.Value.Date
                               && !x.IsDeleted
                    );
                // 10/12/2026 — công «chưa gán nơi» (NoiLamViecId NULL, ví dụ tự khai QR trước khi gán nơi): không thấy dòng đúng nơi thì dùng dòng NULL
                // cùng ngày — sửa trên dòng thật, không sinh dòng công thứ 2 (trả trùng). Cùng quy tắc sp_CHAMCONGNHANSUCHINHLY_CHAMCONG_GetListPaging.
                if (dataChamCong == null && request.NoiLamViecId.HasValue)
                    dataChamCong = _unitOfWork.GetRepository<CHAMCONGNHANSUCHINHLY>()
                        .Find(x => x.NhanSuId == request.NhanSuId
                                   && x.DuAnId == request.DuAnId
                                   && x.NoiLamViecId == null
                                   && x.NgayChamCong.Value.Date == request.NgayChamCong.Value.Date
                                   && !x.IsDeleted);
                if (dataChamCong != null)
                {
                    result.Id = dataChamCong.Id;
                }
                else
                {
                    result.Id = Guid.NewGuid();
                }

                //Lấy thông tin chấm công - công việc
                result.CongViecs = _unitOfWork.GetRepository<PostChamCongNhanSuDuAn_CongViecRequest>().ExcuteStoredProcedure("sp_CHAMCONGNHANSUCHINHLY_CONGVIEC_GetById", new[]
                {
                    new SqlParameter("@iChamCongId", (dataChamCong != null ? dataChamCong.Id : DBNull.Value)),
                    new SqlParameter("@iNhanSuId", request.NhanSuId),
                    new SqlParameter("@iDuAnId", request.DuAnId),
                    new SqlParameter("@iPhongBanId", request.PhongBanId),
                    new SqlParameter("@iNoiLamViecId", request.NoiLamViecId),
                }).ToList();

                response.Data = result;
                response.Error = false;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        public BaseResponse<MODELChamCongNhanSuDuAn> InsertOrUpdate(PostChamCongNhanSuDuAnRequest request)
        {
            var response = new BaseResponse<MODELChamCongNhanSuDuAn>();
            try
            {
                var checkdatachamcong = _unitOfWork.GetRepository<CHAMCONGNHANSUCHINHLY>().Find(x => x.Id == request.Id);
                // 04/12/2026: hệ số OT / chủ nhật của người trong dự án (Nhân sự chỉnh lý) — quy tắc tiền thống nhất với sổ SHSL
                var nsIdHs = request.NhanSuId ?? checkdatachamcong?.NhanSuId; var duAnIdHs = request.DuAnId ?? checkdatachamcong?.DuAnId;
                var nsDuAn = nsIdHs == null || duAnIdHs == null ? null : _unitOfWork.GetRepository<NHANSUCHINHLY>().Find(x => x.NhanSuId == nsIdHs && x.DuAnId == duAnIdHs && !x.IsDeleted);
                var heSo = (ot: nsDuAn?.HeSoOT, cn: nsDuAn?.HeSoCN);
                Guid? ccIdQuyDoi = checkdatachamcong?.Id;
                var lsO = new List<object>();   // 06/12/2026 — lịch sử theo ô (CL_CHAMCONG_O_LS), ghi sau Commit
                // 07/12/2026 — THÁNG ĐÃ CHỐT / CHI: vẫn cho sửa công nhưng bắt buộc lý do; số tiền đã chi giữ nguyên (không ghi lại ThanhTien,
                // không quy đổi lại) → bảng lương CL tháng chốt tự tô đỏ «Lệch số chốt»; lịch sử ô ghi kèm lý do + SauChi = 1.
                var lyDoChot = LyDoThangChot(request.DuAnId ?? checkdatachamcong?.DuAnId, request.NoiLamViecId ?? checkdatachamcong?.NoiLamViecId, request.NgayChamCong ?? checkdatachamcong?.NgayChamCong);
                if (lyDoChot == null && checkdatachamcong != null
                    && _unitOfWork.GetRepository<CHAMCONGNHANSUCHINHLY_CONGVIEC>().GetAll(x => x.ChamCongId == checkdatachamcong.Id && !x.IsDeleted && x.IsDieuChinh == false).Any())
                    lyDoChot = "Dòng đã chốt bảng lương";
                var sauChi = lyDoChot != null;
                var lyDoSua = (request.LyDoSauChi ?? "").Trim();
                if (sauChi && lyDoSua.Length < 3)
                {
                    response.Error = true;
                    response.Message = "[CAN_LY_DO_SAU_CHI] Tháng này đã chốt / chi (" + lyDoChot + "). Vẫn sửa được nhưng cần ghi lý do — số tiền đã chi giữ nguyên, lần sửa được lưu lịch sử.";
                    return response;
                }
                // 05/12/2026 — CHỨNG TỪ BẮT BUỘC (DM_CONGVIEC_QUYDOI.ChungTu = 2): dòng có số mới / số đổi mà chưa đính kèm (KT_DINHKEM 'CCCV') → không lưu.
                var thieuCt = ThieuChungTuBatBuoc(request.CongViecs);
                if (thieuCt.Count > 0)
                {
                    response.Error = true;
                    response.Message = "Chưa đính kèm chứng từ cho khoản bắt buộc: " + string.Join(", ", thieuCt) + ". Bấm 📎 trên dòng để đính kèm trước, rồi nhập số.";
                    return response;
                }
                // 06/12/2026 — XOÁ SỐ mà dòng còn chứng từ đính kèm (KT_DINHKEM 'CCCV'): chưa xác nhận → hỏi lại; đã xác nhận → lưu rồi xoá mềm luôn tệp (phục hồi được: IsDeleted = 0).
                var conTep = DongXoaSoConTep(request.CongViecs);
                if (conTep.Count > 0 && !request.XoaKemChungTu)
                {
                    response.Error = true;
                    response.Message = "[XOA_KEM_CHUNG_TU] Dòng " + string.Join(", ", conTep.Select(x => x.Ten + " (" + x.SoTep + " tệp)")) + " còn chứng từ đính kèm. Xoá số sẽ xoá luôn các tệp này (xoá mềm, phục hồi được).";
                    return response;
                }
                if (checkdatachamcong == null)
                {
                    CHAMCONGNHANSUCHINHLY add = new CHAMCONGNHANSUCHINHLY();
                    add.Id = request.Id != Guid.Empty ? request.Id : Guid.NewGuid();
                    ccIdQuyDoi = add.Id;
                    add.DuAnId = request.DuAnId;
                    //add.PhongBanId = request.PhongBanId;
                    add.NoiLamViecId = request.NoiLamViecId;
                    add.NhanSuId = request.NhanSuId;
                    add.NgayChamCong = request.NgayChamCong;
                    add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                    add.NgayTao = DateTime.Now;
                    add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    add.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<CHAMCONGNHANSUCHINHLY>().Add(add);

                    foreach (var datacv in request.CongViecs)
                    {
                        if (datacv.TGian != null || datacv.OT_TGian != null || datacv.KLuong != null || datacv.OT_KLuong != null)
                        {
                            var dataDM_CONGVIEC = _unitOfWork.GetRepository<DM_CONGVIEC>().Find(x => x.Id == datacv.CongViecId && !x.IsDeleted);
                            var LoaiChamCongId = (dataDM_CONGVIEC != null ? dataDM_CONGVIEC.LoaiChamCongId : 1);
                            var thanhtien = TinhThanhTien(LoaiChamCongId, datacv.TGian, datacv.OT_TGian, datacv.MucCong, datacv.KLuong, datacv.OT_KLuong, datacv.DonVi, datacv.TienThuongThem, request.NgayChamCong ?? checkdatachamcong?.NgayChamCong, heSo.ot, heSo.cn, datacv.DonVi_GioCong);
                            CHAMCONGNHANSUCHINHLY_CONGVIEC addcv = new CHAMCONGNHANSUCHINHLY_CONGVIEC();

                            addcv.Id = datacv.Id != Guid.Empty ? datacv.Id : Guid.NewGuid();
                            addcv.ChamCongId = add.Id;
                            addcv.CongViecId = datacv.CongViecId;
                            addcv.TGian = datacv.TGian;
                            addcv.Loai = datacv.Loai;
                            addcv.NoiDung = datacv.NoiDung;
                            addcv.KLuong = datacv.KLuong;
                            addcv.OT_TGian = datacv.OT_TGian;
                            addcv.OT_Loai = datacv.OT_Loai;
                            addcv.OT_NoiDung = datacv.OT_NoiDung;
                            addcv.OT_KLuong = datacv.OT_KLuong;
                            addcv.DinhMuc = datacv.DinhMuc;
                            addcv.DonVi = datacv.DonVi;
                            addcv.DonVi_GioCong = datacv.DonVi_GioCong;
                            addcv.TienThuongThem = datacv.TienThuongThem;
                            addcv.MucCong = datacv.MucCong;
                            addcv.ThanhTien = sauChi ? 0 : thanhtien;   // 07/12/2026 — tháng đã chi: dòng mới không phát sinh tiền (bảng lương CL tô đỏ lệch)
                            addcv.IsDieuChinh = true;   // 10/12/2026 — dòng mới = CHƯA chốt (bản BE đang chạy ghi 0 → lần lưu sau cùng ngày bị coi «Dòng đã chốt bảng lương»); chỉ sp_BANGLUONGCHINHLY_ChotBangLuong đặt 0
                            addcv.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                            addcv.NgayTao = DateTime.Now;
                            addcv.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                            addcv.NgaySua = DateTime.Now;
                            GhiO(lsO, addcv.Id, add.Id, null, addcv);

                            _unitOfWork.GetRepository<CHAMCONGNHANSUCHINHLY_CONGVIEC>().Add(addcv);
                        }
                    }
                }
                else
                {
                    foreach (var datacv in request.CongViecs)
                    {
                        var dataDM_CONGVIEC = _unitOfWork.GetRepository<DM_CONGVIEC>().Find(x => x.Id == datacv.CongViecId && !x.IsDeleted);
                        var LoaiChamCongId = (dataDM_CONGVIEC != null ? dataDM_CONGVIEC.LoaiChamCongId : 1);
                        var thanhtien = TinhThanhTien(LoaiChamCongId, datacv.TGian, datacv.OT_TGian, datacv.MucCong, datacv.KLuong, datacv.OT_KLuong, datacv.DonVi, datacv.TienThuongThem, request.NgayChamCong ?? checkdatachamcong?.NgayChamCong, heSo.ot, heSo.cn, datacv.DonVi_GioCong);

                        var checkdatacv = _unitOfWork.GetRepository<CHAMCONGNHANSUCHINHLY_CONGVIEC>().Find(x => x.Id == datacv.Id);
                        if (checkdatacv == null)
                        {
                            if (datacv.TGian != null || datacv.OT_TGian != null || datacv.KLuong != null || datacv.OT_KLuong != null)
                            {
                                CHAMCONGNHANSUCHINHLY_CONGVIEC addcv = new CHAMCONGNHANSUCHINHLY_CONGVIEC();

                                addcv.Id = datacv.Id != Guid.Empty ? datacv.Id : Guid.NewGuid();
                                addcv.ChamCongId = checkdatachamcong.Id;
                                addcv.CongViecId = datacv.CongViecId;
                                addcv.TGian = datacv.TGian;
                                addcv.Loai = datacv.Loai;
                                addcv.NoiDung = datacv.NoiDung;
                                addcv.KLuong = datacv.KLuong;
                                addcv.OT_TGian = datacv.OT_TGian;
                                addcv.OT_Loai = datacv.OT_Loai;
                                addcv.OT_NoiDung = datacv.OT_NoiDung;
                                addcv.OT_KLuong = datacv.OT_KLuong;
                                addcv.DinhMuc = datacv.DinhMuc;
                                addcv.DonVi = datacv.DonVi;
                                addcv.DonVi_GioCong = datacv.DonVi_GioCong;
                                addcv.TienThuongThem = datacv.TienThuongThem;
                                addcv.MucCong = datacv.MucCong;
                                addcv.ThanhTien = sauChi ? 0 : thanhtien;   // 07/12/2026 — tháng đã chi: dòng mới không phát sinh tiền (bảng lương CL tô đỏ lệch)
                                addcv.IsDieuChinh = true;   // 10/12/2026 — dòng mới = CHƯA chốt (bản BE đang chạy ghi 0 → lần lưu sau cùng ngày bị coi «Dòng đã chốt bảng lương»); chỉ sp_BANGLUONGCHINHLY_ChotBangLuong đặt 0
                                addcv.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                                addcv.NgayTao = DateTime.Now;
                                addcv.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                                addcv.NgaySua = DateTime.Now;
                                GhiO(lsO, addcv.Id, checkdatachamcong.Id, null, addcv);

                                _unitOfWork.GetRepository<CHAMCONGNHANSUCHINHLY_CONGVIEC>().Add(addcv);
                            }
                        }
                        else
                        {
                            var anhCu = ChupO(checkdatacv);   // 06/12/2026 — bản chụp trước khi sửa (lịch sử theo ô)
                            checkdatacv.TGian = datacv.TGian;
                            checkdatacv.Loai = datacv.Loai;
                            checkdatacv.NoiDung = datacv.NoiDung;
                            checkdatacv.KLuong = datacv.KLuong;
                            checkdatacv.OT_TGian = datacv.OT_TGian;
                            checkdatacv.OT_Loai = datacv.OT_Loai;
                            checkdatacv.OT_NoiDung = datacv.OT_NoiDung;
                            checkdatacv.OT_KLuong = datacv.OT_KLuong;
                            checkdatacv.DinhMuc = datacv.DinhMuc;
                            checkdatacv.DonVi = datacv.DonVi;
                            checkdatacv.DonVi_GioCong = datacv.DonVi_GioCong;
                            checkdatacv.TienThuongThem = datacv.TienThuongThem;
                            checkdatacv.MucCong = datacv.MucCong;
                            if (!sauChi) checkdatacv.ThanhTien = thanhtien;   // 07/12/2026 — tháng đã chi: giữ số tiền đã chi
                            checkdatacv.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                            checkdatacv.NgaySua = DateTime.Now;
                            GhiO(lsO, checkdatacv.Id, checkdatachamcong.Id, anhCu, checkdatacv);

                            _unitOfWork.GetRepository<CHAMCONGNHANSUCHINHLY_CONGVIEC>().Update(checkdatacv);
                        }
                    }
                }

                _unitOfWork.Commit();
                if (!sauChi) ApDungQuyDoi(ccIdQuyDoi, duAnIdHs, heSo.ot, heSo.cn);   // 07/12/2026 — tháng đã chi không quy đổi lại tiền
                if (conTep.Count > 0) XoaMemChungTu(conTep.Select(x => x.Id));
                GhiLichSuO(lsO, sauChi ? lyDoSua : null, sauChi);
                TuThemKeHoach(duAnIdHs, request.CongViecs?.Select(x => (Guid?)x.CongViecId));
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>
        /// 05/12/2026 — CÁCH QUY ĐỔI ở danh mục công việc (DM_CONGVIEC_QUYDOI, bộ máy chung dbo.fn_CL_QuyDoi): sau khi lưu chấm công, tính lại thành tiền
        /// cho các dòng dùng cách mới (khoán gói, theo kỳ, lũy tiến, %, khoản chi phí, khoán cả dự án). Dòng theo giờ / sản lượng giữ đúng số TinhThanhTien ở trên.
        /// Chưa chạy SQL quy đổi (fn chưa có) hoặc lỗi → bỏ qua, không làm hỏng việc lưu chấm công.
        /// </summary>
        /// <summary>
        /// 05/12/2026 — dòng chấm công của công việc «Chứng từ: Bắt buộc» (DM_CONGVIEC_QUYDOI.ChungTu = 2) có số (giờ / sản lượng / OT &gt; 0) mới hoặc đổi so với đã lưu
        /// mà chưa có tệp đính kèm KT_DINHKEM (RefType 'CCCV', RefId = Id dòng) → trả tên công việc để chặn lưu. Dòng không đổi số (vd lưu cả ngày ở popup) không bị chặn.
        /// Chưa chạy SQL quy đổi (bảng chưa có) → không chặn.
        /// </summary>
        // ===== 06/12/2026 — LỊCH SỬ + PHỤC HỒI THEO Ô (DOCUMENTS/ChamCong/ChamNhanh/lichsu_o_sanluong_06-12.sql) =====
        // Mọi lần lưu dòng công việc (sửa tại ô, dán Excel, Ctrl+Z, phục hồi) → 1 dòng / ô đổi: cũ → mới, người, giờ.
        // Ghi SAU Commit, lỗi (vd SQL chưa chạy) thì bỏ qua — không bao giờ chặn việc lưu chấm công.
        private static readonly string[] _truongO = { "TGian", "KLuong", "OT_TGian", "OT_KLuong", "TienThuongThem", "NoiDung", "OT_NoiDung", "DinhMuc", "DonVi", "DonVi_GioCong", "MucCong", "ThanhTien" };
        private static string? ChuoiO(object? v) => v switch
        {
            null => null,
            double d => d.ToString("0.############", System.Globalization.CultureInfo.InvariantCulture),
            string t => t.Length == 0 ? null : t,
            _ => Convert.ToString(v, System.Globalization.CultureInfo.InvariantCulture)
        };
        private static Dictionary<string, string?> ChupO(CHAMCONGNHANSUCHINHLY_CONGVIEC? r)
        {
            var o = new Dictionary<string, string?>();
            if (r == null) return o;
            o["TGian"] = ChuoiO(r.TGian); o["KLuong"] = ChuoiO(r.KLuong); o["OT_TGian"] = ChuoiO(r.OT_TGian); o["OT_KLuong"] = ChuoiO(r.OT_KLuong);
            o["TienThuongThem"] = ChuoiO(r.TienThuongThem); o["NoiDung"] = ChuoiO(r.NoiDung); o["OT_NoiDung"] = ChuoiO(r.OT_NoiDung); o["DinhMuc"] = ChuoiO(r.DinhMuc);
            o["DonVi"] = ChuoiO(r.DonVi); o["DonVi_GioCong"] = ChuoiO(r.DonVi_GioCong); o["MucCong"] = ChuoiO(r.MucCong); o["ThanhTien"] = ChuoiO(r.ThanhTien);
            return o;
        }
        private static void GhiO(List<object> ls, Guid dongId, Guid? ccId, Dictionary<string, string?>? cu, CHAMCONGNHANSUCHINHLY_CONGVIEC moi)
        {
            var m = ChupO(moi);
            foreach (var f in _truongO)
            {
                string? a = null; cu?.TryGetValue(f, out a);
                var b = m.TryGetValue(f, out var x) ? x : null;
                if (a == b) continue;
                ls.Add(new { DongId = dongId, ChamCongId = ccId, Truong = f, Cu = a, Moi = b });
            }
        }
        // 06/12/2026 — công việc chấm công chưa có trong kế hoạch chi phí dự án → tự đưa vào kế hoạch, giá trị 0
        // (DOCUMENTS/DuAn/khcp_tu_them_congviec_chamcong_06-12.sql). Sau Commit; lỗi / SQL chưa chạy thì bỏ qua — không chặn lưu chấm công.
        private void TuThemKeHoach(Guid? duAnId, IEnumerable<Guid?>? congViecIds)
        {
            if (duAnId == null || duAnId == Guid.Empty) return;
            var ids = (congViecIds ?? Enumerable.Empty<Guid?>()).Where(x => x.HasValue && x.Value != Guid.Empty).Select(x => x!.Value).Distinct().ToList();
            if (ids.Count == 0) return;
            try
            {
                using var cn = MoKetNoiCc(); if (cn == null) return;
                using var cmd = new SqlCommand("IF OBJECT_ID('dbo.sp_DUAN_KHCP_TuThemCongViec') IS NOT NULL EXEC dbo.sp_DUAN_KHCP_TuThemCongViec @DuAnId = @d, @DsCongViec = @j, @Nguoi = 'tu-dong:chamcong';", cn) { CommandTimeout = 30 };
                cmd.Parameters.AddWithValue("@d", duAnId.Value);
                cmd.Parameters.AddWithValue("@j", Newtonsoft.Json.JsonConvert.SerializeObject(ids));
                cmd.ExecuteNonQuery();
            }
            catch { }
        }
        private void GhiLichSuO(List<object> ls, string? lyDo = null, bool sauChi = false)
        {
            if (ls == null || ls.Count == 0) return;
            try
            {
                using var cn = MoKetNoiCc(); if (cn == null) return;
                // 07/12/2026 — sửa sau chi: ghi lý do + SauChi (SQL suanhanh_sauchi_lichsu_07-12.sql); SP cũ chưa có tham số → ghi kiểu cũ
                using var cmd = new SqlCommand(sauChi
                    ? "IF OBJECT_ID('dbo.sp_CL_CHAMCONG_O_LS_Ghi') IS NULL RETURN; IF COL_LENGTH('dbo.CL_CHAMCONG_O_LS','SauChi') IS NOT NULL EXEC dbo.sp_CL_CHAMCONG_O_LS_Ghi @iJson = @j, @iNguoi = @n, @iNguon = N'SAUCHI', @iLyDo = @l, @iSauChi = 1; ELSE EXEC dbo.sp_CL_CHAMCONG_O_LS_Ghi @iJson = @j, @iNguoi = @n, @iNguon = N'SAUCHI';"
                    : "IF OBJECT_ID('dbo.sp_CL_CHAMCONG_O_LS_Ghi') IS NOT NULL EXEC dbo.sp_CL_CHAMCONG_O_LS_Ghi @iJson = @j, @iNguoi = @n, @iNguon = N'LUOI';", cn) { CommandTimeout = 30 };
                cmd.Parameters.AddWithValue("@j", Newtonsoft.Json.JsonConvert.SerializeObject(ls));
                cmd.Parameters.AddWithValue("@n", (object?)_contextAccessor.HttpContext?.User?.Identity?.Name ?? DBNull.Value);
                if (sauChi) cmd.Parameters.AddWithValue("@l", (object?)lyDo ?? DBNull.Value);
                cmd.ExecuteNonQuery();
            }
            catch { }
        }
        /// <summary>07/12/2026 — lý do «tháng đã chốt / chi» (dbo.fn_CL_BangLuong_ThangChot); null = chưa chốt / chưa có hàm.</summary>
        private string? LyDoThangChot(Guid? duAnId, Guid? noiLamViecId, DateTime? ngay)
        {
            if (duAnId == null || ngay == null) return null;
            try
            {
                using var cn = MoKetNoiCc(); if (cn == null) return null;
                using var cmd = new SqlCommand("IF OBJECT_ID('dbo.fn_CL_BangLuong_ThangChot') IS NULL SELECT CAST(NULL AS NVARCHAR(200)) ELSE SELECT LyDo FROM dbo.fn_CL_BangLuong_ThangChot(@d, @n, @t);", cn) { CommandTimeout = 30 };
                cmd.Parameters.AddWithValue("@d", duAnId.Value);
                cmd.Parameters.AddWithValue("@n", (object?)noiLamViecId ?? DBNull.Value);
                cmd.Parameters.AddWithValue("@t", ngay.Value.Date);
                var v = cmd.ExecuteScalar();
                return v == null || v == DBNull.Value || string.IsNullOrWhiteSpace(Convert.ToString(v)) ? null : Convert.ToString(v);
            }
            catch { return null; }
        }
        /// <summary>07/12/2026 — gán DaChi / LyDoChot / SuaSauChi cho lưới chấm công (không đổi SP đọc).</summary>
        private void GanTrangThaiChi(List<MODELChamCongNhanSuDuAn_Grid> ds, Guid? duAnId, Guid? noiLamViecId, DateTime? ngay)
        {
            if (ds == null || ds.Count == 0) return;
            var lyDo = LyDoThangChot(duAnId, noiLamViecId, ngay);
            foreach (var r in ds)
            {
                r.DaChi = lyDo != null || !r.IsDieuChinh;
                r.LyDoChot = lyDo ?? (r.IsDieuChinh ? null : "Đã chốt bảng lương");
            }
            try
            {
                var ids = ds.Select(x => x.Id).Where(x => x != Guid.Empty).Distinct().ToList();
                if (ids.Count == 0) return;
                using var cn = MoKetNoiCc(); if (cn == null) return;
                using var cmd = new SqlCommand("IF COL_LENGTH('dbo.CL_CHAMCONG_O_LS','SauChi') IS NULL RETURN; SELECT DISTINCT CAST(l.DongId AS VARCHAR(36)) FROM dbo.CL_CHAMCONG_O_LS l JOIN OPENJSON(@j) j ON TRY_CAST(j.[value] AS UNIQUEIDENTIFIER) = l.DongId WHERE l.SauChi = 1;", cn) { CommandTimeout = 30 };
                cmd.Parameters.AddWithValue("@j", Newtonsoft.Json.JsonConvert.SerializeObject(ids));
                var co = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                using (var rd = cmd.ExecuteReader()) while (rd.Read()) co.Add(rd.GetString(0));
                foreach (var r in ds) if (co.Contains(r.Id.ToString())) r.SuaSauChi = true;
            }
            catch { }
        }
        /// <summary>06/12/2026 — đọc lịch sử theo ô của các dòng công việc (JSON mảng, mới nhất trước).</summary>
        public string LichSuO(IEnumerable<Guid> dongIds)
        {
            var ids = (dongIds ?? Enumerable.Empty<Guid>()).Where(x => x != Guid.Empty).Distinct().Take(500).ToList();
            if (ids.Count == 0) return "[]";
            using var cn = MoKetNoiCc(); if (cn == null) return "[]";
            using var cmd = new SqlCommand("IF OBJECT_ID('dbo.sp_CL_CHAMCONG_O_LS_Ds') IS NULL SELECT N'[]' ELSE EXEC dbo.sp_CL_CHAMCONG_O_LS_Ds @iJson = @j;", cn) { CommandTimeout = 60 };
            cmd.Parameters.AddWithValue("@j", Newtonsoft.Json.JsonConvert.SerializeObject(ids));
            var sb = new StringBuilder();
            using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
            return sb.Length == 0 ? "[]" : sb.ToString();
        }

        /// <summary>09/12/2026 — chấm công sản lượng theo KHOẢNG THỜI GIAN (Từ–Đến, lọc nhanh tháng / quý / năm) — CHỈ ĐỌC,
        /// sp_CHAMCONGNHANSUCHINHLY_KhoangNgay; SP tự chặn khoảng sai / quá 3 năm (THROW → lỗi rõ cho người dùng).</summary>
        public string KhoangNgay(Guid duAnId, Guid? noiLamViecId, DateTime tuNgay, DateTime denNgay, Guid? nhanSuId = null, int? trang = null, int? co = null, string? tim = null)
        {
            using var cn = MoKetNoiCc(); if (cn == null) throw new Exception("Không mở được kết nối CSDL.");
            using var cmd = new SqlCommand("dbo.sp_CHAMCONGNHANSUCHINHLY_KhoangNgay", cn) { CommandType = System.Data.CommandType.StoredProcedure, CommandTimeout = 120 };
            cmd.Parameters.AddWithValue("@iDuAnId", duAnId);
            cmd.Parameters.AddWithValue("@iNoiLamViecId", noiLamViecId.HasValue && noiLamViecId.Value != Guid.Empty ? noiLamViecId.Value : DBNull.Value);
            cmd.Parameters.Add("@iTuNgay", System.Data.SqlDbType.Date).Value = tuNgay.Date;
            cmd.Parameters.Add("@iDenNgay", System.Data.SqlDbType.Date).Value = denNgay.Date;
            // 12/12/2026 — phân trang ở máy chủ (SP bản 3): chỉ gửi tham số khi có giá trị → SP bản 2 (chưa chạy bản 3) vẫn gọi được kiểu cũ
            if (nhanSuId.HasValue && nhanSuId.Value != Guid.Empty) cmd.Parameters.AddWithValue("@iNhanSuId", nhanSuId.Value);
            if (trang.HasValue) { cmd.Parameters.AddWithValue("@iTrang", trang.Value); cmd.Parameters.AddWithValue("@iCo", co ?? 50); }
            if (trang.HasValue && !string.IsNullOrWhiteSpace(tim)) cmd.Parameters.Add("@iTim", System.Data.SqlDbType.NVarChar, 100).Value = tim.Trim().Length > 100 ? tim.Trim().Substring(0, 100) : tim.Trim();
            var ds = new List<Dictionary<string, object?>>();
            using (var rd = cmd.ExecuteReader())
                while (rd.Read())
                {
                    var d = new Dictionary<string, object?>(rd.FieldCount);
                    for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                    ds.Add(d);
                }
            return Newtonsoft.Json.JsonConvert.SerializeObject(ds, new Newtonsoft.Json.JsonSerializerSettings { DateFormatString = "yyyy-MM-dd" });
        }

        private SqlConnection? MoKetNoiCc()
        {
            var sv = _contextAccessor.HttpContext?.RequestServices;
            var enc = sv?.GetService(typeof(ENCRYPT.IEncryptDecrypt)) as ENCRYPT.IEncryptDecrypt;
            var cfg = sv?.GetService(typeof(Microsoft.Extensions.Configuration.IConfiguration)) as Microsoft.Extensions.Configuration.IConfiguration;
            if (enc == null || cfg == null) return null;
            var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(Microsoft.Extensions.Configuration.ConfigurationExtensions.GetConnectionString(cfg, "DatabaseContext")));
            cn.Open(); return cn;
        }

        /// <summary>
        /// 06/12/2026 — dòng đã lưu đang có số (giờ / OT / sản lượng &gt; 0) mà lần lưu này về 0/trống, và còn tệp KT_DINHKEM 'CCCV' hiệu lực → (Id, tên công việc, số tệp).
        /// Lỗi đọc → coi như không có (không chặn).
        /// </summary>
        private List<(Guid Id, string Ten, int SoTep)> DongXoaSoConTep(IEnumerable<PostChamCongNhanSuDuAn_CongViecRequest> congViecs)
        {
            var kq = new List<(Guid Id, string Ten, int SoTep)>();
            if (congViecs == null) return kq;
            var ids = new List<Guid>();
            foreach (var d in congViecs)
            {
                if (d.Id == Guid.Empty) continue;
                if ((d.TGian ?? 0d) > 0 || (d.OT_TGian ?? 0d) > 0 || (d.KLuong ?? 0d) > 0 || (d.OT_KLuong ?? 0d) > 0) continue;
                var id = d.Id;
                var cu = _unitOfWork.GetRepository<CHAMCONGNHANSUCHINHLY_CONGVIEC>().Find(x => x.Id == id && !x.IsDeleted);
                if (cu == null) continue;
                if ((cu.TGian ?? 0d) > 0 || (cu.OT_TGian ?? 0d) > 0 || (cu.KLuong ?? 0d) > 0 || (cu.OT_KLuong ?? 0d) > 0) ids.Add(id);
            }
            if (ids.Count == 0) return kq;
            try
            {
                using var cn = MoKetNoiCc(); if (cn == null) return kq;
                using var cmd = new SqlCommand(@"
IF OBJECT_ID('dbo.KT_DINHKEM') IS NULL RETURN;
SELECT x.Id, ISNULL(c.TenGoi, N'(công việc)'), COUNT(*)
FROM OPENJSON(@j) WITH (Id UNIQUEIDENTIFIER '$') x
JOIN dbo.KT_DINHKEM k ON k.RefType = 'CCCV' AND k.RefId = x.Id AND ISNULL(k.IsDeleted, 0) = 0
LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = x.Id
LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = v.CongViecId
GROUP BY x.Id, c.TenGoi;", cn) { CommandTimeout = 60 };
                cmd.Parameters.AddWithValue("@j", Newtonsoft.Json.JsonConvert.SerializeObject(ids));
                using var rd = cmd.ExecuteReader();
                while (rd.Read()) kq.Add((rd.GetGuid(0), "«" + Convert.ToString(rd[1]) + "»", Convert.ToInt32(rd[2])));
            }
            catch { }
            return kq;
        }

        /// <summary>06/12/2026 — xoá mềm chứng từ CCCV của các dòng (khi xoá số đã xác nhận / xoá dòng chấm công). Phục hồi: đặt lại IsDeleted = 0 theo NgayXoa/NguoiXoa.</summary>
        private void XoaMemChungTu(IEnumerable<Guid>? dongIds)
        {
            var ids = dongIds?.Where(x => x != Guid.Empty).Distinct().ToList();
            if (ids == null || ids.Count == 0) return;
            try
            {
                using var cn = MoKetNoiCc(); if (cn == null) return;
                using var cmd = new SqlCommand(@"
IF OBJECT_ID('dbo.KT_DINHKEM') IS NULL RETURN;
UPDATE k SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @ng
FROM dbo.KT_DINHKEM k JOIN OPENJSON(@j) WITH (Id UNIQUEIDENTIFIER '$') x ON k.RefId = x.Id
WHERE k.RefType = 'CCCV' AND ISNULL(k.IsDeleted, 0) = 0;", cn) { CommandTimeout = 60 };
                cmd.Parameters.AddWithValue("@j", Newtonsoft.Json.JsonConvert.SerializeObject(ids));
                cmd.Parameters.AddWithValue("@ng", (object?)_contextAccessor.HttpContext?.User?.Identity?.Name ?? "system");
                cmd.ExecuteNonQuery();
            }
            catch { }
        }

        private List<string> ThieuChungTuBatBuoc(IEnumerable<PostChamCongNhanSuDuAn_CongViecRequest> congViecs)
        {
            var ketQua = new List<string>();
            if (congViecs == null) return ketQua;
            var canKiem = new List<object>();
            foreach (var d in congViecs)
            {
                double tg = d.TGian ?? 0d, ot = d.OT_TGian ?? 0d, kl = d.KLuong ?? 0d, okl = d.OT_KLuong ?? 0d;
                if (tg <= 0 && ot <= 0 && kl <= 0 && okl <= 0) continue;
                var id = d.Id; var cvId = d.CongViecId;
                if (cvId == null) continue;
                var cu = id == Guid.Empty ? null : _unitOfWork.GetRepository<CHAMCONGNHANSUCHINHLY_CONGVIEC>().Find(x => x.Id == id && !x.IsDeleted);
                bool doi = cu == null || (cu.TGian ?? 0d) != tg || (cu.OT_TGian ?? 0d) != ot || (cu.KLuong ?? 0d) != kl || (cu.OT_KLuong ?? 0d) != okl
                           || cu.MucCong != d.MucCong || cu.DonVi != d.DonVi;
                if (doi) canKiem.Add(new { Id = id, Cv = cvId.Value });
            }
            if (canKiem.Count == 0) return ketQua;
            try
            {
                var sv = _contextAccessor.HttpContext?.RequestServices;
                var enc = sv?.GetService(typeof(ENCRYPT.IEncryptDecrypt)) as ENCRYPT.IEncryptDecrypt;
                var cfg = sv?.GetService(typeof(Microsoft.Extensions.Configuration.IConfiguration)) as Microsoft.Extensions.Configuration.IConfiguration;
                if (enc == null || cfg == null) return ketQua;
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(Microsoft.Extensions.Configuration.ConfigurationExtensions.GetConnectionString(cfg, "DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand(@"
IF OBJECT_ID('dbo.DM_CONGVIEC_QUYDOI') IS NULL OR OBJECT_ID('dbo.KT_DINHKEM') IS NULL RETURN;
SELECT DISTINCT c.TenGoi
FROM OPENJSON(@j) WITH (Id UNIQUEIDENTIFIER '$.Id', Cv UNIQUEIDENTIFIER '$.Cv') x
JOIN dbo.DM_CONGVIEC_QUYDOI q ON q.CongViecId = x.Cv AND q.ChungTu = 2
JOIN dbo.DM_CONGVIEC c ON c.Id = x.Cv
WHERE NOT EXISTS (SELECT 1 FROM dbo.KT_DINHKEM k WHERE k.RefType = 'CCCV' AND k.RefId = x.Id AND ISNULL(k.IsDeleted, 0) = 0);", cn) { CommandTimeout = 60 };
                cmd.Parameters.AddWithValue("@j", Newtonsoft.Json.JsonConvert.SerializeObject(canKiem));
                using var rd = cmd.ExecuteReader();
                while (rd.Read()) ketQua.Add("«" + Convert.ToString(rd[0]) + "»");
            }
            catch { /* lỗi đọc → không chặn lưu */ }
            return ketQua;
        }

        private void ApDungQuyDoi(Guid? chamCongId, Guid? duAnId, double? heSoOT, double? heSoCN)
        {
            if (chamCongId == null || chamCongId == Guid.Empty) return;
            try
            {
                var sv = _contextAccessor.HttpContext?.RequestServices;
                var enc = sv?.GetService(typeof(ENCRYPT.IEncryptDecrypt)) as ENCRYPT.IEncryptDecrypt;
                var cfg = sv?.GetService(typeof(Microsoft.Extensions.Configuration.IConfiguration)) as Microsoft.Extensions.Configuration.IConfiguration;
                if (enc == null || cfg == null) return;
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(Microsoft.Extensions.Configuration.ConfigurationExtensions.GetConnectionString(cfg, "DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand(@"
IF OBJECT_ID('dbo.fn_CL_QuyDoi') IS NULL RETURN;
UPDATE v SET v.ThanhTien = q.ThanhTien
FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v
JOIN dbo.CHAMCONGNHANSUCHINHLY cc ON cc.Id = v.ChamCongId
LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = v.CongViecId
CROSS APPLY dbo.fn_CL_QuyDoi(v.CongViecId, c.LoaiChamCongId, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong, v.DonVi, v.DonVi_GioCong, v.MucCong, cc.NgayChamCong, @hsOT, @hsCN, v.TienThuongThem, v.ThanhTien) q
WHERE v.ChamCongId = @cc AND v.IsDeleted <> 1 AND q.Cach NOT IN ('GIO', 'SANLUONG', 'KHOANDUAN') AND ABS(ISNULL(v.ThanhTien, 0) - ISNULL(q.ThanhTien, 0)) >= 0.005;
IF @da IS NOT NULL AND OBJECT_ID('dbo.sp_CL_QuyDoi_KhoanDuAn') IS NOT NULL
   AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v JOIN dbo.DM_CONGVIEC_QUYDOI q ON q.CongViecId = v.CongViecId AND q.Cach = 'KHOANDUAN' WHERE v.ChamCongId = @cc)
    EXEC dbo.sp_CL_QuyDoi_KhoanDuAn @da, @u;", cn) { CommandTimeout = 120 };
                cmd.Parameters.AddWithValue("@cc", chamCongId.Value);
                cmd.Parameters.AddWithValue("@da", (object?)duAnId ?? DBNull.Value);
                cmd.Parameters.AddWithValue("@hsOT", (object?)heSoOT ?? DBNull.Value);
                cmd.Parameters.AddWithValue("@hsCN", (object?)heSoCN ?? DBNull.Value);
                cmd.Parameters.AddWithValue("@u", _contextAccessor.HttpContext?.User?.Identity?.Name ?? "chamcong");
                cmd.ExecuteNonQuery();
            }
            catch { /* không chặn lưu chấm công */ }
        }
        public BaseResponse<string> DeleteList(List<GetThongTinChamCongPost> request)
        {
            var response = new BaseResponse<string>();
            try
            {

                var dongDaXoa = new List<Guid>();
                foreach (var data in request)
                {
                    var deleteItems = _unitOfWork
                        .GetRepository<ENTITIES.DBContent.CHAMCONGNHANSUCHINHLY>()
                        .GetAll(x =>
                            (data.DuAnId == null || x.DuAnId == data.DuAnId)
                            //&& x.PhongBanId == data.PhongBanId
                            && x.NoiLamViecId == data.NoiLamViecId
                            && x.NhanSuId == data.NhanSuId
                            && x.NgayChamCong.HasValue
                            && data.NgayChamCong.HasValue
                            && x.NgayChamCong.Value.Date == data.NgayChamCong.Value.Date
                            && !x.IsDeleted
                        ).ToList();

                    foreach (var deleteItem in deleteItems)
                    {
                        deleteItem.IsDeleted = true;
                        deleteItem.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        deleteItem.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONGNHANSUCHINHLY>()
                            .Update(deleteItem);

                        var deleteItemCongViec = _unitOfWork
                            .GetRepository<ENTITIES.DBContent.CHAMCONGNHANSUCHINHLY_CONGVIEC>()
                            .GetAll(x => x.ChamCongId == deleteItem.Id && !x.IsDeleted)
                            .ToList();

                        dongDaXoa.AddRange(deleteItemCongViec.Select(x => x.Id));   // 06/12/2026 — xoá mềm luôn chứng từ CCCV của dòng
                        foreach (var cv in deleteItemCongViec)
                        {
                            cv.IsDeleted = true;
                            cv.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                            cv.NgayXoa = DateTime.Now;

                            _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONGNHANSUCHINHLY_CONGVIEC>()
                                .Update(cv);
                        }
                    }
                }

                _unitOfWork.Commit();
                XoaMemChungTu(dongDaXoa);
                response.Data = string.Join(',', request);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        public BaseResponse<string> DeleteList_ChamCong(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {

                foreach (var id in request.Ids)
                {
                    var deleteItem = _unitOfWork
                        .GetRepository<ENTITIES.DBContent.CHAMCONGNHANSUCHINHLY_CONGVIEC>().Find(x => x.Id == id && !x.IsDeleted);
                    if (deleteItem != null)
                    {
                        deleteItem.IsDeleted = true;
                        deleteItem.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        deleteItem.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.CHAMCONGNHANSUCHINHLY_CONGVIEC>()
                            .Update(deleteItem);
                    }
                    else
                    {
                        response.Error = true;
                        response.Message = "Công việc chưa được chấm công!";
                    }
                }

                _unitOfWork.Commit();
                XoaMemChungTu(request.Ids);   // 06/12/2026 — xoá dòng chấm công → xoá mềm luôn chứng từ CCCV của dòng
                response.Data = string.Join(',', request);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<List<MODELBangChamCong>> BangChamCongExport(GetThongTinChamCongRequest request)
        {
            BaseResponse<List<MODELBangChamCong>> response = new BaseResponse<List<MODELBangChamCong>>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iThang", request.NgayChamCong.HasValue ? request.NgayChamCong : DBNull.Value),
                    new SqlParameter("@iNoiLamViecId", request.NoiLamViecId.HasValue ? request.NoiLamViecId : DBNull.Value),
                    new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                };

                var model = _unitOfWork.GetRepository<MODELBangChamCong>().ExcuteStoredProcedure("sp_CHAMCONGNHANSUCHINHLY_BANGCHAMCONG_Export", parameters).ToList();

                if (model == null)
                {
                    throw new Exception("Không tìm thấy phiếu");
                }

                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<List<MODELCombobox>> GetListDuAnByNhanSuChinhLyId_Combobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_DUANBYNHANSUCHINHLYID_GetListAllCombobox").ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.Text,
                Value = x.Value,
            }).OrderBy(x => x.Text).ToList();
            // 10/12/2026: StatusCode = "CHUAKETTHUC" → bỏ dự án đã kết thúc (TrangThaiDuAnId = 6, hoặc chưa gán trạng thái mà ngừng hoạt động — như trạng thái hiệu lực màn Quản lý dự án)
            if (string.Equals(request?.StatusCode, "CHUAKETTHUC", StringComparison.OrdinalIgnoreCase))
            {
                var ketThuc = new HashSet<string>(_unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                    .GetAll(x => !x.IsDeleted && (x.TrangThaiDuAnId == 6 || x.TrangThaiDuAnId == 9 || ((x.TrangThaiDuAnId == null || x.TrangThaiDuAnId < 1 || x.TrangThaiDuAnId > 9) && !x.IsActived)))
                    .Select(x => x.Id.ToString()).ToList(), StringComparer.OrdinalIgnoreCase);
                response.Data = response.Data.Where(x => x.Value == null || !ketThuc.Contains(x.Value)).ToList();
            }

            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetListNoiLamViecByDuAnId_Combobox(GetByIdRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_NOILAMVIECBYDUAN_GetListAllCombobox", new[]
            {
                new SqlParameter("@iDuAnId", request.Id),
            }).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.Text,
                Value = x.Value,
            }).OrderBy(x => x.Text).ToList();

            return response;
        }

        /// <summary>04/12/2026: mốc áp quy tắc tiền thống nhất với sổ SHSL — PHẢI trùng dbo.fn_CL_QuyTacTien_TuNgay() (DOCUMENTS/ChamCong/BM12/quytac_tien_thongnhat_04-12.sql)</summary>
        public static readonly DateTime QUY_TAC_TU_NGAY = new DateTime(2026, 12, 4);

        /// <summary>
        /// Thành tiền một dòng chấm công lao động — CÙNG QUY TẮC với sổ SHSL (file BM12 «CP NC chi tiet / CN»):
        /// việc theo giờ (LoaiChamCongId 1 = CC): giờ / giờ công của dòng (mặc định 8) × mức công; theo sản lượng (2 = NS): khối lượng / định mức × mức công;
        /// phần OT × hệ số OT, OT ngày chủ nhật × hệ số CN (null = 1,3 như file). Ngày chấm công trước QUY_TAC_TU_NGAY: giữ cách cũ (OT = giá thường).
        /// </summary>
        public static double TinhThanhTien(
            int? loaiChamCongId,
            double? tgian,
            double? otTgian,
            double? mucCong,
            double? kluong,
            double? otKLuong,
            double? kLuongTinhDonGia,
            double? tienThuongThem,
            DateTime? ngayChamCong = null,
            double? heSoOT = null,
            double? heSoCN = null,
            double? gioCong = null   // 05/12/2026: giờ công / ngày của dòng (cột «Giờ công»), trống / 0 = 8
        )
        {
            double mucCongValue = mucCong ?? 0d;
            double thoiGian = tgian ?? 0d;
            double otThoiGian = otTgian ?? 0d;
            double khoiLuong = kluong ?? 0d;
            double otKhoiLuong = otKLuong ?? 0d;
            double khoiLuongTinhDonGia = kLuongTinhDonGia ?? 0d;
            double thuongThem = tienThuongThem ?? 0d;

            // hệ số phần OT: trước mốc = 1 (cách cũ); từ mốc: chủ nhật dùng hệ số CN, ngày khác hệ số OT
            double heSo = 1d;
            if (ngayChamCong.HasValue && ngayChamCong.Value.Date >= QUY_TAC_TU_NGAY)
                heSo = ngayChamCong.Value.DayOfWeek == DayOfWeek.Sunday ? (heSoCN ?? 1.3d) : (heSoOT ?? 1.3d);

            double thanhTien = 0d;

            switch (loaiChamCongId ?? 1)
            {
                case 1:
                    double gioNgay = (gioCong ?? 0d) > 0d ? gioCong.Value : 8d;
                    thanhTien = thoiGian * (mucCongValue / gioNgay) + otThoiGian * (mucCongValue / gioNgay) * heSo;
                    break;

                case 2:
                    double donGia = khoiLuongTinhDonGia > 0d
                        ? mucCongValue / khoiLuongTinhDonGia
                        : 0d;

                    thanhTien = (khoiLuong * donGia)
                              + (otKhoiLuong * donGia) * heSo;
                    break;
            }

            return Math.Round(thanhTien + thuongThem, 2);
        }
    }
}
