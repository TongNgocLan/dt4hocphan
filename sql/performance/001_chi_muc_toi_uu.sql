USE [dt4hocphan];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Composite + Covering Index cho truy van nhat ky theo bang, loai hanh dong va khoang thoi gian
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = N'ix_nhat_ky_bang_hanh_dong_thoi_gian'
      AND object_id = OBJECT_ID(N'dbo.nhat_ky_kiem_toan')
)
BEGIN
    CREATE NONCLUSTERED INDEX ix_nhat_ky_bang_hanh_dong_thoi_gian
    ON dbo.nhat_ky_kiem_toan (bang_tac_dong, loai_hanh_dong, thoi_gian_thuc_hien DESC)
    INCLUDE (tai_khoan_id, ban_ghi_id, trang_thai, dia_chi_ip);
END
GO

-- 2. Filtered + Covering Index chi danh muc hoa cac dong THAT_BAI (~10% du lieu) giam kich thuoc chi muc
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = N'ix_nhat_ky_that_bai_filtered'
      AND object_id = OBJECT_ID(N'dbo.nhat_ky_kiem_toan')
)
BEGIN
    CREATE NONCLUSTERED INDEX ix_nhat_ky_that_bai_filtered
    ON dbo.nhat_ky_kiem_toan (bang_tac_dong, thoi_gian_thuc_hien DESC)
    INCLUDE (tai_khoan_id, loai_hanh_dong, dia_chi_ip)
    WHERE trang_thai = N'THAT_BAI';
END
GO

-- 3. Composite + Covering Index phuc vu thong ke va tra cuu lich su theo tai khoan
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = N'ix_nhat_ky_tai_khoan_thoi_gian'
      AND object_id = OBJECT_ID(N'dbo.nhat_ky_kiem_toan')
)
BEGIN
    CREATE NONCLUSTERED INDEX ix_nhat_ky_tai_khoan_thoi_gian
    ON dbo.nhat_ky_kiem_toan (tai_khoan_id, thoi_gian_thuc_hien DESC)
    INCLUDE (loai_hanh_dong, bang_tac_dong, trang_thai);
END
GO

-- 4. Filtered + Covering Index tang toc dem si so hien tai trong sp_dang_ky_hoc_phan va vw_lop_hoc_phan_con_cho
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = N'ix_dang_ky_lop_hieu_luc_filtered'
      AND object_id = OBJECT_ID(N'dbo.dang_ky_hoc_phan')
)
BEGIN
    CREATE NONCLUSTERED INDEX ix_dang_ky_lop_hieu_luc_filtered
    ON dbo.dang_ky_hoc_phan (lop_hoc_phan_id)
    INCLUDE (sinh_vien_id, thoi_gian_dang_ky)
    WHERE trang_thai = N'DA_DANG_KY';
END
GO

-- 5. Composite + Covering Index tang toc lay danh sach mon da dang ky va tinh tin chi cua sinh vien
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = N'ix_dang_ky_sv_trang_thai'
      AND object_id = OBJECT_ID(N'dbo.dang_ky_hoc_phan')
)
BEGIN
    CREATE NONCLUSTERED INDEX ix_dang_ky_sv_trang_thai
    ON dbo.dang_ky_hoc_phan (sinh_vien_id, trang_thai)
    INCLUDE (lop_hoc_phan_id, thoi_gian_dang_ky);
END
GO

-- 6. Composite + Covering Index ho tro trigger trg_chan_trung_lich_va_phong kiem tra xung dot phong nhanh hon
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = N'ix_lich_hoc_phong_thu_tiet'
      AND object_id = OBJECT_ID(N'dbo.lich_hoc')
)
BEGIN
    CREATE NONCLUSTERED INDEX ix_lich_hoc_phong_thu_tiet
    ON dbo.lich_hoc (phong_hoc_id, thu_trong_tuan, tiet_bat_dau, tiet_ket_thuc)
    INCLUDE (lop_hoc_phan_id, tuan_bat_dau, tuan_ket_thuc);
END
GO
