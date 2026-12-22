# Nguồn đối chứng PCTU

Các phân tích độc lập không nối bản ghi giữa các nguồn. Xem Chương 3, mục 4.12–4.14, 5.10–5.12 và Phụ lục F trong báo cáo. Chạy từ thư mục gốc với Python 3.11, các thư viện trong requirements.txt và requests.

| Kho | Tài liệu và dữ liệu | Tái lập |
|---|---|---|
| SiP | [Mô tả, điều kiện sử dụng và cách lọc](cong_suc/README.md) | Xem hướng dẫn trong thư mục cong_suc |
| UCI 498 | [Nhật ký phiếu dịch vụ](quy_trinh/README.md) | `py -3.11 nguon_mo/quy_trinh/kiem_tra.py` |
| OSF | [Mind over Minutes](https://osf.io/qa69d/), Libby YoungJin Chun, [bài báo](https://doi.org/10.1002/jcpy.1390) | `py -3.11 nguon_mo/hanh_vi/doi_chieu.py` |
| UCI 475 | [Audit Data](https://doi.org/10.24432/C5930Q), Nishtha Hooda, CC BY 4.0 | Cùng lệnh với OSF, chỉ thống kê cấu trúc |
| Mô phỏng S1 và S2 | [Bỏ nhóm và từng cột](kiem_tra_bien/README.md) | Xem hướng dẫn trong thư mục kiem_tra_bien |

Tệp [tong_hop.json](hanh_vi/tong_hop.json) lưu liên kết, SHA-256 và kết quả gộp. Không phân phối lại phản hồi cá nhân trên OSF. Mã Python đọc dữ liệu CSV Study 2, đối chiếu trung bình ba câu hỏi và chỉ kiểm tra mã băm của mã R tải về. Mẫu gồm người từ 18 tuổi, đủ bốn mục đồng ý và trạng thái IP Address. Kiểm định Welch gộp ba tình huống đo ý định tự báo cáo. Tệp gốc có thể cung cấp qua `--local` theo tên trong JSON.

Hồ sơ đối chiếu độc lập ở [KC-MO](../kiem_chung/KC-MO/). Kết quả mô phỏng không xác lập hiệu quả vận hành.
