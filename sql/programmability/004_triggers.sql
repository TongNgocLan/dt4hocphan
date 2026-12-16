USE [dt4hocphan];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Trigger chan xep trung phong hoc hoac trung lich giang vien trong cung hoc ky (ho tro da dong)
CREATE OR ALTER TRIGGER dbo.trg_chan_trung_lich_va_phong
ON dbo.lich_hoc
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.lop_hoc_phan lhp_i ON lhp_i.id = i.lop_hoc_phan_id
        INNER JOIN dbo.lich_hoc lh
            ON lh.id <> i.id
           AND lh.phong_hoc_id = i.phong_hoc_id
           AND lh.thu_trong_tuan = i.thu_trong_tuan
           AND i.tiet_bat_dau <= lh.tiet_ket_thuc
           AND lh.tiet_bat_dau <= i.tiet_ket_thuc
           AND i.tuan_bat_dau <= lh.tuan_ket_thuc
           AND lh.tuan_bat_dau <= i.tuan_ket_thuc
        INNER JOIN dbo.lop_hoc_phan lhp_lh ON lhp_lh.id = lh.lop_hoc_phan_id
        WHERE lhp_i.hoc_ky_id = lhp_lh.hoc_ky_id
          AND lhp_i.trang_thai <> N'DA_HUY'
          AND lhp_lh.trang_thai <> N'DA_HUY'
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51001, N'Xung đột phòng học: Phòng đã được xếp cho lớp khác trong cùng khung giờ và học kỳ.', 1;
    END

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.lop_hoc_phan lhp_i ON lhp_i.id = i.lop_hoc_phan_id
        INNER JOIN dbo.lich_hoc lh
            ON lh.id <> i.id
           AND lh.thu_trong_tuan = i.thu_trong_tuan
           AND i.tiet_bat_dau <= lh.tiet_ket_thuc
           AND lh.tiet_bat_dau <= i.tiet_ket_thuc
           AND i.tuan_bat_dau <= lh.tuan_ket_thuc
           AND lh.tuan_bat_dau <= i.tuan_ket_thuc
        INNER JOIN dbo.lop_hoc_phan lhp_lh ON lhp_lh.id = lh.lop_hoc_phan_id
        WHERE lhp_i.hoc_ky_id = lhp_lh.hoc_ky_id
          AND lhp_i.giang_vien_id = lhp_lh.giang_vien_id
          AND lhp_i.trang_thai <> N'DA_HUY'
          AND lhp_lh.trang_thai <> N'DA_HUY'
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51002, N'Xung đột lịch giảng viên: Giảng viên đã có lớp khác trong cùng khung giờ và học kỳ.', 1;
    END
END;
GO

-- Trigger ghi nhat ky kiem toan tu dong khi them, sua, huy hoac xoa ban ghi dang_ky_hoc_phan
CREATE OR ALTER TRIGGER dbo.trg_kiem_toan_dang_ky_hoc_phan
ON dbo.dang_ky_hoc_phan
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ctx_raw VARCHAR(128) = REPLACE(CAST(ISNULL(CONTEXT_INFO(), 0x) AS VARCHAR(128)), CHAR(0), '');
    DECLARE @p1 INT = CHARINDEX('|', @ctx_raw);
    DECLARE @p2 INT = CASE WHEN @p1 > 0 THEN CHARINDEX('|', @ctx_raw, @p1 + 1) ELSE 0 END;
    DECLARE @ctx_tai_khoan_id BIGINT = CASE WHEN @p1 > 1 THEN TRY_CAST(LEFT(@ctx_raw, @p1 - 1) AS BIGINT) ELSE NULL END;
    DECLARE @ctx_ip NVARCHAR(45) = CASE WHEN @p2 > @p1 + 1 THEN CAST(SUBSTRING(@ctx_raw, @p1 + 1, @p2 - @p1 - 1) AS NVARCHAR(45)) ELSE NULL END;

    -- Ghi log cho cac dong duoc INSERT hoac UPDATE
    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        INSERT INTO dbo.nhat_ky_kiem_toan (
            tai_khoan_id, bang_tac_dong, ban_ghi_id, loai_hanh_dong,
            trang_thai, du_lieu_cu, du_lieu_moi, dia_chi_ip, thoi_gian_thuc_hien
        )
        SELECT
            COALESCE(@ctx_tai_khoan_id, sv.tai_khoan_id),
            N'dang_ky_hoc_phan',
            i.id,
            CASE
                WHEN d.id IS NULL THEN N'DANG_KY'
                WHEN i.trang_thai = N'DA_HUY' AND d.trang_thai <> N'DA_HUY' THEN N'HUY_DANG_KY'
                WHEN i.trang_thai = N'DA_DANG_KY' AND d.trang_thai = N'DA_HUY' THEN N'DANG_KY'
                ELSE N'SUA'
            END,
            N'THANH_CONG',
            CASE
                WHEN d.id IS NULL THEN NULL
                ELSE CONCAT(N'{"trang_thai":"', d.trang_thai, N'","lop_hoc_phan_id":', d.lop_hoc_phan_id, N'}')
            END,
            CONCAT(N'{"trang_thai":"', i.trang_thai, N'","sinh_vien_id":', i.sinh_vien_id, N',"lop_hoc_phan_id":', i.lop_hoc_phan_id, N'}'),
            @ctx_ip,
            SYSUTCDATETIME()
        FROM inserted i
        INNER JOIN dbo.sinh_vien sv ON sv.id = i.sinh_vien_id
        LEFT JOIN deleted d ON d.id = i.id;
    END

    -- Ghi log cho cac dong bi DELETE truc tiep
    IF EXISTS (SELECT 1 FROM deleted) AND NOT EXISTS (SELECT 1 FROM inserted)
    BEGIN
        INSERT INTO dbo.nhat_ky_kiem_toan (
            tai_khoan_id, bang_tac_dong, ban_ghi_id, loai_hanh_dong,
            trang_thai, du_lieu_cu, du_lieu_moi, dia_chi_ip, thoi_gian_thuc_hien
        )
        SELECT
            COALESCE(@ctx_tai_khoan_id, sv.tai_khoan_id),
            N'dang_ky_hoc_phan',
            d.id,
            N'XOA',
            N'THANH_CONG',
            CONCAT(N'{"trang_thai":"', d.trang_thai, N'","sinh_vien_id":', d.sinh_vien_id, N',"lop_hoc_phan_id":', d.lop_hoc_phan_id, N'}'),
            NULL,
            @ctx_ip,
            SYSUTCDATETIME()
        FROM deleted d
        INNER JOIN dbo.sinh_vien sv ON sv.id = d.sinh_vien_id;
    END
END;
GO

-- Trigger ghi nhat ky kiem toan khi nhap hoac chinh sua ket qua hoc tap
CREATE OR ALTER TRIGGER dbo.trg_kiem_toan_ket_qua_hoc_tap
ON dbo.ket_qua_hoc_tap
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    DECLARE @ctx_raw VARCHAR(128) = REPLACE(CAST(ISNULL(CONTEXT_INFO(), 0x) AS VARCHAR(128)), CHAR(0), '');
    DECLARE @p1 INT = CHARINDEX('|', @ctx_raw);
    DECLARE @p2 INT = CASE WHEN @p1 > 0 THEN CHARINDEX('|', @ctx_raw, @p1 + 1) ELSE 0 END;
    DECLARE @ctx_tai_khoan_id BIGINT = CASE WHEN @p1 > 1 THEN TRY_CAST(LEFT(@ctx_raw, @p1 - 1) AS BIGINT) ELSE NULL END;
    DECLARE @ctx_ip NVARCHAR(45) = CASE WHEN @p2 > @p1 + 1 THEN CAST(SUBSTRING(@ctx_raw, @p1 + 1, @p2 - @p1 - 1) AS NVARCHAR(45)) ELSE NULL END;

    INSERT INTO dbo.nhat_ky_kiem_toan (
        tai_khoan_id, bang_tac_dong, ban_ghi_id, loai_hanh_dong,
        trang_thai, du_lieu_cu, du_lieu_moi, dia_chi_ip, thoi_gian_thuc_hien
    )
    SELECT
        COALESCE(@ctx_tai_khoan_id, i.nguoi_nhap_id),
        N'ket_qua_hoc_tap',
        i.id,
        N'NHAP_DIEM',
        N'THANH_CONG',
        CASE
            WHEN d.id IS NULL THEN NULL
            ELSE CONCAT(
                N'{"diem_chuyen_can":', d.diem_chuyen_can,
                N',"diem_giua_ky":', d.diem_giua_ky,
                N',"diem_cuoi_ky":', d.diem_cuoi_ky,
                N',"trang_thai_duyet":"', d.trang_thai_duyet, N'"}'
            )
        END,
        CONCAT(
            N'{"dang_ky_id":', i.dang_ky_id,
            N',"diem_chuyen_can":', i.diem_chuyen_can,
            N',"diem_giua_ky":', i.diem_giua_ky,
            N',"diem_cuoi_ky":', i.diem_cuoi_ky,
            N',"trang_thai_duyet":"', i.trang_thai_duyet, N'"}'
        ),
        @ctx_ip,
        SYSUTCDATETIME()
    FROM inserted i
    LEFT JOIN deleted d ON d.id = i.id;
END;
GO
