/* 30/11/2026 — Đồng bộ DEV theo PROD: cột TAIKHOAN.NhanSuGhepTheo có trên PROD (varchar(20) NULL) và trong entity
   ENTITIES/DBContent/TAIKHOAN.cs nhưng DEV thiếu → mọi truy vấn EF vào TAIKHOAN trên DEV lỗi "Invalid column name". Chỉ chạy DEV. */
IF COL_LENGTH('dbo.TAIKHOAN', 'NhanSuGhepTheo') IS NULL
    ALTER TABLE dbo.TAIKHOAN ADD NhanSuGhepTheo varchar(20) NULL;
GO
