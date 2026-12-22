"""Trích xuất tối thiểu bằng tài khoản chỉ đọc."""
from contextlib import closing
from pathlib import Path
import os
import re
import secrets

ROOT = Path(__file__).resolve().parents[1]
QUERY = """
SELECT Id, NguoiThucHienId, DuAnId, GiaiDoanId, GioCongDuKien,
       NgayTao, DuKienDenNgay, NgayHoanThanh, SoGioThucTe
FROM dbo.DUAN_QUANLYCONGVIEC WHERE IsDeleted=0 AND TrangThaiId=6
"""
CHECK = """
SELECT CASE WHEN DB_NAME()='QUANLYCONGVIEC'
 AND IS_SRVROLEMEMBER('sysadmin')=0 AND IS_MEMBER('db_owner')=0
 AND IS_MEMBER('db_datareader')=1 AND IS_MEMBER('db_datawriter')=0
 AND NOT EXISTS (SELECT 1 FROM sys.tables t WHERE
 HAS_PERMS_BY_NAME(QUOTENAME(SCHEMA_NAME(t.schema_id))+'.'+QUOTENAME(t.name),'OBJECT','UPDATE')=1
 OR HAS_PERMS_BY_NAME(QUOTENAME(SCHEMA_NAME(t.schema_id))+'.'+QUOTENAME(t.name),'OBJECT','DELETE')=1
 OR HAS_PERMS_BY_NAME(QUOTENAME(SCHEMA_NAME(t.schema_id))+'.'+QUOTENAME(t.name),'OBJECT','INSERT')=1)
 THEN 1 ELSE 0 END
"""


def validate(conn):
    fields = {}
    for item in conn.strip().rstrip(";").split(";"):
        name, sep, val = item.partition("=")
        key = name.strip().lower()
        if not sep or key in fields or key not in {
            "driver", "server", "database", "uid", "pwd", "trustservercertificate", "encrypt"
        }:
            return False
        fields[key] = val.strip()
    uid = fields.get("uid", "")
    return bool(re.fullmatch(r"[a-zA-Z0-9_.-]+", uid) and uid.lower() != "sa"
                and fields.get("database", "").upper() == "QUANLYCONGVIEC"
                and fields.get("driver", "").strip("{}").lower() in
                {"odbc driver 17 for sql server", "odbc driver 18 for sql server"})


def main(cfg=None):
    conn = os.getenv("SMARTBEE_SQL_CONN", "")
    if not validate(conn):
        raise RuntimeError("Tạm dừng G1. Cần cấu hình SQL chỉ đọc hợp lệ.")
    try:
        import pyodbc
        import pandas as pd
        with closing(pyodbc.connect(conn, readonly=True, timeout=10)) as db:
            if db.cursor().execute(CHECK).fetchone()[0] != 1:
                raise PermissionError()
            rows = db.cursor().execute(QUERY).fetchall()
            df = pd.DataFrame.from_records(rows, columns="job person project phase estimate start due end hours".split())
        for col in ["job", "person", "project", "phase"]:
            keys = {v: secrets.token_hex(12) for v in df[col].dropna().unique()}
            df[col] = df[col].map(keys)
        target = ROOT / "du_lieu/tho/T.csv"
        target.parent.mkdir(exist_ok=True, parents=True)
        df.to_csv(target, index=False, mode="x")
        return len(df)
    except Exception:
        raise RuntimeError("G1 chưa xuất dữ liệu. Kiểm tra quyền đọc, lược đồ và tệp đích.") from None


if __name__ == "__main__":
    print(main())
