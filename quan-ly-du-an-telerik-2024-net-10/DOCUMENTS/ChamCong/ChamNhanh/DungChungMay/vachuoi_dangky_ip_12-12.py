# Nới giới hạn đăng ký mới theo IP (diem-dangky) — vá chuỗi trên ĐỊNH NGHĨA SỐNG sp_CL_CHAMNHANH
import sys, re
src=open(sys.argv[1]).read(); assert 'DANGKY-IP-1212' not in src
old="""            IF @iIP IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY WHERE IP = @iIP AND NgayTao > DATEADD(HOUR, -1, GETDATE())) >= 5
                THROW 51346, N'Thiết bị này đăng ký quá nhiều lần. Thử lại sau.', 1;"""
new="""            -- 12/12 DANGKY-IP-1212 (chủ dự án): cả tổ đăng ký mới trên MỘT điện thoại / cùng mạng hiện trường → nới giới hạn theo IP:
            --   cho dùng chung máy (CL_DUNGCHUNG_MAY.Bat ≠ false) = $.DangKyMoiIPGio (mặc định 30 / giờ); chặn dùng chung = 5 / giờ như cũ.
            DECLARE @GhDkIP INT = CASE WHEN dbo.fn_CL_CHAMNHANH_ChoDungChungMay() = 1
                                       THEN ISNULL(TRY_CONVERT(INT, JSON_VALUE((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CL_DUNGCHUNG_MAY' AND ISJSON(GiaTri) = 1), '$.DangKyMoiIPGio')), 30)
                                       ELSE 5 END;
            IF @GhDkIP < 1 SET @GhDkIP = 1;
            IF @iIP IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY WHERE IP = @iIP AND NgayTao > DATEADD(HOUR, -1, GETDATE())) >= @GhDkIP
                THROW 51346, N'Thiết bị / mạng này đã đăng ký quá nhiều lần trong 1 giờ. Thử lại sau, hoặc nhờ tổ trưởng thêm người lao động.', 1;"""
assert src.count(old)==1; src=src.replace(old,new)
m=re.search(r'CREATE\s+PROC(EDURE)?\s+',src,re.I); src=src[:m.start()]+'CREATE OR ALTER PROCEDURE '+src[m.end():]
open(sys.argv[2],'w').write(src); print('ok')
