USE [master];
GO

-- Chuyen sang che do SINGLE_USER de ngat cac phien ket noi cu truoc khi khoi phuc
IF DB_ID(N'dt4hocphan') IS NOT NULL
BEGIN
    ALTER DATABASE [dt4hocphan] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
END
GO

-- Khoi phuc toan bo database dt4hocphan tu tep sao luu day du
RESTORE DATABASE [dt4hocphan]
FROM DISK = N'/var/opt/mssql/backup/dt4hocphan_full.bak'
WITH
    REPLACE,
    RECOVERY,
    STATS = 10;
GO

-- Mo lai che do MULTI_USER cho ung dung va nguoi dung truy cap binh thuong
ALTER DATABASE [dt4hocphan] SET MULTI_USER;
GO
