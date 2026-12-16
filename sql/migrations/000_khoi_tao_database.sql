-- Kiem tra va tao database dt4hocphan neu chua ton tai de dam bao chay lai khong bi loi
IF DB_ID(N'dt4hocphan') IS NULL
BEGIN
    CREATE DATABASE [dt4hocphan] COLLATE Vietnamese_CI_AS;
END
GO

-- Bat READ_COMMITTED_SNAPSHOT de giam tranh chap khoa doc/ghi khi nhieu nguoi dung truy cap dong thoi
IF EXISTS (
    SELECT 1
    FROM sys.databases
    WHERE name = N'dt4hocphan'
      AND is_read_committed_snapshot_on = 0
)
BEGIN
    ALTER DATABASE [dt4hocphan] SET READ_COMMITTED_SNAPSHOT ON WITH ROLLBACK IMMEDIATE;
END
GO
