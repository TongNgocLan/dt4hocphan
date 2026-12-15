USE [dt4hocphan];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Thu tuc dang ky hoc phan: kiem tra 7 buoc nghiep vu va khoa dong lop bang UPDLOCK, ROWLOCK chong overbooking
CREATE OR ALTER PROCEDURE dbo.sp_dang_ky_hoc_phan
    @sinh_vien_id BIGINT,
    @lop_hoc_phan_id BIGINT,
    @nguoi_thuc_hien_id BIGINT = NULL,
    @dia_chi_ip NVARCHAR(45) = NULL,
    @dang_ky_id BIGINT = NULL OUTPUT,
    @thong_bao NVARCHAR(255) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @tai_khoan_sv_id BIGINT;
    DECLARE @hoc_phan_id BIGINT;
    DECLARE @hoc_ky_id BIGINT;
    DECLARE @si_so_toi_da SMALLINT;
    DECLARE @trang_thai_lop NVARCHAR(20);
    DECLARE @dang_mo_dk BIT;
    DECLARE @han_bd DATETIME2;
    DECLARE @han_kt DATETIME2;
    DECLARE @tin_chi_toi_da SMALLINT;
    DECLARE @so_tin_chi_mon SMALLINT;
    DECLARE @tin_chi_da_dk INT;
    DECLARE @so_da_dang_ky INT;
    DECLARE @dang_ky_cu_id BIGINT = NULL;
    DECLARE @trang_thai_cu NVARCHAR(20) = NULL;
    DECLARE @tai_khoan_ghi_log BIGINT = @nguoi_thuc_hien_id;

    BEGIN TRY
        -- Buoc 1: Xac thuc sinh vien dang hoc va tai khoan dang hoat dong
        SELECT @tai_khoan_sv_id = sv.tai_khoan_id
        FROM dbo.sinh_vien sv
        INNER JOIN dbo.tai_khoan tk ON tk.id = sv.tai_khoan_id
        WHERE sv.id = @sinh_vien_id
          AND sv.trang_thai_hoc_tap = N'DANG_HOC'
          AND tk.dang_hoat_dong = 1;

        IF @tai_khoan_sv_id IS NULL
            THROW 50001, N'Sinh viên không tồn tại hoặc tài khoản đang bị khóa/không còn theo học.', 1;

        IF @tai_khoan_ghi_log IS NULL
            SET @tai_khoan_ghi_log = @tai_khoan_sv_id;

        -- Gan ngu canh ket noi bang CONTEXT_INFO de trigger kiem toan ghi dung tai khoan va IP
        DECLARE @ctx_bin VARBINARY(128) = CAST(
            CONCAT(ISNULL(CAST(@tai_khoan_ghi_log AS VARCHAR(20)), ''), '|', ISNULL(CAST(@dia_chi_ip AS VARCHAR(45)), ''), '|')
            AS VARBINARY(128)
        );
        SET CONTEXT_INFO @ctx_bin;

        BEGIN TRAN;

        -- Buoc 2: Khoa dong lop_hoc_phan bang UPDLOCK, ROWLOCK de tuan tu hoa tranh chap cho cuoi
        SELECT
            @hoc_phan_id = lhp.hoc_phan_id,
            @hoc_ky_id = lhp.hoc_ky_id,
            @si_so_toi_da = lhp.si_so_toi_da,
            @trang_thai_lop = lhp.trang_thai,
            @dang_mo_dk = hk.dang_mo_dang_ky,
            @han_bd = hk.han_bat_dau_dang_ky,
            @han_kt = hk.han_ket_thuc_dang_ky,
            @tin_chi_toi_da = hk.so_tin_chi_toi_da,
            @so_tin_chi_mon = hp.so_tin_chi
        FROM dbo.lop_hoc_phan lhp WITH (UPDLOCK, ROWLOCK)
        INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
        INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
        WHERE lhp.id = @lop_hoc_phan_id;

        IF @hoc_phan_id IS NULL
            THROW 50002, N'Lớp học phần không tồn tại.', 1;

        IF @trang_thai_lop <> N'MO_DANG_KY'
           OR @dang_mo_dk = 0
           OR SYSUTCDATETIME() < @han_bd
           OR SYSUTCDATETIME() > @han_kt
            THROW 50002, N'Lớp học phần hoặc học kỳ hiện không trong thời gian mở đăng ký.', 1;

        -- Buoc 3: Kiem tra trung dang ky (cung lop hoac cung hoc phan trong hoc ky)
        SELECT
            @dang_ky_cu_id = dk.id,
            @trang_thai_cu = dk.trang_thai
        FROM dbo.dang_ky_hoc_phan dk
        WHERE dk.sinh_vien_id = @sinh_vien_id
          AND dk.lop_hoc_phan_id = @lop_hoc_phan_id;

        IF @trang_thai_cu = N'DA_DANG_KY'
            THROW 50003, N'Sinh viên đã đăng ký lớp học phần này trước đó.', 1;

        IF EXISTS (
            SELECT 1
            FROM dbo.dang_ky_hoc_phan dk
            INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
            WHERE dk.sinh_vien_id = @sinh_vien_id
              AND dk.trang_thai = N'DA_DANG_KY'
              AND lhp.hoc_ky_id = @hoc_ky_id
              AND lhp.hoc_phan_id = @hoc_phan_id
              AND lhp.id <> @lop_hoc_phan_id
        )
            THROW 50003, N'Sinh viên đã đăng ký một lớp khác của học phần này trong cùng học kỳ.', 1;

        -- Buoc 3b: Chan dang ky lai neu mon da dat tu diem C+ tro len (>= 2.50 he 4); cho phep hoc lai tu diem C tro xuong
        IF EXISTS (
            SELECT 1
            FROM dbo.ket_qua_hoc_tap kq
            INNER JOIN dbo.dang_ky_hoc_phan dk_cu ON dk_cu.id = kq.dang_ky_id
            INNER JOIN dbo.lop_hoc_phan lhp_cu ON lhp_cu.id = dk_cu.lop_hoc_phan_id
            INNER JOIN dbo.thang_diem td
                ON dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
                   BETWEEN td.diem_toi_thieu AND td.diem_toi_da
            WHERE dk_cu.sinh_vien_id = @sinh_vien_id
              AND dk_cu.trang_thai = N'DA_DANG_KY'
              AND lhp_cu.hoc_phan_id = @hoc_phan_id
              AND kq.trang_thai_duyet = N'DA_DUYET'
            GROUP BY lhp_cu.hoc_phan_id
            HAVING MAX(td.diem_he_4) >= 2.50
        )
            THROW 50008, N'Học phần này đã đạt từ điểm C+ trở lên, chỉ được đăng ký học lại các môn từ điểm C trở xuống.', 1;

        -- Buoc 4: Kiem tra han muc tong tin chi trong hoc ky
        SELECT @tin_chi_da_dk = ISNULL(SUM(hp.so_tin_chi), 0)
        FROM dbo.dang_ky_hoc_phan dk
        INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
        INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
        WHERE dk.sinh_vien_id = @sinh_vien_id
          AND dk.trang_thai = N'DA_DANG_KY'
          AND lhp.hoc_ky_id = @hoc_ky_id;

        IF (@tin_chi_da_dk + @so_tin_chi_mon) > @tin_chi_toi_da
            THROW 50004, N'Vượt quá số tín chỉ tối đa cho phép trong học kỳ.', 1;

        -- Buoc 5: Kiem tra trung thoi khoa bieu voi cac lop da dang ky trong cung hoc ky
        IF EXISTS (
            SELECT 1
            FROM dbo.lich_hoc lh_moi
            INNER JOIN dbo.lich_hoc lh_cu
                ON lh_moi.thu_trong_tuan = lh_cu.thu_trong_tuan
               AND lh_moi.tiet_bat_dau <= lh_cu.tiet_ket_thuc
               AND lh_cu.tiet_bat_dau <= lh_moi.tiet_ket_thuc
               AND lh_moi.tuan_bat_dau <= lh_cu.tuan_ket_thuc
               AND lh_cu.tuan_bat_dau <= lh_moi.tuan_ket_thuc
            INNER JOIN dbo.dang_ky_hoc_phan dk_cu ON dk_cu.lop_hoc_phan_id = lh_cu.lop_hoc_phan_id
            INNER JOIN dbo.lop_hoc_phan lhp_cu ON lhp_cu.id = dk_cu.lop_hoc_phan_id
            WHERE lh_moi.lop_hoc_phan_id = @lop_hoc_phan_id
              AND dk_cu.sinh_vien_id = @sinh_vien_id
              AND dk_cu.trang_thai = N'DA_DANG_KY'
              AND lhp_cu.hoc_ky_id = @hoc_ky_id
              AND lhp_cu.trang_thai <> N'DA_HUY'
        )
            THROW 50006, N'Lịch học bị trùng tiết với lớp học phần đã đăng ký trong học kỳ.', 1;

        -- Buoc 7: Kiem tra si so duoi khoa UPDLOCK va ghi nhan dang ky
        SELECT @so_da_dang_ky = COUNT(*)
        FROM dbo.dang_ky_hoc_phan
        WHERE lop_hoc_phan_id = @lop_hoc_phan_id
          AND trang_thai = N'DA_DANG_KY';

        IF @so_da_dang_ky >= @si_so_toi_da
            THROW 50007, N'Lớp học phần đã đủ sĩ số tối đa.', 1;

        IF @dang_ky_cu_id IS NOT NULL AND @trang_thai_cu = N'DA_HUY'
        BEGIN
            UPDATE dbo.dang_ky_hoc_phan
            SET trang_thai = N'DA_DANG_KY',
                thoi_gian_dang_ky = SYSUTCDATETIME(),
                thoi_gian_huy = NULL,
                ly_do_huy = NULL
            WHERE id = @dang_ky_cu_id;
            SET @dang_ky_id = @dang_ky_cu_id;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.dang_ky_hoc_phan (sinh_vien_id, lop_hoc_phan_id, thoi_gian_dang_ky, trang_thai)
            VALUES (@sinh_vien_id, @lop_hoc_phan_id, SYSUTCDATETIME(), N'DA_DANG_KY');
            SET @dang_ky_id = SCOPE_IDENTITY();
        END

        SET @thong_bao = N'Đăng ký học phần thành công.';
        COMMIT TRAN;

        SELECT
            CAST(1 AS BIT) AS thanh_cong,
            @dang_ky_id AS dang_ky_id,
            @thong_bao AS thong_bao;
    END TRY
    BEGIN CATCH
        DECLARE @err_num INT = ERROR_NUMBER();
        DECLARE @err_msg NVARCHAR(2048) = ERROR_MESSAGE();
        DECLARE @err_state INT = ERROR_STATE();

        IF @@TRANCOUNT > 0
            ROLLBACK TRAN;

        SET @thong_bao = LEFT(@err_msg, 255);

        -- Luu nhat ky that bai sau khi rollback de khong bi mat vet kiem toan
        BEGIN TRY
            INSERT INTO dbo.nhat_ky_kiem_toan (
                tai_khoan_id, bang_tac_dong, ban_ghi_id, loai_hanh_dong,
                trang_thai, du_lieu_cu, du_lieu_moi, dia_chi_ip, thoi_gian_thuc_hien
            )
            VALUES (
                @tai_khoan_ghi_log,
                N'dang_ky_hoc_phan',
                @lop_hoc_phan_id,
                N'DANG_KY',
                N'THAT_BAI',
                NULL,
                CONCAT(
                    N'{"sinh_vien_id":', @sinh_vien_id,
                    N',"lop_hoc_phan_id":', @lop_hoc_phan_id,
                    N',"ma_loi":', @err_num, N'}'
                ),
                @dia_chi_ip,
                SYSUTCDATETIME()
            );
        END TRY
        BEGIN CATCH
            -- Bo qua neu ghi log phu that bai nham bao toan loi nghiep vu goc
        END CATCH;

        IF @err_num >= 50000
            THROW @err_num, @err_msg, @err_state;
        ELSE
            RAISERROR(@err_msg, 16, 1);
    END CATCH
END;
GO

-- Thu tuc huy dang ky hoc phan trong thoi han cho phep va chua co diem
CREATE OR ALTER PROCEDURE dbo.sp_huy_dang_ky_hoc_phan
    @sinh_vien_id BIGINT,
    @lop_hoc_phan_id BIGINT,
    @ly_do_huy NVARCHAR(255) = N'Sinh viên chủ động hủy học phần',
    @nguoi_thuc_hien_id BIGINT = NULL,
    @dia_chi_ip NVARCHAR(45) = NULL,
    @thong_bao NVARCHAR(255) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @dang_ky_id BIGINT;
    DECLARE @tai_khoan_sv_id BIGINT;
    DECLARE @dang_mo_dk BIT;
    DECLARE @han_bd DATETIME2;
    DECLARE @han_kt DATETIME2;
    DECLARE @tai_khoan_ghi_log BIGINT = @nguoi_thuc_hien_id;

    BEGIN TRY
        SELECT @tai_khoan_sv_id = tai_khoan_id
        FROM dbo.sinh_vien
        WHERE id = @sinh_vien_id;

        IF @tai_khoan_ghi_log IS NULL
            SET @tai_khoan_ghi_log = @tai_khoan_sv_id;

        DECLARE @ctx_bin VARBINARY(128) = CAST(
            CONCAT(ISNULL(CAST(@tai_khoan_ghi_log AS VARCHAR(20)), ''), '|', ISNULL(CAST(@dia_chi_ip AS VARCHAR(45)), ''), '|')
            AS VARBINARY(128)
        );
        SET CONTEXT_INFO @ctx_bin;

        BEGIN TRAN;

        SELECT
            @dang_mo_dk = hk.dang_mo_dang_ky,
            @han_bd = hk.han_bat_dau_dang_ky,
            @han_kt = hk.han_ket_thuc_dang_ky
        FROM dbo.lop_hoc_phan lhp WITH (UPDLOCK, ROWLOCK)
        INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
        WHERE lhp.id = @lop_hoc_phan_id;

        IF @dang_mo_dk IS NULL
            THROW 50011, N'Lớp học phần không tồn tại.', 1;

        IF @dang_mo_dk = 0 OR SYSUTCDATETIME() < @han_bd OR SYSUTCDATETIME() > @han_kt
            THROW 50012, N'Đã hết thời hạn hủy đăng ký cho học kỳ này.', 1;

        SELECT @dang_ky_id = dk.id
        FROM dbo.dang_ky_hoc_phan dk
        WHERE dk.sinh_vien_id = @sinh_vien_id
          AND dk.lop_hoc_phan_id = @lop_hoc_phan_id
          AND dk.trang_thai = N'DA_DANG_KY';

        IF @dang_ky_id IS NULL
            THROW 50013, N'Không tìm thấy lượt đăng ký đang hiệu lực để hủy.', 1;

        IF EXISTS (SELECT 1 FROM dbo.ket_qua_hoc_tap WHERE dang_ky_id = @dang_ky_id)
            THROW 50014, N'Không thể hủy học phần đã có kết quả học tập.', 1;

        UPDATE dbo.dang_ky_hoc_phan
        SET trang_thai = N'DA_HUY',
            thoi_gian_huy = SYSUTCDATETIME(),
            ly_do_huy = ISNULL(NULLIF(LTRIM(RTRIM(@ly_do_huy)), N''), N'Sinh viên chủ động hủy học phần')
        WHERE id = @dang_ky_id;

        SET @thong_bao = N'Hủy đăng ký học phần thành công.';
        COMMIT TRAN;

        SELECT
            CAST(1 AS BIT) AS thanh_cong,
            @dang_ky_id AS dang_ky_id,
            @thong_bao AS thong_bao;
    END TRY
    BEGIN CATCH
        DECLARE @err_num INT = ERROR_NUMBER();
        DECLARE @err_msg NVARCHAR(2048) = ERROR_MESSAGE();
        DECLARE @err_state INT = ERROR_STATE();

        IF @@TRANCOUNT > 0
            ROLLBACK TRAN;

        SET @thong_bao = LEFT(@err_msg, 255);

        IF @err_num >= 50000
            THROW @err_num, @err_msg, @err_state;
        ELSE
            RAISERROR(@err_msg, 16, 1);
    END CATCH
END;
GO

-- Thu tuc giang vien nhap hoac cap nhat 3 dau diem (luu CHO_DUYET de phong dao tao duyet vao CSDL)
CREATE OR ALTER PROCEDURE dbo.sp_nhap_diem_hoc_phan
    @dang_ky_id BIGINT,
    @diem_chuyen_can DECIMAL(4,2),
    @diem_giua_ky DECIMAL(4,2),
    @diem_cuoi_ky DECIMAL(4,2),
    @nguoi_nhap_id BIGINT,
    @ghi_chu NVARCHAR(255) = NULL,
    @trang_thai_duyet NVARCHAR(20) = N'CHO_DUYET'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @ket_qua_id BIGINT;
    DECLARE @trang_thai_hien_tai NVARCHAR(20);
    DECLARE @diem_tong_ket DECIMAL(4,2);
    DECLARE @nguoi_duyet_moi BIGINT = NULL;
    DECLARE @ngay_duyet_moi DATETIME2 = NULL;

    BEGIN TRY
        IF @diem_chuyen_can < 0.00 OR @diem_chuyen_can > 10.00
           OR @diem_giua_ky < 0.00 OR @diem_giua_ky > 10.00
           OR @diem_cuoi_ky < 0.00 OR @diem_cuoi_ky > 10.00
            THROW 50021, N'Điểm chuyên cần, giữa kỳ và cuối kỳ phải nằm trong khoảng 0.00 đến 10.00.', 1;

        IF @trang_thai_duyet NOT IN (N'CHO_DUYET', N'DA_DUYET')
            THROW 50025, N'Trạng thái duyệt điểm không hợp lệ.', 1;

        IF NOT EXISTS (
            SELECT 1 FROM dbo.tai_khoan WHERE id = @nguoi_nhap_id AND dang_hoat_dong = 1
        )
            THROW 50022, N'Tài khoản người nhập điểm không hợp lệ.', 1;

        DECLARE @ctx_bin VARBINARY(128) = CAST(
            CONCAT(CAST(@nguoi_nhap_id AS VARCHAR(20)), '||')
            AS VARBINARY(128)
        );
        SET CONTEXT_INFO @ctx_bin;

        BEGIN TRAN;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.dang_ky_hoc_phan dk
            WHERE dk.id = @dang_ky_id
              AND dk.trang_thai = N'DA_DANG_KY'
        )
            THROW 50023, N'Lượt đăng ký không tồn tại hoặc đã bị hủy.', 1;

        SELECT
            @ket_qua_id = id,
            @trang_thai_hien_tai = trang_thai_duyet
        FROM dbo.ket_qua_hoc_tap
        WHERE dang_ky_id = @dang_ky_id;

        IF @ket_qua_id IS NOT NULL AND @trang_thai_hien_tai = N'DA_DUYET' AND @trang_thai_duyet = N'CHO_DUYET'
            THROW 50024, N'Điểm học phần đã được Phòng Đào tạo duyệt, không thể tự ý sửa.', 1;

        IF @trang_thai_duyet = N'DA_DUYET'
        BEGIN
            SET @nguoi_duyet_moi = @nguoi_nhap_id;
            SET @ngay_duyet_moi = SYSUTCDATETIME();
        END

        IF @ket_qua_id IS NULL
        BEGIN
            INSERT INTO dbo.ket_qua_hoc_tap (
                dang_ky_id, diem_chuyen_can, diem_giua_ky, diem_cuoi_ky,
                nguoi_nhap_id, ngay_cap_nhat, trang_thai_duyet, nguoi_duyet_id, ngay_duyet, ghi_chu
            )
            VALUES (
                @dang_ky_id, @diem_chuyen_can, @diem_giua_ky, @diem_cuoi_ky,
                @nguoi_nhap_id, SYSUTCDATETIME(), @trang_thai_duyet, @nguoi_duyet_moi, @ngay_duyet_moi, @ghi_chu
            );
            SET @ket_qua_id = SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            UPDATE dbo.ket_qua_hoc_tap
            SET diem_chuyen_can = @diem_chuyen_can,
                diem_giua_ky = @diem_giua_ky,
                diem_cuoi_ky = @diem_cuoi_ky,
                nguoi_nhap_id = @nguoi_nhap_id,
                ngay_cap_nhat = SYSUTCDATETIME(),
                trang_thai_duyet = @trang_thai_duyet,
                nguoi_duyet_id = @nguoi_duyet_moi,
                ngay_duyet = @ngay_duyet_moi,
                ghi_chu = @ghi_chu
            WHERE id = @ket_qua_id;
        END

        SET @diem_tong_ket = dbo.fn_tinh_diem_tong_ket(@diem_chuyen_can, @diem_giua_ky, @diem_cuoi_ky);
        COMMIT TRAN;

        SELECT
            @ket_qua_id AS ket_qua_id,
            @dang_ky_id AS dang_ky_id,
            @diem_tong_ket AS diem_tong_ket,
            td.diem_chu,
            td.diem_he_4,
            td.dat_mon,
            @trang_thai_duyet AS trang_thai_duyet
        FROM dbo.thang_diem td
        WHERE @diem_tong_ket BETWEEN td.diem_toi_thieu AND td.diem_toi_da;
    END TRY
    BEGIN CATCH
        DECLARE @err_num INT = ERROR_NUMBER();
        DECLARE @err_msg NVARCHAR(2048) = ERROR_MESSAGE();
        DECLARE @err_state INT = ERROR_STATE();

        IF @@TRANCOUNT > 0
            ROLLBACK TRAN;

        IF @err_num >= 50000
            THROW @err_num, @err_msg, @err_state;
        ELSE
            RAISERROR(@err_msg, 16, 1);
    END CATCH
END;
GO

-- Thu tuc phong dao tao duyet hoac tu choi bang diem do giang vien nhap
CREATE OR ALTER PROCEDURE dbo.sp_duyet_diem_hoc_phan
    @ket_qua_id BIGINT,
    @trang_thai_duyet NVARCHAR(20),
    @nguoi_duyet_id BIGINT,
    @ghi_chu NVARCHAR(255) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @dang_ky_id BIGINT;
    DECLARE @diem_tong_ket DECIMAL(4,2);

    BEGIN TRY
        IF @trang_thai_duyet NOT IN (N'DA_DUYET', N'TU_CHOI')
            THROW 50025, N'Trạng thái duyệt điểm phải là DA_DUYET hoặc TU_CHOI.', 1;

        IF NOT EXISTS (
            SELECT 1 FROM dbo.tai_khoan WHERE id = @nguoi_duyet_id AND dang_hoat_dong = 1
        )
            THROW 50022, N'Tài khoản người duyệt điểm không hợp lệ.', 1;

        DECLARE @ctx_bin VARBINARY(128) = CAST(
            CONCAT(CAST(@nguoi_duyet_id AS VARCHAR(20)), '||')
            AS VARBINARY(128)
        );
        SET CONTEXT_INFO @ctx_bin;

        BEGIN TRAN;

        SELECT
            @dang_ky_id = kq.dang_ky_id,
            @diem_tong_ket = dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
        FROM dbo.ket_qua_hoc_tap kq
        WHERE kq.id = @ket_qua_id;

        IF @dang_ky_id IS NULL
            THROW 50026, N'Không tìm thấy bản ghi điểm cần duyệt.', 1;

        UPDATE dbo.ket_qua_hoc_tap
        SET trang_thai_duyet = @trang_thai_duyet,
            nguoi_duyet_id = @nguoi_duyet_id,
            ngay_duyet = SYSUTCDATETIME(),
            ghi_chu = COALESCE(NULLIF(LTRIM(RTRIM(@ghi_chu)), N''), ghi_chu)
        WHERE id = @ket_qua_id;

        COMMIT TRAN;

        SELECT
            @ket_qua_id AS ket_qua_id,
            @dang_ky_id AS dang_ky_id,
            @diem_tong_ket AS diem_tong_ket,
            td.diem_chu,
            td.diem_he_4,
            td.dat_mon,
            @trang_thai_duyet AS trang_thai_duyet
        FROM dbo.thang_diem td
        WHERE @diem_tong_ket BETWEEN td.diem_toi_thieu AND td.diem_toi_da;
    END TRY
    BEGIN CATCH
        DECLARE @err_num INT = ERROR_NUMBER();
        DECLARE @err_msg NVARCHAR(2048) = ERROR_MESSAGE();
        DECLARE @err_state INT = ERROR_STATE();

        IF @@TRANCOUNT > 0
            ROLLBACK TRAN;

        IF @err_num >= 50000
            THROW @err_num, @err_msg, @err_state;
        ELSE
            RAISERROR(@err_msg, 16, 1);
    END CATCH
END;
GO

-- Thu tuc thong ke tinh hinh dang ky va ty le dat mon theo tung lop trong hoc ky
CREATE OR ALTER PROCEDURE dbo.sp_thong_ke_ket_qua_hoc_ky
    @hoc_ky_id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.hoc_ky WHERE id = @hoc_ky_id)
            THROW 50031, N'Học kỳ không tồn tại.', 1;

        SELECT
            lhp.id AS lop_hoc_phan_id,
            lhp.ma_lop_hoc_phan,
            hp.ma_hoc_phan,
            hp.ten_hoc_phan,
            lhp.si_so_toi_da,
            COUNT(DISTINCT CASE WHEN dk.trang_thai = N'DA_DANG_KY' THEN dk.id END) AS so_da_dang_ky,
            COUNT(kq.id) AS so_co_diem,
            CAST(AVG(
                CASE
                    WHEN kq.id IS NOT NULL
                        THEN dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
                END
            ) AS DECIMAL(4,2)) AS diem_trung_binh,
            SUM(CASE WHEN td.dat_mon = 1 THEN 1 ELSE 0 END) AS so_dat,
            CAST(
                ISNULL(
                    100.0 * SUM(CASE WHEN td.dat_mon = 1 THEN 1 ELSE 0 END) / NULLIF(COUNT(kq.id), 0),
                    0.00
                ) AS DECIMAL(5,2)
            ) AS ty_le_dat_phan_tram
        FROM dbo.lop_hoc_phan lhp
        INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
        LEFT JOIN dbo.dang_ky_hoc_phan dk
            ON dk.lop_hoc_phan_id = lhp.id AND dk.trang_thai = N'DA_DANG_KY'
        LEFT JOIN dbo.ket_qua_hoc_tap kq
            ON kq.dang_ky_id = dk.id AND kq.trang_thai_duyet = N'DA_DUYET'
        LEFT JOIN dbo.thang_diem td
            ON dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
               BETWEEN td.diem_toi_thieu AND td.diem_toi_da
        WHERE lhp.hoc_ky_id = @hoc_ky_id
        GROUP BY lhp.id, lhp.ma_lop_hoc_phan, hp.ma_hoc_phan, hp.ten_hoc_phan, lhp.si_so_toi_da
        ORDER BY lhp.ma_lop_hoc_phan;
    END TRY
    BEGIN CATCH
        DECLARE @err_num INT = ERROR_NUMBER();
        DECLARE @err_msg NVARCHAR(2048) = ERROR_MESSAGE();
        DECLARE @err_state INT = ERROR_STATE();
        IF @err_num >= 50000
            THROW @err_num, @err_msg, @err_state;
        ELSE
            RAISERROR(@err_msg, 16, 1);
    END CATCH
END;
GO
