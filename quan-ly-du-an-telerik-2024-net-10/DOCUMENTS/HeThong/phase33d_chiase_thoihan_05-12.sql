/* phase33d — 05/12/2026: THỜI HẠN + QUYỀN SAO CHÉP khi CHIA SẺ tài liệu (Hồ sơ chung › chia sẻ cho người dùng / phòng ban).
   - Thêm cột HT_HOSO_LIENKET.HetHan (date, NULL = VĨNH VIỄN — mặc định, như trước).
   - Chỉ dùng cho liên kết chia sẻ (DoiTuongLoai = 'NGUOIDUNG' / 'PHONGBAN'): đến hết ngày HetHan người được chia sẻ còn thấy tệp,
     sau đó BE tự bỏ qua (không xoá dòng → vẫn thấy ở «Nơi gắn, chia sẻ» với nhãn «hết hạn», chia sẻ lại để gia hạn).
   - Thêm cột HT_HOSO_LIENKET.ChoSaoChep (bit, mặc định 1 = cho tải về / sao chép như trước). 0 = người được chia sẻ chỉ XEM:
     ở Hồ sơ chung không có nút tải về / in (chặn ở giao diện + BE đánh dấu; xem trực tiếp vẫn chụp màn hình được).
   - Bảng KHÔNG thuộc EF (BE đọc bằng ADO) → không cần deploy BE trước. BE thấy chưa có cột thì coi mọi chia sẻ là vĩnh viễn.
   Trạng thái: ĐÃ CHẠY DEV + PROD 05/12 (PROD theo lệnh «Chạy PROD phase33d và phase33e»; trước khi chạy PROD HT_HOSO_LIENKET 0 dòng, không trigger; cấu trúc 2 cột DEV = PROD).
   Phục hồi: ALTER TABLE dbo.HT_HOSO_LIENKET DROP CONSTRAINT DF_HT_HOSO_LIENKET_ChoSaoChep; ALTER TABLE dbo.HT_HOSO_LIENKET DROP COLUMN ChoSaoChep, HetHan; */
IF COL_LENGTH('dbo.HT_HOSO_LIENKET', 'HetHan') IS NULL
    ALTER TABLE dbo.HT_HOSO_LIENKET ADD HetHan date NULL;   -- NULL = vĩnh viễn
GO
IF COL_LENGTH('dbo.HT_HOSO_LIENKET', 'ChoSaoChep') IS NULL
    ALTER TABLE dbo.HT_HOSO_LIENKET ADD ChoSaoChep bit NOT NULL CONSTRAINT DF_HT_HOSO_LIENKET_ChoSaoChep DEFAULT 1;   -- 1 = cho tải về / sao chép
GO
