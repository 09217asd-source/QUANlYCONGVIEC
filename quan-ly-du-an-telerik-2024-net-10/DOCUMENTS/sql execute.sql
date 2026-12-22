-- In DM_GIAIDOANDUAN --> DM_CONGVIECTRONGGIAIDOAN
	DECLARE @KeHoachMauId uniqueidentifier = 'ce58b556-6f01-48a3-bb23-cf56d21f1e95';
	DECLARE @GiaiDoanId uniqueidentifier; -- Biến để lưu Id của Giai đoạn
	DECLARE @CongViecId uniqueidentifier;  -- Biến để lưu Id của Công việc

	-- 1. Khai báo Cursor cho bảng DM_GIAIDOANDUAN
	DECLARE GiaiDoanCursor CURSOR FOR
	SELECT Id
	FROM DM_GIAIDOANDUAN
	WHERE IsDeleted = 0 AND IsActived = 1
	ORDER BY Sort

	-- Mở Cursor
	OPEN GiaiDoanCursor;
	-- Lấy dòng đầu tiên từ Cursor
	FETCH NEXT FROM GiaiDoanCursor INTO @GiaiDoanId;
	-- Bắt đầu vòng lặp
	WHILE @@FETCH_STATUS = 0
	BEGIN
		PRINT 'Giai Doan Id: ' + CAST(@GiaiDoanId AS NVARCHAR(36));
		-- 2. Khai báo Cursor thứ hai (Nested Cursor) để duyệt Công việc trong Giai đoạn này
		DECLARE CongViecCursor CURSOR FOR
		SELECT Id
		FROM [dbo].[DM_CONGVIECTRONGGIAIDOAN]
		WHERE GiaiDoanId = @GiaiDoanId
		AND IsDeleted = 0 AND IsActived = 1
		ORDER BY Sort

		-- Mở Cursor Công việc
		OPEN CongViecCursor;
		-- Lấy dòng đầu tiên của Công việc
		FETCH NEXT FROM CongViecCursor INTO @CongViecId;
		-- Bắt đầu vòng lặp Công việc
		WHILE @@FETCH_STATUS = 0
		BEGIN
			-- In Id của Công việc thuộc Giai đoạn này
			PRINT '  -> Cong Viec Id: ' + CAST(@CongViecId AS NVARCHAR(36));
			-- Lấy dòng Công việc tiếp theo
			FETCH NEXT FROM CongViecCursor INTO @CongViecId;
		END
		-- Đóng và giải phóng Cursor Công việc
		CLOSE CongViecCursor;
		DEALLOCATE CongViecCursor;
		-- Lấy dòng Giai đoạn tiếp theo
		FETCH NEXT FROM GiaiDoanCursor INTO @GiaiDoanId;
	END
	-- Đóng và giải phóng Cursor Giai đoạn
	CLOSE GiaiDoanCursor;
	DEALLOCATE GiaiDoanCursor;
	

-- Insert dữ liệu từ DM_GIAIDOANDUAN vào DM_KEHOACHMAU_CHITIET dựa vào KeHoachMauId
	DECLARE @KeHoachMauId uniqueidentifier = 'ce58b556-6f01-48a3-bb23-cf56d21f1e95';
	DECLARE @NgayHienTai datetime = GETDATE();
	DECLARE @NguoiTao nvarchar(256) = 'admin';

	-- 1. Chèn dữ liệu từ DM_GIAIDOANDUAN vào DM_KEHOACHMAU_CHITIET
	INSERT INTO [dbo].[DM_KEHOACHMAU_CHITIET]
	(
		Id,
		KeHoachMauId,
		GiaiDoanId,
		Sort,
		NgayTao,
		NguoiTao,
		IsActived,
		IsDeleted
	)
	SELECT
		NEWID(),
		@KeHoachMauId,
		GD.Id,
		GD.Sort, 
		@NgayHienTai,     
		@NguoiTao,        
		1,                
		0                 
	FROM 
		[dbo].[DM_GIAIDOANDUAN] AS GD
	WHERE
		GD.IsDeleted = 0 
		AND GD.IsActived = 1
		AND NOT EXISTS (
			SELECT 1
			FROM [dbo].[DM_KEHOACHMAU_CHITIET] AS KHCT
			WHERE KHCT.KeHoachMauId = @KeHoachMauId
			  AND KHCT.GiaiDoanId = GD.Id
			  AND KHCT.IsDeleted = 0 -- Giả định chỉ chống trùng với các bản ghi chưa bị xóa
		)
	ORDER BY Sort;
	-- Thông báo sau khi thực hiện
	SELECT CAST(@@ROWCOUNT AS NVARCHAR) + N' dòng Giai đoạn đã được chèn vào DM_KEHOACHMAU_CHITIET (đã chống trùng lặp).';