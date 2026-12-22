USE [master];
GO

-- Sao luu toan bo database dt4hocphan kem nen du lieu va kiem tra tong kiem (CHECKSUM)
BACKUP DATABASE [dt4hocphan]
TO DISK = N'/var/opt/mssql/backup/dt4hocphan_full.bak'
WITH
    FORMAT,
    INIT,
    COMPRESSION,
    CHECKSUM,
    NAME = N'dt4hocphan-Full-Backup',
    STATS = 10;
GO

-- Xac minh tinh toan ven cua tep sao luu vua tao
RESTORE VERIFYONLY
FROM DISK = N'/var/opt/mssql/backup/dt4hocphan_full.bak'
WITH CHECKSUM;
GO
