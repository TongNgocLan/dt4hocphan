USE [dt4hocphan];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
GO

-- Lam sach bo dem truoc khi do de phep so sanh truoc va sau cong bang
CHECKPOINT;
DBCC DROPCLEANBUFFERS WITH NO_INFOMSGS;
GO

SET STATISTICS IO, TIME ON;
GO

-- Truy van 1: Tra cuu nhat ky dang ky hoc phan trong khung gio cao diem (toi uu bang Composite + Covering Index)
PRINT N'=== TRUY VAN 1 ===';
SELECT
    tai_khoan_id,
    ban_ghi_id,
    trang_thai,
    dia_chi_ip,
    thoi_gian_thuc_hien
FROM dbo.nhat_ky_kiem_toan
WHERE bang_tac_dong = N'dang_ky_hoc_phan'
  AND loai_hanh_dong = N'DANG_KY'
  AND thoi_gian_thuc_hien BETWEEN '2025-01-01T10:00:00' AND '2025-01-01T20:00:00'
ORDER BY thoi_gian_thuc_hien DESC;
GO

-- Truy van 2: Loc cac su co THAT_BAI phat sinh gan day tren bang dang_ky_hoc_phan (toi uu bang Filtered Index)
PRINT N'=== TRUY VAN 2 ===';
SELECT
    tai_khoan_id,
    loai_hanh_dong,
    dia_chi_ip,
    thoi_gian_thuc_hien
FROM dbo.nhat_ky_kiem_toan
WHERE trang_thai = N'THAT_BAI'
  AND bang_tac_dong = N'dang_ky_hoc_phan'
  AND thoi_gian_thuc_hien >= '2025-01-02T00:00:00'
ORDER BY thoi_gian_thuc_hien DESC;
GO

-- Truy van 3: Thong ke tan suat thao tac theo loai hanh dong cua mot tai khoan cu the
PRINT N'=== TRUY VAN 3 ===';
SELECT
    loai_hanh_dong,
    COUNT(*) AS so_luot_thuc_hien
FROM dbo.nhat_ky_kiem_toan
WHERE tai_khoan_id = 500
  AND thoi_gian_thuc_hien >= '2025-01-01T00:00:00'
GROUP BY loai_hanh_dong
ORDER BY so_luot_thuc_hien DESC;
GO

SET STATISTICS IO, TIME OFF;
GO
