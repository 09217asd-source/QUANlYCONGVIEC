# SmartBee | Quy tắc triển khai một màn hình danh mục

**Mẫu đang có** — Chức vụ, mở bằng `/ChucVu/Index` trên FE. Hai dự án [FE](PROJECTBASE/FE/FE.csproj) và [BE](PROJECTBASE/BE/BE.csproj) khai báo `net8.0`. [Solution](PROJECTBASE/QUANLYDUAN.sln) nằm trong `PROJECTBASE`. Các liên kết bên dưới trỏ tới mã nguồn tại chỗ.

**Cách dùng** — Đọc mục 1 để đặt tên, mục 2 để tạo tệp, mục 3–5 để nối chức năng. Mục 6 là khuyến nghị khi viết mới. Mục 7 là các ca cần chạy sau khi triển khai. “Loại minh chứng” chỉ là ví dụ thay tên, chưa có màn hình hay bảng mới trong phạm vi tài liệu này.

```text
Trình duyệt (Razor + Kendo UI + jQuery)
  → FE MVC /ChucVu/GetList      nhận bộ lọc và tham số lưới
  → PostAPI qua URL_API         chuyển yêu cầu sang API
  → BE /api/chucvu/get-list     kiểm tra quyền và ModelState
  → ICHUCVUService.GetList      xử lý nghiệp vụ và đóng gói kết quả
  → IUnitOfWork                 gọi thủ tục phân trang hoặc repository EF Core
  → SQL Server                  trả dữ liệu và tổng số dòng
```

## 1. Đặt tên từ một tên nghiệp vụ

Viết tên tiếng Việt có dấu trên giao diện. Trong định danh, bỏ dấu và khoảng trắng. Phân biệt cách viết của thư mục, lớp và URL. Giữ nguyên cách viết `REPONSITORY`, `ExcuteStoredProcedure` và `IsActived` khi gọi thành phần sẵn có.

| Thành phần | Mẫu Chức vụ | Áp dụng cho Loại minh chứng |
|---|---|---|
| Controller FE và BE, mỗi bên một lớp | `ChucVuController` | `LoaiMinhChungController` |
| Thư mục Razor | `Views/DanhMuc/ChucVu` | `Views/DanhMuc/LoaiMinhChung` |
| Thư mục nghiệp vụ trong MODELS và REPONSITORY | `DANHMUC/CHUCVU` | `DANHMUC/LOAIMINHCHUNG` |
| Bảng và entity | `DM_CHUCVU` | `DM_LOAIMINHCHUNG` |
| Thủ tục phân trang | `sp_DM_CHUCVU_GetListPaging` | `sp_DM_LOAIMINHCHUNG_GetListPaging` |
| DTO đọc, DTO ô chọn | `MODELChucVu`, `MODELChucVuCombobox` | `MODELLoaiMinhChung`, `MODELLoaiMinhChungCombobox` |
| Request và validator | `PostChucVuRequest`, `PostChucVuRequestValidator` | `PostLoaiMinhChungRequest`, `PostLoaiMinhChungRequestValidator` |
| Interface và lớp thực thi | `ICHUCVUService`, `CHUCVUService` | `ILOAIMINHCHUNGService`, `LOAIMINHCHUNGService` |
| AutoMapper | `CHUCVUProfile` | `LOAIMINHCHUNGProfile` |
| Hằng FE và giá trị | `CHUCVU_GETLIST` = `chucvu/get-list` | `LOAIMINHCHUNG_GETLIST` = `loaiminhchung/get-list` |
| Thuộc tính | `Id`, `MaChucVu`, `TenChucVu` | `Id`, `MaLoaiMinhChung`, `TenLoaiMinhChung` |

C# dùng PascalCase cho lớp, phương thức và thuộc tính, camelCase cho tham số như `request`, `listSelectedId`, dấu gạch dưới cho trường được tiêm như `_service`, `_mapper`, `_unitOfWork`. JavaScript dùng `gridDataFilter`, `themThongTin`, `refreshGrid`. Tên thuộc tính dùng trong `Bound`, `HiddenFor`, JSON và DTO phải khớp hợp đồng. Tên tệp thường theo tên lớp, validator của mẫu nằm cùng tệp request.

## 2. Tạo tệp theo thứ tự phụ thuộc

| Bước | Mở tệp mẫu | Trách nhiệm và kết quả |
|---|---|---|
| 1. Dữ liệu | [DM_CHUCVU.cs](PROJECTBASE/CORE/ENTITIES/DBContent/DM_CHUCVU.cs) · [DbContext](PROJECTBASE/CORE/ENTITIES/DBContent/QUANLYDUAN_2024Context.cs) | Đối chiếu bảng, khóa, độ dài, giá trị mặc định, cờ xóa và phạm vi đơn vị. Kiểm tra DbSet và cấu hình trong OnModelCreating. Với bảng mới, chuẩn bị script có thể rà soát và phương án hoàn tác. |
| 2. Hợp đồng | [DTO đọc](PROJECTBASE/CORE/MODELS/DANHMUC/CHUCVU/Dtos/MODELChucVu.cs) · [DTO chọn](PROJECTBASE/CORE/MODELS/DANHMUC/CHUCVU/Dtos/MODELChucVuCombobox.cs) · [request ghi](PROJECTBASE/CORE/MODELS/DANHMUC/CHUCVU/Requests/PostChucVuRequest.cs) | DTO đọc chứa cột hiển thị, kể cả tên tra cứu như `TenVTVL`. Request chứa trường người dùng được sửa. DTO chọn chỉ mang giá trị, nhãn và trường cần dùng. |
| 3. Ánh xạ | [CHUCVUProfile](PROJECTBASE/CORE/REPONSITORY/DANHMUC/CHUCVU/CHUCVUProfile.cs) | Mẫu khai báo bốn `CreateMap` cho hai chiều giữa entity và DTO đọc, entity và request. Với màn mới chỉ khai báo chiều thực sự dùng. Không cho client ghi trường kiểm toán. |
| 4. Nghiệp vụ | [Interface](PROJECTBASE/CORE/REPONSITORY/DANHMUC/CHUCVU/ICHUCVUService.cs) · [Service](PROJECTBASE/CORE/REPONSITORY/DANHMUC/CHUCVU/CHUCVUService.cs) | Khai báo chữ ký trước, trả `BaseResponse<T>`. Service kiểm tra trùng, lấy người thao tác, xử lý trạng thái, ghi dữ liệu và commit. Tiêm `IUnitOfWork`, `IMapper`, `IHttpContextAccessor` qua constructor. |
| 5. Hạ tầng | [KhoDuLieu](PROJECTBASE/CORE/REPONSITORY/KETNOIDB/KhoDuLieu.cs) · [ConfigService](PROJECTBASE/BE/ConfigService.cs) | Dùng repository và DbContext đã đăng ký. Mẫu đánh dấu `[RegisterClassAsTransient]`, BE gọi `AutoRegisterDependencies()`, quét profile bằng `AddMaps` và đăng ký validator theo assembly. Kiểm tra lớp mới có được quét trước khi đăng ký thủ công. |
| 6. BE | [Controller API](PROJECTBASE/BE/Controllers/DANHMUC/ChucVuController.cs) · [Program](PROJECTBASE/BE/Program.cs) | Dùng `[ApiController]`, `[Route("api/[controller]")]`, `[HttpPost, Route("...")]` và quyền theo action. Nhận request, kiểm tra ModelState, gọi interface, trả phản hồi và ghi log. Để truy vấn trong service. |
| 7. FE MVC | [URL_API](PROJECTBASE/FE/Constants/URL_API.cs) · [BaseControlller](PROJECTBASE/FE/Controllers/BaseControlller.cs) · [Controller FE](PROJECTBASE/FE/Controllers/DANHMUC/ChucVuController.cs) | Thêm hằng đường dẫn tương đối. Kế thừa `BaseController<ChucVuController>`, dùng `PostAPI` để gọi BE, chuyển phản hồi về view, partial view hoặc JSON cho Kendo. |
| 8. Giao diện | [Index](PROJECTBASE/FE/Views/DanhMuc/ChucVu/Index.cshtml) · [PopupDetail](PROJECTBASE/FE/Views/DanhMuc/ChucVu/PopupDetail.cshtml) · [PopupView](PROJECTBASE/FE/Views/DanhMuc/ChucVu/PopupView.cshtml) | Index nhận `MODELPhanQuyen` và dựng lưới. PopupDetail dùng chung cho thêm và sửa. PopupView nhận DTO chỉ đọc. Tách tên, selector, sự kiện và URL khỏi mẫu cũ. |

## 3. Nối đúng action, API và quyền

[Route mặc định FE](PROJECTBASE/FE/Program.cs) dùng `{controller=Home}/{action=Index}/{id?}`. Thư mục `DANHMUC` dùng để tổ chức mã. Đường dẫn FE của mẫu là `/ChucVu/Index`. BE nhận POST dưới `/api/chucvu/`. Trong [URL_API](PROJECTBASE/FE/Constants/URL_API.cs), ghép tiền tố `CHUCVU_` với hậu tố ở bảng dưới, giá trị hằng bắt đầu bằng `chucvu/`.

| Action FE | Hậu tố hằng | Route BE | Service và request | ActionType của mẫu |
|---|---|---|---|---|
| GetList | GETLIST | get-list | GetList(GetListPagingRequest) | XEM |
| ShowViewPopup | GETBYID | get-by-id | GetById(GetByIdRequest) | XEM |
| ShowInsertPopup, ShowUpdatePopup | GETBYPOST | get-by-post | GetByPost(GetByIdRequest) | XEM |
| Post, IsEdit = false | INSERT | insert | Insert(PostChucVuRequest) | THEMMOI |
| Post, IsEdit = true | UPDATE | update | Update(PostChucVuRequest) | CAPNHAT |
| Delete, kể cả chỉ chọn một dòng | DELETELIST | delete-list | DeleteList(DeleteListRequest) | XOA |
| API xóa đơn riêng | DELETE | delete | Delete(DeleteRequest) | XOA |
| GetList_Combobox | GETALLFORCOMBOBOX | get-all-combobox | GetAllForCombobox(GetAllRequest) | NONE |

**Phân quyền.** Khi nối menu, kiểm tra tên controller, đường dẫn Index và quyền riêng của danh mục. [PhanHeQuyen](PROJECTBASE/CORE/MODELS/COMMON/PhanHeQuyen.cs) có `chucvu` trong `DanhMucChiXem`. Quyền xem kế thừa từ phân hệ không cấp quyền sửa danh mục. Đối chiếu [AttributePermission](PROJECTBASE/BE/Helper/AttributePermission.cs), ngữ cảnh `X-SB-PH` và quyền thực của tài khoản. FE ẩn nút theo `GetPhanQuyen()`. BE vẫn phải kiểm tra từng lệnh ghi. `NONE` bỏ qua kiểm tra action của bộ lọc này. Chỉ chọn sau khi xác định rõ ai được đọc dữ liệu và phạm vi trả về.

## 4. Lần theo một yêu cầu lấy danh sách

1. `Index()` trả về view theo đường dẫn tường minh. Lưới `gridData` đọc `GetList` với `gridDataFilter()` trả `TextSearch` đã cắt khoảng trắng.
2. Controller FE nhận `[DataSourceRequest] DataSourceRequest request` và [GetListPagingRequest](PROJECTBASE/CORE/MODELS/BASE/GetListPagingRequest.cs). Đổi số trang đúng một lần. Ví dụ trang thứ 2, mỗi trang 20 dòng, gửi `PageIndex = 1`, `RowPerPage = 20`.
3. BE kiểm tra quyền `XEM` và gọi `_service.GetList(request)`. Service gọi `GetRepository<MODELChucVu>().ExcuteStoredProcedure(...)` với tham số SQL có kiểu. Tên thủ tục dưới đây lấy từ lời gọi C#, chưa xác minh định nghĩa trên SQL Server.
4. Đọc `@oTotalRow` vào `GetListPagingResponse.TotalRow`. FE giải mã đối tượng phân trang, sau đó giải mã `Data` thành danh sách. Gán `DataSourceResult.Data` bằng trang đã nhận và `Total` bằng tổng số dòng sau lọc. Tránh phân trang lại trên tập con.

```csharp
// Trích gọn cách chuyển tham số trong FE/Controllers/DANHMUC/ChucVuController.cs
param.PageIndex = request.Page - 1;
param.RowPerPage = request.PageSize;
param.TextSearch = param.TextSearch?.Trim() ?? string.Empty;
ResponseData response = this.PostAPI(URL_API.CHUCVU_GETLIST, param);
```

| Tham số sp_DM_CHUCVU_GetListPaging | Nguồn hoặc đích |
|---|---|
| `@iTextSearch` | `request.TextSearch` |
| `@iPageIndex` | `request.PageIndex`, bắt đầu từ 0 |
| `@iRowsPerPage` | `request.RowPerPage` |
| `@oTotalRow` | `SqlDbType.BigInt`, `ParameterDirection.Output`, mẫu chuyển sang Int32 |

Với thủ tục mới, dùng cùng điều kiện lọc cho số đếm và danh sách, loại dòng đã xóa, sắp xếp ổn định với khóa phụ duy nhất, trả đúng bí danh và kiểu của DTO. Kiểm tra phạm vi công ty hoặc đơn vị nếu danh mục thuộc riêng từng nơi. Bộ tham số mẫu không có trường sắp xếp, vì vậy cần kiểm tra riêng nếu muốn sắp xếp toàn bộ kết quả từ lưới.

## 5. Thêm, sửa, xem và xóa

**Mở form.** `ShowInsertPopup` gửi `Guid.Empty` đến `get-by-post`. Khi không tìm thấy bản ghi, mẫu cấp `Guid.NewGuid()` và đặt `IsEdit = false`. Khóa `Id` trong EF có `ValueGeneratedNever()`. `ShowUpdatePopup` gửi ID hiện có, service ánh xạ entity sang request rồi đặt `IsEdit = true`. `ShowViewPopup` dùng `get-by-id` và trả `PopupView`.

**Gửi form.** PopupDetail giữ `HiddenFor(model => model.Id)` và `HiddenFor(model => model.IsEdit)`. Form gọi `@Url.Action("Post", "ChucVu")` bằng `$form.serialize()`. FE kiểm tra ModelState và chọn hằng INSERT hoặc UPDATE. `IsEdit` là cờ chọn thao tác, quyền thực hiện do BE quyết định.

**Lưu tại service.** Mẫu kiểm tra mã **hoặc** tên trùng trên dòng chưa xóa, bỏ qua chữ hoa thường. Khi sửa, loại chính ID đang cập nhật khỏi phép kiểm tra trùng. Khi thêm, map request sang entity, đặt người và ngày tạo, người và ngày sửa, rồi `Add` và `Commit()`. Khi sửa, tải entity, map vào đối tượng đang có, đặt lại người và ngày sửa, `Update` và `Commit()`. Lấy danh tính từ ngữ cảnh máy chủ.

**Xóa mềm.** FE gửi `listSelectedId` dưới tên `ids`. Service duyệt `DeleteListRequest.Ids`, gán `IsDeleted = true`, `NguoiXoa`, `NgayXoa`, rồi commit sau vòng lặp. Phân biệt ngừng sử dụng với xóa. Ô chọn chỉ lấy `IsActived && !IsDeleted`, chuyển `Id` thành `Value`, `TenChucVu` thành `Text` và trả thêm `CapDo`. Với dữ liệu đã được tham chiếu, chốt cách hiển thị tên lịch sử trước khi cho xóa.

**Đọc kết quả đúng tầng.**

| Nơi đọc | Thành công | Khi lỗi |
|---|---|---|
| BE đọc [BaseResponse](PROJECTBASE/CORE/MODELS/BASE/BaseResponse.cs) | `Error == false`, dùng `Data` | `Error == true`, dùng `Message` |
| FE đọc ResponseData | `Status == true`, giải mã theo endpoint | Mẫu BE có thể trả HTTP 200 kèm `ApiResponse(false, ...)`. Kiểm tra `Status` trước khi giải mã. |
| JavaScript đọc kết quả Post | `IsSuccess == true`, tải lại lưới | Giữ form và báo `Message`. Xử lý thêm lỗi mạng. |

Riêng FE `Post` trả `Data = param.IsEdit` khi thành công. Thêm mới có thể nhận `{"IsSuccess":true,"Message":"","Data":false}`. Đừng dùng `Data` để quyết định thành công hoặc lấy ID mới.

## 6. Điểm cần xử lý khi viết màn mới

Các mục sau là khuyến nghị dựa trên mã đã đọc, chưa phải bản sửa cho Chức vụ.

- **Kiểm tra ở BE.** [ConfigService](PROJECTBASE/BE/ConfigService.cs) đặt `DisableDataAnnotationsValidation = true` cho FluentValidation. Validator của mẫu chỉ kiểm tra tên tối thiểu 5 ký tự. Bổ sung `NotEmpty` và giới hạn độ dài theo bảng. Chuẩn hóa trước khi so trùng, tránh gọi `ToLower()` trên null. Quy tắc tối thiểu 5 ký tự cần được xét lại cho mỗi danh mục.
- **Phân biệt ID sai với lệnh tạo.** Mẫu `GetByPost` tạo form mới khi tra cứu hụt. Với màn mới, chỉ cấp ID khi đầu vào là `Guid.Empty`. Nếu ID khác rỗng đã mất, bị xóa hoặc ngoài phạm vi, trả lỗi. Khi cập nhật cũng kiểm tra lại điều kiện này.
- **Bảo vệ dữ liệu khi sửa nhanh.** `sbSuaNhanh` của mẫu cho sửa mã và tên, gửi kèm cấp độ, cờ lãnh đạo và ID vị trí việc làm. [BaseRequest](PROJECTBASE/CORE/MODELS/BASE/BaseRequest.cs) còn có `IsActived = true`, `Sort = 0`. Dùng request riêng hoặc chỉ gán các trường được sửa trên entity vừa tải. Không để giá trị mặc định ghi đè trạng thái và thứ tự cũ.
- **Phân biệt danh sách với ô chọn.** `GetListAll` của FE mẫu gọi GETLIST nhưng đọc danh sách trực tiếp, trong khi service trả đối tượng phân trang. Dùng `GetList_Combobox` cho ô chọn hoặc giải mã đúng lớp phân trang. `get-all-vtvl` và `get-luong` là nghiệp vụ riêng của Chức vụ.
- **Kiểm tra đồng thời và phạm vi.** Nếu mã phải duy nhất, thiết kế ràng buộc theo đúng phạm vi dữ liệu và chính sách tái sử dụng mã đã xóa. Kiểm tra toàn bộ ID của lô trước khi ghi. Tránh trả lỗi SQL hoặc dữ liệu nhạy cảm cho trình duyệt.

Ví dụ validator khi áp dụng giới hạn của **Chức vụ** từ cấu hình EF. Đặt trong constructor validator sau khi đã thống nhất quy tắc chuẩn hóa đầu vào.

```csharp
RuleFor(x => x.MaChucVu).NotEmpty().MaximumLength(256);
RuleFor(x => x.TenChucVu).NotEmpty().MinimumLength(5).MaximumLength(500);
```

## 7. Kiểm tra một màn danh mục mới

Từ thư mục `PROJECTBASE`, kiểm tra build khi có thay đổi mã.

```powershell
dotnet build .\BE\BE.csproj
dotnet build .\FE\FE.csproj
```

Dùng dữ liệu thử riêng trên môi trường được phép. Mỗi ca ghi lại tài khoản theo vai trò, URL, dữ liệu đầu vào, kết quả API và trạng thái đọc lại. Che token và thông tin nhạy cảm trong bằng chứng.

| Ca | Thao tác | Kỳ vọng |
|---|---|---|
| 01 | Mở từ menu và URL trực tiếp với tài khoản chỉ xem | Xem được lưới, không ghi được bằng lệnh trực tiếp |
| 02 | Tìm từ có dấu và khoảng trắng, chuyển trang 1 sang 2 | Không mất bộ lọc, chỉ mục 0 rồi 1, tổng dòng đúng |
| 03 | Thêm mã `CV_TEST_01`, tên `Điều phối viên`, cấp 2 | Một dòng mới, ID khác rỗng, mở lại thấy đúng dữ liệu |
| 04 | Gửi mã rỗng, tên 4 ký tự, mã trùng khác hoa thường, tên trùng | BE từ chối từng trường hợp theo quy tắc đã chốt, không thêm dòng |
| 05 | Sửa chính dòng cũ, sau đó sửa nhanh tên | ID và người tạo giữ nguyên, cấp độ, trạng thái, thứ tự và liên kết không bị đổi ngoài ý muốn |
| 06 | Sửa ID không tồn tại hoặc dòng đã xóa | Báo lỗi và không tạo dòng mới |
| 07 | Xóa một dòng, xóa lô có ID lỗi, mở lại ô chọn | Xóa mềm đúng dòng, lô lỗi không ghi một phần theo thiết kế đề xuất, ô chọn bỏ dòng đã xóa |
| 08 | Mô phỏng phản hồi HTTP 200 có lỗi nghiệp vụ và lỗi mạng | Không báo thành công, giữ nội dung để người dùng sửa hoặc thử lại |

**Phạm vi xác minh** — Tài liệu được đối chiếu tĩnh với Chức vụ. Các ví dụ và ca kiểm tra phục vụ triển khai mới. Chưa chạy giao diện, API hay thủ tục SQL để xác nhận kết quả thực tế.
