using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.DUAN.PHANHOI.Requests;
using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using MODELS.HETHONG.TAIKHOAN.Requests;
using Newtonsoft.Json;
namespace FE.Controllers.DUAN
{
    public class QuanLyCongViecProController : BaseController<QuanLyCongViecProController>
    {
        private readonly IHttpContextAccessor _contextAccessor;

        public QuanLyCongViecProController(IHttpContextAccessor contextAccessor)
        {
            _contextAccessor = contextAccessor;
        }

        public IActionResult Index(Guid? duAnId = null, Guid? congViecId = null)
        {
            var chanDong = ChanTheoDong("quanlycongviecprocontroller"); if (chanDong != null) return chanDong;   // 12/12/2026: dòng SYS_MENU riêng — admin phân quyền (sysmenu_dich_link_12-12.sql)
            ViewBag.DuAnId = duAnId;
            ViewBag.CongViecId = congViecId;




            var user = _contextAccessor.HttpContext.User.Identity.Name;

            ///
            ResponseData responseUser = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result = new MODELTaiKhoan();
            if (responseUser.Status)
            {
                result = JsonConvert.DeserializeObject<MODELTaiKhoan>(responseUser.Data.ToString());
            }


            ResponseData responseTP = this.PostAPI(URL_API.TAIKHOAN_ISTRUONGPHONG, new GetAllRequest());

            ViewBag.IsTruongPhong = responseTP.Data;
            ViewBag.UserId = result?.Id;
            ViewBag.UserName = user;
            ViewBag.IsCEO = CeoHoacCo("qlcv_giaoviectoancongtycontroller");   // 12/12/2026 P1-1
            return View("~/Views/DuAn/QuanLyCongViecPro/Index.cshtml", GetPhanQuyen());
        }

        // sb-kanban-pro: bảng Kanban đầy đủ (giống TrangThaiCongViec) nhúng vào tab "Kanban" của Quản lý công việc.
        // Trả partial (không layout, không thanh tab) — cùng dữ liệu người dùng như Index.
        public IActionResult KanbanTab(Guid? duAnId = null)
        {
            Index(duAnId, null);
            ViewBag.ChiPhan = true;
            return PartialView("~/Views/DuAn/QuanLyCongViecPro/Index.cshtml", GetPhanQuyen());
        }
        #region kanban v2
        [HttpPost]
        public IActionResult GetBoard([FromBody] KanbanBoardFilterRequest request)
        {
            List<KanbanBoardItemDto> data = new List<KanbanBoardItemDto>();

            ResponseData response = this.PostAPI(
                URL_API.QUANLYCONGVIEC_GetBoardAsync,
                request
            );

            if (response == null || !response.Status || response.Data == null)
            {
                return Json(new
                {
                    success = false,
                    message = response?.Message ?? "Không lấy được dữ liệu.",
                    items = new List<KanbanBoardItemDto>()
                });
            }

            data = JsonConvert.DeserializeObject<List<KanbanBoardItemDto>>(response.Data.ToString())
                   ?? new List<KanbanBoardItemDto>();

            ResponseData responseUser = this.PostAPI(
                URL_API.QUANLYCONGVIEC_GetCurrentUserCongViec,
                new GetAllRequest()
            );

            var currentUser = new CurrentUserContext();
            if (responseUser != null && responseUser.Status && responseUser.Data != null)
            {
                currentUser = JsonConvert.DeserializeObject<CurrentUserContext>(responseUser.Data.ToString())
                              ?? new CurrentUserContext();
            }

            var columns = new[]
            {
        new { TrangThaiId = 1, Title = "Mới" },
        new { TrangThaiId = 2, Title = "Đã giao" },
        new { TrangThaiId = 3, Title = "Đang làm" },
        new { TrangThaiId = 4, Title = "Test / Kiểm tra" },
        new { TrangThaiId = 5, Title = "Chờ xác nhận" },
        new { TrangThaiId = 6, Title = "Hoàn thành" },
        new { TrangThaiId = 7, Title = "Lỗi / Trả lại" },
        new { TrangThaiId = 8, Title = "Sửa lỗi" }
    };

            return Json(new
            {
                success = true,
                columns,
                items = data,
                currentUser
            });
        }
        //[HttpGet]
        //public IActionResult GetBoard([FromBody] KanbanBoardFilterRequest request)
        //{

        //    List<KanbanBoardItemDto> data = new List<KanbanBoardItemDto>();

        //    ResponseData response = this.PostAPI(
        //        URL_API.QUANLYCONGVIEC_GetBoardAsync,
        //       request
        //    );

        //    if (response == null || !response.Status || response.Data == null)
        //    {
        //        return Json(new
        //        {
        //            success = false,
        //            message = response?.Message ?? "Không lấy được dữ liệu.",
        //            data = new List<KanbanBoardItemDto>()
        //        });
        //    }

        //    data = JsonConvert.DeserializeObject<List<KanbanBoardItemDto>>(response.Data.ToString())
        //           ?? new List<KanbanBoardItemDto>();

        //    ResponseData responseUser = this.PostAPI(
        //       URL_API.QUANLYCONGVIEC_GetCurrentUserCongViec,
        //      new GetAllRequest()
        //   );
        //    var currentUser = JsonConvert.DeserializeObject<CurrentUserContext>(responseUser.Data.ToString())
        //          ?? new CurrentUserContext();

        //    var columns = new[]
        //    {
        //        new { TrangThaiId = 1, Title = "Mới" },
        //        new { TrangThaiId = 2, Title = "Đã giao" },
        //        new { TrangThaiId = 3, Title = "Đang làm" },
        //        new { TrangThaiId = 4, Title = "Test / Kiểm tra" },
        //        new { TrangThaiId = 5, Title = "Chờ xác nhận" },
        //        new { TrangThaiId = 6, Title = "Hoàn thành" },
        //        new { TrangThaiId = 7, Title = "Lỗi / Trả lại" },
        //        new { TrangThaiId = 8, Title = "Sửa lỗi" }
        //    };

        //    return Json(new
        //    {
        //        success = true,
        //        columns,
        //        items = data,
        //        currentUser = currentUser
        //    });
        //}
        [HttpGet]
        public IActionResult GetUsers(Guid? duAnId = null)
        {
            try
            {


                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GetUsersAsync, new { DuAnId = duAnId });
                var users = JsonConvert.DeserializeObject<List<KanbanUserDto>>(response.Data.ToString())
                 ?? new List<KanbanUserDto>();

                return Json(new { success = true, items = users });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }

        }
        [HttpGet]
        public IActionResult GetTaskDetail(Guid id)
        {
            try
            {
                ResponseData responseUser = this.PostAPI(
               URL_API.QUANLYCONGVIEC_GetCurrentUserCongViec,
              new GetAllRequest()
           );
                var currentUser = JsonConvert.DeserializeObject<CurrentUserContext>(responseUser.Data.ToString())
                      ?? new CurrentUserContext();


                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GetTaskDetailAsync, new GetByIdRequest { Id = id });
                var item = JsonConvert.DeserializeObject<KanbanTaskDetailDto>(response.Data.ToString())
                 ?? new KanbanTaskDetailDto();
                if (item == null) return NotFound(new { success = false, message = "Không tìm thấy công việc." });
                return Json(new { success = true, item });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }

        }

        [HttpPost]
        public IActionResult UpdateStatus([FromBody] UpdateTaskStatusRequest request)
        {
            ResponseData responseUser = this.PostAPI(
              URL_API.QUANLYCONGVIEC_GetCurrentUserCongViec,
             new GetAllRequest()
          );
            var currentUser = JsonConvert.DeserializeObject<CurrentUserContext>(responseUser.Data.ToString())
                  ?? new CurrentUserContext();

            ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_UpdateStatusAsync, request);

            return Ok(new { success = response.Status, message = response.Message });
        }


        [HttpPost]
        public IActionResult CreateChiTietTask([FromBody] CreateChiTietTaskRequest request)
        {
            ResponseData responseUser = this.PostAPI(
              URL_API.QUANLYCONGVIEC_GetCurrentUserCongViec,
             new GetAllRequest()
          );
            var currentUser = JsonConvert.DeserializeObject<CurrentUserContext>(responseUser.Data.ToString())
                  ?? new CurrentUserContext();

            ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_CreateChiTietTaskAsync, request);

            return Ok(new { success = response.Status, message = response.Message });
        }

        #endregion





        #region Kanban giao viec update new QuanLyCongViecPro
        [HttpGet]
        public IActionResult KanbanBoard(Guid? duAnId,
    string? keyword,
    Guid? nguoiThucHienId = null,
    Guid? nguoiKiemTraId = null,
    Guid? assignTo = null,
    Guid? congViecId = null,
    int? loaiHienThi = null,
    bool? isCompleted = null,
    int? trangThaiId = null,
    bool? showOpen = true,
    bool? showDone = false,
    int? nam = null,
    int? take = null)
        {
            // 02/12/2026: mỗi cột nạp 50 thẻ (nút «Xem thêm» tăng dần) — trước nạp tới 200 thẻ/cột (~865 thẻ, 3,6MB) nên rất chậm
            int soThe = take is > 0 and <= 1000 ? take.Value : 50;
            // ẩn cột Hoàn thành thì khỏi lấy thẻ hoàn thành ở máy chủ (trước vẫn lấy rồi mới lọc bỏ khi vẽ)
            if (isCompleted == null && showDone == false) isCompleted = false;
            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ViewBag.UserName = user;

            ///
            ResponseData responseUser = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result = new MODELTaiKhoan();
            if (responseUser.Status)
            {
                result = JsonConvert.DeserializeObject<MODELTaiKhoan>(responseUser.Data.ToString());
            }
            ViewBag.UserId = result?.Id;

            // 02/12/2026: bỏ lệnh lấy lãnh đạo (TAIKHOAN_GETLANHDAOBYUSERNAME) — kết quả không dùng ở bảng Kanban, tốn 1 lượt gọi BE mỗi lần nạp
            ResponseData responseTP = this.PostAPI(URL_API.TAIKHOAN_ISTRUONGPHONG, new GetAllRequest());

            ViewBag.IsTruongPhong = responseTP.Data;
            ViewBag.UserId = result?.Id;
            ViewBag.UserName = user;
            ViewBag.IsCEO = CeoHoacCo("qlcv_giaoviectoancongtycontroller");   // 12/12/2026 P1-1
            KanbanBoardVm data = new KanbanBoardVm();

            ResponseData response = this.PostAPI(
                URL_API.QUANLYCONGVIEC_GETKANBANBOARDASYNC,
                new PostKanban
                {
                    DuAnId = duAnId,
                    Keyword = keyword,
                    NguoiThucHienId = nguoiThucHienId,
                    NguoiKiemTraId = nguoiKiemTraId,
                    AssignTo = assignTo,
                    CongViecId = congViecId,
                    LoaiHienThi = loaiHienThi,
                    IsCompleted = isCompleted,
                    TrangThaiId = trangThaiId,
                    Nam = nam,
                    TakePerColumn = soThe
                }
            );

            if (response == null || !response.Status || response.Data == null)
            {
                return Json(new
                {
                    success = false,
                    message = response?.Message ?? "Không lấy được dữ liệu.",
                    data = new KanbanBoardVm()
                });
            }

            data = JsonConvert.DeserializeObject<KanbanBoardVm>(response.Data.ToString())
                   ?? new KanbanBoardVm();
            ViewBag.ShowOpen = showOpen ?? true;
            ViewBag.ShowDone = showDone ?? false;
            ViewBag.Take = soThe;

            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_KanbanBoard.cshtml", data);
        }

        #region PopupCongViec
        [HttpGet]
        public IActionResult PopupCongViec(Guid? id, Guid? duAnId)
        {
            var user = _contextAccessor.HttpContext.User.Identity.Name;


            ///
            ResponseData responseUser = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result = new MODELTaiKhoan();
            if (responseUser.Status)
            {
                result = JsonConvert.DeserializeObject<MODELTaiKhoan>(responseUser.Data.ToString());
            }


            ResponseData responseLanhDao = this.PostAPI(URL_API.TAIKHOAN_GETLANHDAOBYUSERNAME, new GetAllRequest { });
            ModelQuanLy resultql = new ModelQuanLy();
            if (responseLanhDao.Status)
            {
                resultql = JsonConvert.DeserializeObject<ModelQuanLy>(responseLanhDao.Data.ToString());
            }
            ResponseData responseTP = this.PostAPI(URL_API.TAIKHOAN_ISTRUONGPHONG, new GetAllRequest());

            ViewBag.UserName = user;
            ViewBag.UserId = result?.Id;
            ViewBag.IsTruongPhong = responseTP.Data;
            ViewBag.IsCEO = CeoHoacCo("qlcv_giaoviectoancongtycontroller");   // 12/12/2026 P1-1

            PostQuanLyCongViecRequest model = new PostQuanLyCongViecRequest();
            if (id == null)
            {
                model = new PostQuanLyCongViecRequest
                {
                    Id = Guid.Empty,
                    DuAnId = duAnId,
                    DuKienTuNgay = DateTime.Today,
                    DuKienDenNgay = DateTime.Today.AddDays(1),
                    NguoiThucHienId = result?.Id,
                    NguoiQuanLyId = resultql?.LanhDaoId,
                    NguoiKiemTraId = resultql?.LanhDaoId,
                    AssignTo = resultql?.LanhDaoId,
                    TrangThaiId = 1,
                    GioCongDuKien = 8,
                    IsRefresh = true,
                    IsXacNhan = false
                };

            }
            else
            {
                ResponseData response = this.PostAPI(
                    URL_API.QUANLYCONGVIEC_GetCongViecForEditAsync,
                    new { Id = id }
                );
                model = JsonConvert.DeserializeObject<PostQuanLyCongViecRequest>(response.Data.ToString())
                      ?? new PostQuanLyCongViecRequest
                      {
                          Id = Guid.Empty,
                          DuAnId = duAnId,
                          DuKienTuNgay = DateTime.Today,
                          DuKienDenNgay = DateTime.Today.AddDays(1),
                          NguoiThucHienId = result?.Id,
                          NguoiQuanLyId = resultql?.LanhDaoId,
                          NguoiKiemTraId = resultql?.LanhDaoId,
                          AssignTo = resultql?.LanhDaoId,
                          TrangThaiId = 1,
                          GioCongDuKien = 8,
                          IsRefresh = true,
                          IsXacNhan = false
                      };
            }





            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_PopupCongViec.cshtml", model);
        }



        [HttpPost]
        public IActionResult SaveCongViec(PostQuanLyCongViecRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_SaveCongViecAsync, request);
                return Json(new
                {
                    Success = response.Status,   // trạng thái API
                    Data = response.Data,        // true/false nghiệp vụ
                    Message = response.Data
                });

            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }
        #endregion


        #region MoLaiCongViec
        [HttpPost]
        public IActionResult MoLaiCongViec(Guid? id, string? itemType)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_MOLAICONGVIEC, new PostMoLaiCongViec { Id = id, ItemType = itemType });
                return Json(new
                {
                    Success = response.Status,   // trạng thái API
                    Data = response.Data,        // true/false nghiệp vụ
                    Message = response.Data
                });

            }
            catch (Exception ex)
            {
                string message = "Lỗi mo lai cv: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }
        #endregion

        #region PopupChuyenNguoi
        public IActionResult PopupChuyenNguoi(
    Guid? id,
    int? nextTrangThaiId,
    string? mode,
    string? itemType,
    Guid? chiTietId,
    Guid? loiId,
    Guid? duAnId)
        {
            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ViewBag.UserName = user;

            ResponseData responseUser = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result = new MODELTaiKhoan();
            if (responseUser.Status)
            {
                result = JsonConvert.DeserializeObject<MODELTaiKhoan>(responseUser.Data.ToString());
            }
            ViewBag.UserId = result?.Id;


            ResponseData responseTP = this.PostAPI(URL_API.TAIKHOAN_ISTRUONGPHONG, new GetAllRequest());

            ViewBag.IsTruongPhong = responseTP.Data;


            ViewBag.IsCEO = CeoHoacCo("qlcv_giaoviectoancongtycontroller");   // 12/12/2026 P1-1
            var model = new PostChuyenNguoiPopupRequest
            {
                Id = id,
                NextTrangThaiId = nextTrangThaiId,
                Mode = mode,
                ItemType = itemType,
                ChiTietId = chiTietId,
                LoiId = loiId,
                DuAnId = duAnId
            };

            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_PopupChuyenNguoiNew.cshtml", model);
        }
        #endregion
        #region MoveStatus
        [HttpPost]
        public IActionResult MoveStatus(Guid id, int trangThaiId, Guid? assignTo, string? mode, string? itemType)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_MOVESTATUS, new PostMoveStatus
                {
                    Id = id,
                    ItemType = itemType,
                    TrangThaiId = trangThaiId,
                    AssignTo = assignTo,
                    Mode = mode
                });
                return Json(new
                {
                    Success = response.Status,   // trạng thái API
                    Data = response.Data,        // true/false nghiệp vụ
                    Message = response.Data
                });

            }
            catch (Exception ex)
            {
                string message = "Lỗi mo lai cv: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }
        #endregion


        #region MoveStatusLoi
        [HttpPost]
        public IActionResult MoveStatusLoi(MoveStatusLoiRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_MOVESTATUSLOI, request);
                return Json(new
                {
                    Success = response.Status,   // trạng thái API
                    Data = response.Data,        // true/false nghiệp vụ
                    Message = response.Data
                });

            }
            catch (Exception ex)
            {
                string message = "Lỗi mo lai cv: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }
        #endregion
        #region HoanThanhViecChinh
        [HttpPost]
        public IActionResult HoanThanhViecChinh(Guid? id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_HOANTHANHVIECCHINH, new { Id = id });
                return Json(new
                {
                    Success = response.Status,   // trạng thái API
                    Data = response.Data,        // true/false nghiệp vụ
                    Message = response.Data
                });

            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }
        #endregion

        [HttpPost]
        public IActionResult DuyetViecChiTiet(Guid? id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_DuyetViecChiTietAsync, new { Id = id });
                return Json(new { Success = response.Data, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }


        [HttpPost]
        public IActionResult XoaViecChiTiet(Guid? id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_XoaViecChiTietAsync, new { Id = id });
                return Json(new { Success = response.Data, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }

        [HttpPost]
        public IActionResult KetThucCongViec(Guid? id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_KetThucCongViecAsync, new { Id = id });
                return Json(new { Success = response.Data, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi kết thúc thông tin: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }

        [HttpPost]
        public IActionResult XacNhanNhanh(Guid? id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_XACNHANNHAN, new { Id = id });
                return Json(new { Success = response.Data, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi kết thúc thông tin: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }

        #region Báo cáo kết quả test
        public IActionResult BaoCaoKetQuaTest(Guid? id)
        {

            PostQuanLyCongViec_LoiRequest data = new PostQuanLyCongViec_LoiRequest();

            ResponseData response = this.PostAPI(
                URL_API.QUANLYCONGVIEC_LOI_GETBYPOST,
                new
                {
                    Id = id
                }
            );

            if (response == null || !response.Status || response.Data == null)
            {
                return Json(new
                {
                    success = false,
                    message = response?.Message ?? "Không lấy được dữ liệu.",
                    data = new PostQuanLyCongViec_LoiRequest()
                });
            }

            data = JsonConvert.DeserializeObject<PostQuanLyCongViec_LoiRequest>(response.Data.ToString())
                   ?? new PostQuanLyCongViec_LoiRequest();



            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_PopupTest.cshtml", data);
        }

        [HttpPost]
        public IActionResult SaveKetQuaTest(PostQuanLyCongViec_LoiRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_SAVEKETQUATEST, request);
                return Json(new
                {
                    Success = response.Data,
                    Message = response.Message,
                    Data = response.Data
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    Success = false,
                    Message = "Lỗi lưu  kết quả test: " + ex.Message,
                    Data = false
                });
            }
        }
        #endregion

        #region Chuyen nguoi test
        public IActionResult PopupChuyenNguoiTest(Guid? congViecId, Guid? chiTietCongViecId)
        {
            var model = new PostChuyenNguoiTestRequest
            {
                CongViecId = congViecId,
                ChiTietCongViecId = chiTietCongViecId,
                TrangThaiId = 4,
                NgayChuyenTest = DateTime.Now
            };

            if (chiTietCongViecId.HasValue && chiTietCongViecId != Guid.Empty)
            {
                ResponseData response = this.PostAPI(
                    URL_API.QUANLICONGVIEC_CHITIET_GETBYPOST,
                    new { Id = chiTietCongViecId }
                );

                var chiTiet = JsonConvert.DeserializeObject<PostQuanLiCongViec_ChiTietRequest>(response.Data?.ToString() ?? "");
                if (chiTiet != null)
                {
                    model.TenCongViecCon = chiTiet.TenCongViecCon;
                    model.CongViecId = chiTiet.CongViecId;
                }
            }

            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_PopupChuyenNguoiTest.cshtml", model);
        }





        [HttpPost]
        public IActionResult SaveChuyenNguoiTest(PostChuyenNguoiTestRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_CHUYENNGUOITEST, request);
                return Json(new
                {
                    Success = response.Data,
                    Message = response.Message,
                    Data = response.Data
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    Success = false,
                    Message = "Lỗi chuyển người test: " + ex.Message,
                    Data = false
                });
            }
        }




        public IActionResult TraLoiTest(Guid? LoiId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_TRALOITEST, new { Id = LoiId });
                return Json(new { Success = response.Data, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi TRẢ LỜI TEST: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }
        #endregion

        #region PopupPassTest
        public IActionResult PopupPassTest(Guid? loiId)
        {

            ResponseData response = this.PostAPI(
                                URL_API.QUANLYCONGVIEC_LOI_GETBYPOST,
                                new { Id = loiId }
                            );


            var data = JsonConvert.DeserializeObject<PostQuanLyCongViec_LoiRequest>(response.Data.ToString())
                 ?? new PostQuanLyCongViec_LoiRequest();
            var model = new PassTestRequest
            {
                LoiId = data.Id,
                CongViecId = data.CongViecId,
                ChiTietCongViecId = data.ChiTietCongViecId,
                GhiChu = data.GhiChu,
                TenCongViec = data.TenCongViec,
                TenCongViecCon = data.TenCongViecCon,
                MoTa = data.MoTa,
                TenGoi = data.TenGoi,
                YeuCauTest = data.YeuCauTest,
                SoGioTest = data.SoGioTest
            };

            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_PassTest.cshtml", model);
        }
        [HttpPost]
        public IActionResult PassTest(PassTestRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_PASSTEST, param);
                return Json(new { Success = response.Data, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi PASS TEST: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }
        #endregion

        #region PopupGuiTest
        public IActionResult PopupGuiTest(Guid? congViecId, Guid? chiTietCongViecId)
        {

            var model = new PostChuyenNguoiTestRequest
            {
                CongViecId = congViecId,
                ChiTietCongViecId = chiTietCongViecId,
                TrangThaiId = 4,
                NgayChuyenTest = DateTime.Now
            };

            if (chiTietCongViecId.HasValue && chiTietCongViecId != Guid.Empty)
            {
                ResponseData response = this.PostAPI(
                    URL_API.QUANLICONGVIEC_CHITIET_GETBYPOST,
                    new { Id = chiTietCongViecId }
                );
                ResponseData responseLanhDao = this.PostAPI(URL_API.TAIKHOAN_GETLANHDAOBYUSERNAME, new GetAllRequest { });
                ModelQuanLy resultql = new ModelQuanLy();
                if (responseLanhDao.Status)
                {
                    resultql = JsonConvert.DeserializeObject<ModelQuanLy>(responseLanhDao.Data.ToString());
                }

                var chiTiet = JsonConvert.DeserializeObject<PostQuanLiCongViec_ChiTietRequest>(response.Data?.ToString() ?? "");
                if (chiTiet != null)
                {
                    model.TenCongViecCon = chiTiet.TenCongViecCon;
                    model.CongViecId = chiTiet.CongViecId;
                    model.TenCongViec = chiTiet.TenCongViec;
                    model.NguoiKiemTraId = resultql?.LanhDaoId;

                }
            }

            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_GuiTest.cshtml", model);
        }
        [HttpPost]
        public IActionResult GuiTest(PostChuyenNguoiTestRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GUITEST, param);
                return Json(new { Success = response.Data, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi GUI TEST: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }
        #endregion

        #region CapNhatFix
        public IActionResult GetFixInfo(Guid? loiId)
        {
            var response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETFIXINFO, new { Id = loiId });
            var result = JsonConvert.DeserializeObject<FixInfoDto>(response.Data.ToString());
            return Json(result);
        }

        [HttpPost]
        public IActionResult CapNhatFix(PostCapNhatFixRequest request)
        {
            try
            {


                var response = PostAPI(URL_API.QUANLYCONGVIEC_CAPNHATFIX, request);

                return Json(new { success = response.Status, message = response.Message });
            }
            catch (Exception ex)
            {
                return Json(new { success = false, message = ex.Message });
            }
        }

        [HttpPost]
        public IActionResult GuiLaiTest(Guid id)
        {
            try
            {


                var response = PostAPI(URL_API.QUANLYCONGVIEC_GUILAITEST, new { Id = id });

                return Json(new { success = response.Status, message = response.Message });
            }
            catch (Exception ex)
            {
                return Json(new { success = false, message = ex.Message });
            }
        }
        #endregion

        #region PopupBatDauCongViec
        public IActionResult PopupBatDauCongViec(Guid? id)
        {

            var model = new BatDauCongViecRequest
            {
                CongViecId = id,
                ThucTeTuNgay = DateTime.Now
            };
            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_BatDauCongViec.cshtml", model);
        }
        [HttpPost]
        public IActionResult BatDauCongViec(BatDauCongViecRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_BATDAUCONGVIEC, param);
                return Json(new { Success = response.Data, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi Bắt đầu công việc: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }
        #endregion


        #region PopupGiaoViec
        public IActionResult PopupGiaoViec(Guid? id)
        {

            var model = new GiaoViecRequest
            {
                CongViecId = id,

            };
            PostQuanLyCongViecRequest obj = new();

            ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETBYPOST, new { Id = id });

            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<PostQuanLyCongViecRequest>(response.Data.ToString());
                model.DuAnId = obj.DuAnId;
                model.TenCongViec = obj.TenCongViec;
                model.TenDuAn = obj.TenDuAn;
                model.DuKienDenNgay = obj.DuKienDenNgay;
                model.DuKienTuNgay = obj.DuKienTuNgay;
                model.NguoiThucHienId = obj.NguoiThucHienId;
                model.NguoiKiemTraId = obj.NguoiKiemTraId;
                model.AssignTo = obj.AssignTo;
                model.GhiChu = obj.GhiChu;
                model.GioCongDuKien = (decimal)(obj?.GioCongDuKien ?? 1);
            }
            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ViewBag.UserName = user;

            ResponseData responseUser = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result = new MODELTaiKhoan();
            if (responseUser.Status)
            {
                result = JsonConvert.DeserializeObject<MODELTaiKhoan>(responseUser.Data.ToString());
            }
            ViewBag.UserId = result?.Id;


            ResponseData responseTP = this.PostAPI(URL_API.TAIKHOAN_ISTRUONGPHONG, new GetAllRequest());

            ViewBag.IsTruongPhong = responseTP.Data;


            ViewBag.IsCEO = CeoHoacCo("qlcv_giaoviectoancongtycontroller");   // 12/12/2026 P1-1
            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_GiaoViec.cshtml", model);
        }
        [HttpPost]
        public IActionResult GiaoViec(GiaoViecRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GIAOVIEC, param);
                return Json(new { Success = response.Data, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi giao việc: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }
        #endregion


        #region PopupBaoCaoTestLoi
        public IActionResult PopupBaoCaoTestLoi(Guid? congViecId, Guid? chiTietCongViecId)
        {
            var model = new PostQuanLyCongViec_LoiRequest
            {
                CongViecId = congViecId,
                ChiTietCongViecId = chiTietCongViecId,
                TrangThaiXuLyId = 1
            };

            if (chiTietCongViecId.HasValue && chiTietCongViecId != Guid.Empty)
            {
                ResponseData response = this.PostAPI(
                    URL_API.QUANLICONGVIEC_CHITIET_GETBYPOST,
                    new { Id = chiTietCongViecId }
                );

                var chiTiet = JsonConvert.DeserializeObject<PostQuanLiCongViec_ChiTietRequest>(response.Data?.ToString() ?? "");
                if (chiTiet != null)
                {
                    model.TenCongViecCon = chiTiet.TenCongViecCon;
                    model.TenCongViec = chiTiet.TenCongViec;
                    model.CongViecId = chiTiet.CongViecId;
                }
            }

            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_PopupBaoCaoTestLoi.cshtml", model);
        }
        [HttpPost]
        public IActionResult SaveBaoCaoTestLoi(PostQuanLyCongViec_LoiRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_SAVEBAOCAOTESTLOI, request);
                return Json(new
                {
                    Success = response.Data,
                    Message = response.Message,
                    Data = response.Data
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    Success = false,
                    Message = "Lỗi lưu test: " + ex.Message,
                    Data = false
                });
            }
        }

        #endregion

        [HttpPost]
        public IActionResult XoaViecChinh(Guid? id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_XoaViecChinhAsync, new { Id = id });
                return Json(new { Success = response.Data, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = "false" });
            }

        }
        [HttpGet]
        public IActionResult PopupChiTiet(Guid? congViecId, Guid? id)
        {
            PostQuanLiCongViec_ChiTietRequest model = new PostQuanLiCongViec_ChiTietRequest();
            if (id == null || id == Guid.Empty)
            {
                model = new PostQuanLiCongViec_ChiTietRequest()
                {
                    CongViecId = congViecId,
                    NgayHoanThanh = DateTime.Today,
                    SoGioCong = 1,
                    TrangThaiId = 1,
                    Weight = 1,
                    Priority = 1,
                    ReturnCount = 0,
                    BlockedFlag = false
                };
            }
            else
            {
                ResponseData response = this.PostAPI(
                    URL_API.QUANLICONGVIEC_CHITIET_GETBYPOST,
                    new { Id = id }
                );
                IActionResult LoadError(string? message)
                {
                    var text = string.IsNullOrWhiteSpace(message)
                        ? "Không tải được công việc chi tiết. Vui lòng tải lại danh sách."
                        : message;
                    return Content($"<div class='alert alert-warning' role='alert'>{System.Net.WebUtility.HtmlEncode(text)}</div>", "text/html; charset=utf-8");
                }

                var json = response?.Data?.ToString();
                if (response?.Status != true || string.IsNullOrWhiteSpace(json))
                    return LoadError(response?.Message);

                try
                {
                    var existing = JsonConvert.DeserializeObject<PostQuanLiCongViec_ChiTietRequest>(json);
                    // GetByPost có thể trả mẫu tạo mới khi dòng đã bị xóa.
                    if (existing == null || existing.Id != id)
                        return LoadError("Không tìm thấy công việc chi tiết đã chọn.");
                    model = existing;
                }
                catch (Newtonsoft.Json.JsonException)
                {
                    return LoadError("Dữ liệu công việc chi tiết không hợp lệ.");
                }
            }
            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ViewBag.UserName = user;




            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_PopupChiTiet.cshtml", model);
        }

        [HttpPost]
        public IActionResult SaveChiTiet(PostQuanLiCongViec_ChiTietRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_SaveChiTietAsync, request);
                var saved = response?.Status == true && bool.TryParse(response.Data?.ToString(), out var ok) && ok;
                var message = response?.Message;
                if (!saved && string.IsNullOrWhiteSpace(message))
                    message = "Không lưu được công việc chi tiết. Vui lòng kiểm tra quyền và trạng thái công việc.";
                return Json(new { Success = saved, Message = message, Data = saved });
            }
            catch (Exception ex)
            {
                string message = "Lỗi lưu công việc chi tiết: " + ex.Message;
                return Json(new { Success = false, Message = message, Data = false });
            }

        }


        [HttpPost]
        public IActionResult MoveStatusDetail(Guid id, Guid? congViecId, int trangThaiId, Guid? assignTo, string? mode = null)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_MoveStatusDetail, new PostKanban
                {
                    Id = id,
                    CongViecId = congViecId,
                    TrangThaiId = trangThaiId,
                    AssignTo = assignTo,
                    Mode = mode
                });

                var data = JsonConvert.DeserializeObject<bool>(response.Data.ToString());
                return Json(new
                {
                    success = !response.Status,
                    message = response.Message,
                    data = data
                });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }

        }

        [HttpPost]
        public IActionResult MoveStatusMain(Guid id, Guid? congViecId, int trangThaiId, Guid? assignTo, string? mode = null)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_MoveStatusMain, new PostKanban
                {
                    Id = id,
                    CongViecId = congViecId,
                    TrangThaiId = trangThaiId,
                    AssignTo = assignTo,
                    Mode = mode
                });
                var data = JsonConvert.DeserializeObject<bool>(response.Data.ToString());
                return Json(new
                {
                    success = !response.Status,
                    message = response.Message,
                    data = data
                });

            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }

        }

        public ActionResult CayGiaoViec(Guid id)
        {
            PostQuanLyCongViecRequest obj = new();

            if (id != null)
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyCongViecRequest>(response.Data.ToString());
                    obj.IsEdit = false;
                }
            }

            return PartialView("~/Views/Shared/PartialTemplates/_CayGiaoViec.cshtml", id);
        }

        [HttpGet]
        public IActionResult PopupLoi(Guid congViecId, Guid chiTietCongViecId)
        {
            var model = new PostQuanLyCongViec_LoiRequest
            {
                CongViecId = congViecId,
                ChiTietCongViecId = chiTietCongViecId,
                NgayTest = DateTime.Now,
                NgayFix = DateTime.Now,
                SoGioTest = 1,
                SoGioFix = 1,
                IsCoLoi = true
            };

            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_PopupLoi.cshtml", model);
        }


        [HttpPost]
        public IActionResult SaveLoi(PostQuanLyCongViec_LoiRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_SaveLoiAsync, request);
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }

        }

        [HttpGet]
        public IActionResult TreeLuanChuyen(Guid? congViecId)
        {

            LuanChuyenTreeVm data = new LuanChuyenTreeVm();

            ResponseData response = this.PostAPI(
                URL_API.QUANLYCONGVIEC_GetLuanChuyenTreeAsync,
                new { congViecId = congViecId }
            );

            if (response == null || !response.Status || response.Data == null)
            {
                return Json(new
                {
                    success = false,
                    message = response?.Message ?? "Không lấy được dữ liệu.",
                    data = new LuanChuyenTreeVm()
                });
            }

            data = JsonConvert.DeserializeObject<LuanChuyenTreeVm>(response.Data.ToString())
                   ?? new LuanChuyenTreeVm();

            return PartialView("~/Views/DuAn/QuanLyCongViecPro/_TreeLuanChuyen.cshtml", data);
        }


        //[HttpPost]
        //public IActionResult MoveStatus(Guid id, int trangThaiId, Guid? assignTo)
        //{
        //    try
        //    {
        //        ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_MoveTaskStatusAsync, new { congViecId = id, trangThaiId = trangThaiId, assignTo = assignTo });
        //        return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
        //    }
        //    catch (Exception ex)
        //    {
        //        string message = "Lỗi xóa thông tin: " + ex.Message;
        //        return Json(new { IsSuccess = false, Message = message, Data = "" });
        //    }

        //}


        [HttpPost]
        public IActionResult Approve(Guid id, bool approved, bool isCEO = false, bool isTruongPhong = false)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_ApproveTaskAsync, new { congViecId = id, approved = approved, isCEO = isCEO, isTruongPhong = isTruongPhong });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }

        }


        [HttpPost]
        public IActionResult SavePhanHoi(PostPhanHoiRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_SavePhanHoiAsync, request);
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }

        }



        //[HttpGet]
        //public IActionResult PopupChuyenNguoi(Guid congViecId, int nextTrangThaiId)
        //{


        //    ViewBag.CongViecId = congViecId;
        //    ViewBag.NextTrangThaiId = nextTrangThaiId;
        //    return PartialView("~/Views/DuAn/QuanLyCongViecPro/_PopupChuyenNguoi.cshtml");
        //}

        #endregion
    }
}
