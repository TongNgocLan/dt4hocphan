USE [dt4hocphan];
GO

-- Khoi tao danh muc khoa dao tao
IF OBJECT_ID(N'dbo.khoa', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.khoa (
        id BIGINT IDENTITY(1,1) NOT NULL,
        ma_khoa NVARCHAR(20) NOT NULL,
        ten_khoa NVARCHAR(120) NOT NULL,
        email_lien_he NVARCHAR(120) NULL,
        so_dien_thoai NVARCHAR(20) NULL,
        ngay_tao DATETIME2 NOT NULL CONSTRAINT df_khoa_ngay_tao DEFAULT SYSUTCDATETIME(),
        CONSTRAINT pk_khoa PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_khoa_ma_khoa UNIQUE (ma_khoa),
        CONSTRAINT uq_khoa_ten_khoa UNIQUE (ten_khoa)
    );
END
GO

-- Khoi tao danh muc nganh hoc phu thuoc khoa
IF OBJECT_ID(N'dbo.nganh_hoc', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.nganh_hoc (
        id BIGINT IDENTITY(1,1) NOT NULL,
        ma_nganh NVARCHAR(20) NOT NULL,
        ten_nganh NVARCHAR(150) NOT NULL,
        khoa_id BIGINT NOT NULL,
        tong_tin_chi_yeu_cau SMALLINT NOT NULL CONSTRAINT df_nganh_hoc_tin_chi DEFAULT 130,
        CONSTRAINT pk_nganh_hoc PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_nganh_hoc_ma_nganh UNIQUE (ma_nganh),
        CONSTRAINT uq_nganh_hoc_khoa_ten UNIQUE (khoa_id, ten_nganh),
        CONSTRAINT ck_nganh_hoc_tin_chi CHECK (tong_tin_chi_yeu_cau BETWEEN 60 AND 220),
        CONSTRAINT fk_nganh_hoc_khoa FOREIGN KEY (khoa_id)
            REFERENCES dbo.khoa (id) ON DELETE NO ACTION ON UPDATE NO ACTION
    );
END
GO

-- Bang tai khoan cha dung cho phan cap 1-1 sinh vien va giang vien
IF OBJECT_ID(N'dbo.tai_khoan', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.tai_khoan (
        id BIGINT IDENTITY(1,1) NOT NULL,
        ten_dang_nhap NVARCHAR(50) NOT NULL,
        mat_khau_bam NVARCHAR(255) NOT NULL,
        email NVARCHAR(150) NOT NULL,
        ho_ten NVARCHAR(120) NOT NULL,
        so_dien_thoai NVARCHAR(20) NULL,
        vai_tro NVARCHAR(20) NOT NULL,
        dang_hoat_dong BIT NOT NULL CONSTRAINT df_tai_khoan_hoat_dong DEFAULT 1,
        ngay_tao DATETIME2 NOT NULL CONSTRAINT df_tai_khoan_ngay_tao DEFAULT SYSUTCDATETIME(),
        lan_dang_nhap_cuoi DATETIME2 NULL,
        CONSTRAINT pk_tai_khoan PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_tai_khoan_ten_dang_nhap UNIQUE (ten_dang_nhap),
        CONSTRAINT uq_tai_khoan_email UNIQUE (email),
        CONSTRAINT ck_tai_khoan_vai_tro CHECK (vai_tro IN (N'SINH_VIEN', N'GIANG_VIEN', N'BO_PHAN_DAO_TAO', N'QUAN_TRI_VIEN'))
    );
END
GO

-- Phan cap 1-1 luu ho so rieng cua sinh vien nham dat chuan 3NF
IF OBJECT_ID(N'dbo.sinh_vien', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.sinh_vien (
        id BIGINT IDENTITY(1,1) NOT NULL,
        tai_khoan_id BIGINT NOT NULL,
        ma_sinh_vien NVARCHAR(20) NOT NULL,
        nganh_hoc_id BIGINT NOT NULL,
        lop_hanh_chinh NVARCHAR(30) NOT NULL,
        khoa_nhap_hoc SMALLINT NOT NULL,
        ngay_sinh DATE NOT NULL,
        gioi_tinh NVARCHAR(10) NOT NULL CONSTRAINT df_sinh_vien_gioi_tinh DEFAULT N'NAM',
        trang_thai_hoc_tap NVARCHAR(20) NOT NULL CONSTRAINT df_sinh_vien_trang_thai DEFAULT N'DANG_HOC',
        CONSTRAINT pk_sinh_vien PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_sinh_vien_tai_khoan UNIQUE (tai_khoan_id),
        CONSTRAINT uq_sinh_vien_ma_sv UNIQUE (ma_sinh_vien),
        CONSTRAINT ck_sinh_vien_khoa_nhap_hoc CHECK (khoa_nhap_hoc BETWEEN 2000 AND 2100),
        CONSTRAINT ck_sinh_vien_gioi_tinh CHECK (gioi_tinh IN (N'NAM', N'NU', N'KHAC')),
        CONSTRAINT ck_sinh_vien_trang_thai CHECK (trang_thai_hoc_tap IN (N'DANG_HOC', N'BAO_LUU', N'TOT_NGHIEP', N'THOI_HOC')),
        CONSTRAINT fk_sinh_vien_tai_khoan FOREIGN KEY (tai_khoan_id)
            REFERENCES dbo.tai_khoan (id) ON DELETE CASCADE ON UPDATE NO ACTION,
        CONSTRAINT fk_sinh_vien_nganh_hoc FOREIGN KEY (nganh_hoc_id)
            REFERENCES dbo.nganh_hoc (id) ON DELETE NO ACTION ON UPDATE NO ACTION
    );
END
GO

-- Phan cap 1-1 luu ho so rieng cua giang vien
IF OBJECT_ID(N'dbo.giang_vien', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.giang_vien (
        id BIGINT IDENTITY(1,1) NOT NULL,
        tai_khoan_id BIGINT NOT NULL,
        ma_giang_vien NVARCHAR(20) NOT NULL,
        khoa_id BIGINT NOT NULL,
        hoc_vi NVARCHAR(50) NOT NULL CONSTRAINT df_giang_vien_hoc_vi DEFAULT N'Thạc sĩ',
        chuyen_mon NVARCHAR(150) NULL,
        CONSTRAINT pk_giang_vien PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_giang_vien_tai_khoan UNIQUE (tai_khoan_id),
        CONSTRAINT uq_giang_vien_ma_gv UNIQUE (ma_giang_vien),
        CONSTRAINT fk_giang_vien_tai_khoan FOREIGN KEY (tai_khoan_id)
            REFERENCES dbo.tai_khoan (id) ON DELETE CASCADE ON UPDATE NO ACTION,
        CONSTRAINT fk_giang_vien_khoa FOREIGN KEY (khoa_id)
            REFERENCES dbo.khoa (id) ON DELETE NO ACTION ON UPDATE NO ACTION
    );
END
GO

-- Danh muc hoc phan va trong so tinh diem thanh phan
IF OBJECT_ID(N'dbo.hoc_phan', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.hoc_phan (
        id BIGINT IDENTITY(1,1) NOT NULL,
        ma_hoc_phan NVARCHAR(20) NOT NULL,
        ten_hoc_phan NVARCHAR(150) NOT NULL,
        khoa_id BIGINT NOT NULL,
        so_tin_chi SMALLINT NOT NULL,
        so_tiet_ly_thuyet SMALLINT NOT NULL CONSTRAINT df_hoc_phan_tiet_lt DEFAULT 30,
        so_tiet_thuc_hanh SMALLINT NOT NULL CONSTRAINT df_hoc_phan_tiet_th DEFAULT 15,
        trong_so_qua_trinh DECIMAL(3,2) NOT NULL CONSTRAINT df_hoc_phan_trong_so DEFAULT 0.30,
        mo_ta NVARCHAR(MAX) NULL,
        dang_ap_dung BIT NOT NULL CONSTRAINT df_hoc_phan_dang_ap_dung DEFAULT 1,
        CONSTRAINT pk_hoc_phan PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_hoc_phan_ma_hp UNIQUE (ma_hoc_phan),
        CONSTRAINT ck_hoc_phan_tin_chi CHECK (so_tin_chi BETWEEN 1 AND 15),
        CONSTRAINT ck_hoc_phan_tiet_lt CHECK (so_tiet_ly_thuyet >= 0),
        CONSTRAINT ck_hoc_phan_tiet_th CHECK (so_tiet_thuc_hanh >= 0),
        CONSTRAINT ck_hoc_phan_trong_so CHECK (trong_so_qua_trinh BETWEEN 0.00 AND 0.50),
        CONSTRAINT ck_hoc_phan_tong_tiet CHECK (so_tiet_ly_thuyet + so_tiet_thuc_hanh > 0),
        CONSTRAINT fk_hoc_phan_khoa FOREIGN KEY (khoa_id)
            REFERENCES dbo.khoa (id) ON DELETE NO ACTION ON UPDATE NO ACTION
    );
END
GO

-- Quan he de quy M:N bieu dien rang buoc tien quyet va song hanh giua cac hoc phan
IF OBJECT_ID(N'dbo.tien_quyet', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.tien_quyet (
        id BIGINT IDENTITY(1,1) NOT NULL,
        hoc_phan_id BIGINT NOT NULL,
        hoc_phan_tien_quyet_id BIGINT NOT NULL,
        loai_rang_buoc NVARCHAR(20) NOT NULL CONSTRAINT df_tien_quyet_loai DEFAULT N'TIEN_QUYET',
        diem_toi_thieu_dat DECIMAL(4,2) NOT NULL CONSTRAINT df_tien_quyet_diem DEFAULT 4.00,
        CONSTRAINT pk_tien_quyet PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_tien_quyet_cap UNIQUE (hoc_phan_id, hoc_phan_tien_quyet_id),
        CONSTRAINT ck_tien_quyet_khac_nhau CHECK (hoc_phan_id <> hoc_phan_tien_quyet_id),
        CONSTRAINT ck_tien_quyet_loai CHECK (loai_rang_buoc IN (N'TIEN_QUYET', N'SONG_HANH')),
        CONSTRAINT ck_tien_quyet_diem CHECK (diem_toi_thieu_dat BETWEEN 0.00 AND 10.00),
        CONSTRAINT fk_tien_quyet_hoc_phan FOREIGN KEY (hoc_phan_id)
            REFERENCES dbo.hoc_phan (id) ON DELETE NO ACTION ON UPDATE NO ACTION,
        CONSTRAINT fk_tien_quyet_mon_truoc FOREIGN KEY (hoc_phan_tien_quyet_id)
            REFERENCES dbo.hoc_phan (id) ON DELETE NO ACTION ON UPDATE NO ACTION
    );
END
GO

-- Danh muc hoc ky va thoi han mo dang ky tin chi
IF OBJECT_ID(N'dbo.hoc_ky', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.hoc_ky (
        id BIGINT IDENTITY(1,1) NOT NULL,
        ma_hoc_ky NVARCHAR(20) NOT NULL,
        ten_hoc_ky NVARCHAR(100) NOT NULL,
        nam_hoc_bat_dau SMALLINT NOT NULL,
        nam_hoc_ket_thuc SMALLINT NOT NULL,
        thu_tu_hoc_ky SMALLINT NOT NULL,
        ngay_bat_dau DATE NOT NULL,
        ngay_ket_thuc DATE NOT NULL,
        han_bat_dau_dang_ky DATETIME2 NOT NULL,
        han_ket_thuc_dang_ky DATETIME2 NOT NULL,
        so_tin_chi_toi_da SMALLINT NOT NULL CONSTRAINT df_hoc_ky_tin_chi_toi_da DEFAULT 24,
        dang_mo_dang_ky BIT NOT NULL CONSTRAINT df_hoc_ky_dang_mo DEFAULT 0,
        CONSTRAINT pk_hoc_ky PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_hoc_ky_ma UNIQUE (ma_hoc_ky),
        CONSTRAINT uq_hoc_ky_nam_thu_tu UNIQUE (nam_hoc_bat_dau, thu_tu_hoc_ky),
        CONSTRAINT ck_hoc_ky_nam_bat_dau CHECK (nam_hoc_bat_dau BETWEEN 2000 AND 2100),
        CONSTRAINT ck_hoc_ky_nam_lien_ke CHECK (nam_hoc_ket_thuc = nam_hoc_bat_dau + 1),
        CONSTRAINT ck_hoc_ky_thu_tu CHECK (thu_tu_hoc_ky IN (1, 2, 3)),
        CONSTRAINT ck_hoc_ky_ngay_hop_le CHECK (ngay_ket_thuc > ngay_bat_dau),
        CONSTRAINT ck_hoc_ky_han_dk_hop_le CHECK (han_ket_thuc_dang_ky > han_bat_dau_dang_ky),
        CONSTRAINT ck_hoc_ky_tin_chi_toi_da CHECK (so_tin_chi_toi_da BETWEEN 1 AND 30)
    );
END
GO

-- Danh muc phong hoc vat ly
IF OBJECT_ID(N'dbo.phong_hoc', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.phong_hoc (
        id BIGINT IDENTITY(1,1) NOT NULL,
        ma_phong NVARCHAR(20) NOT NULL,
        toa_nha NVARCHAR(50) NOT NULL,
        tang SMALLINT NOT NULL CONSTRAINT df_phong_hoc_tang DEFAULT 1,
        suc_chua SMALLINT NOT NULL,
        loai_phong NVARCHAR(20) NOT NULL CONSTRAINT df_phong_hoc_loai DEFAULT N'LY_THUYET',
        dang_hoat_dong BIT NOT NULL CONSTRAINT df_phong_hoc_hoat_dong DEFAULT 1,
        CONSTRAINT pk_phong_hoc PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_phong_hoc_ma UNIQUE (ma_phong),
        CONSTRAINT ck_phong_hoc_tang CHECK (tang BETWEEN 1 AND 30),
        CONSTRAINT ck_phong_hoc_suc_chua CHECK (suc_chua BETWEEN 10 AND 500),
        CONSTRAINT ck_phong_hoc_loai CHECK (loai_phong IN (N'LY_THUYET', N'THUC_HANH', N'HOI_TRUONG'))
    );
END
GO

-- Lop hoc phan duoc mo theo tung hoc ky va giang vien phu trach
IF OBJECT_ID(N'dbo.lop_hoc_phan', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.lop_hoc_phan (
        id BIGINT IDENTITY(1,1) NOT NULL,
        ma_lop_hoc_phan NVARCHAR(30) NOT NULL,
        hoc_phan_id BIGINT NOT NULL,
        hoc_ky_id BIGINT NOT NULL,
        giang_vien_id BIGINT NOT NULL,
        si_so_toi_da SMALLINT NOT NULL,
        trang_thai NVARCHAR(20) NOT NULL CONSTRAINT df_lop_hoc_phan_trang_thai DEFAULT N'MO_DANG_KY',
        ngay_tao DATETIME2 NOT NULL CONSTRAINT df_lop_hoc_phan_ngay_tao DEFAULT SYSUTCDATETIME(),
        CONSTRAINT pk_lop_hoc_phan PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_lop_hoc_phan_ma UNIQUE (ma_lop_hoc_phan),
        CONSTRAINT ck_lop_hoc_phan_si_so CHECK (si_so_toi_da BETWEEN 1 AND 300),
        CONSTRAINT ck_lop_hoc_phan_trang_thai CHECK (trang_thai IN (N'MO_DANG_KY', N'DANG_HOC', N'DA_KHOA', N'DA_HUY')),
        CONSTRAINT fk_lop_hoc_phan_hp FOREIGN KEY (hoc_phan_id)
            REFERENCES dbo.hoc_phan (id) ON DELETE NO ACTION ON UPDATE NO ACTION,
        CONSTRAINT fk_lop_hoc_phan_hk FOREIGN KEY (hoc_ky_id)
            REFERENCES dbo.hoc_ky (id) ON DELETE NO ACTION ON UPDATE NO ACTION,
        CONSTRAINT fk_lop_hoc_phan_gv FOREIGN KEY (giang_vien_id)
            REFERENCES dbo.giang_vien (id) ON DELETE NO ACTION ON UPDATE NO ACTION
    );
END
GO

-- Thuc the yeu lich hoc phu thuoc hoan toan vao lop_hoc_phan qua (lop_hoc_phan_id, thu_tu_buoi)
IF OBJECT_ID(N'dbo.lich_hoc', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.lich_hoc (
        id BIGINT IDENTITY(1,1) NOT NULL,
        lop_hoc_phan_id BIGINT NOT NULL,
        thu_tu_buoi SMALLINT NOT NULL,
        phong_hoc_id BIGINT NOT NULL,
        thu_trong_tuan SMALLINT NOT NULL,
        tiet_bat_dau SMALLINT NOT NULL,
        tiet_ket_thuc SMALLINT NOT NULL,
        tuan_bat_dau SMALLINT NOT NULL CONSTRAINT df_lich_hoc_tuan_bd DEFAULT 1,
        tuan_ket_thuc SMALLINT NOT NULL CONSTRAINT df_lich_hoc_tuan_kt DEFAULT 15,
        CONSTRAINT pk_lich_hoc PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_lich_hoc_lop_buoi UNIQUE (lop_hoc_phan_id, thu_tu_buoi),
        CONSTRAINT ck_lich_hoc_thu_tu_buoi CHECK (thu_tu_buoi BETWEEN 1 AND 10),
        CONSTRAINT ck_lich_hoc_thu CHECK (thu_trong_tuan BETWEEN 2 AND 8),
        CONSTRAINT ck_lich_hoc_tiet_bd CHECK (tiet_bat_dau BETWEEN 1 AND 12),
        CONSTRAINT ck_lich_hoc_tiet_kt CHECK (tiet_ket_thuc BETWEEN 1 AND 12),
        CONSTRAINT ck_lich_hoc_tiet_hop_le CHECK (tiet_ket_thuc >= tiet_bat_dau),
        CONSTRAINT ck_lich_hoc_tuan_bd CHECK (tuan_bat_dau BETWEEN 1 AND 25),
        CONSTRAINT ck_lich_hoc_tuan_kt CHECK (tuan_ket_thuc BETWEEN 1 AND 25),
        CONSTRAINT ck_lich_hoc_tuan_hop_le CHECK (tuan_ket_thuc >= tuan_bat_dau),
        CONSTRAINT fk_lich_hoc_lop FOREIGN KEY (lop_hoc_phan_id)
            REFERENCES dbo.lop_hoc_phan (id) ON DELETE CASCADE ON UPDATE NO ACTION,
        CONSTRAINT fk_lich_hoc_phong FOREIGN KEY (phong_hoc_id)
            REFERENCES dbo.phong_hoc (id) ON DELETE NO ACTION ON UPDATE NO ACTION
    );
END
GO

-- Bang giao dich dang ky hoc phan cua sinh vien
IF OBJECT_ID(N'dbo.dang_ky_hoc_phan', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.dang_ky_hoc_phan (
        id BIGINT IDENTITY(1,1) NOT NULL,
        sinh_vien_id BIGINT NOT NULL,
        lop_hoc_phan_id BIGINT NOT NULL,
        thoi_gian_dang_ky DATETIME2 NOT NULL CONSTRAINT df_dang_ky_thoi_gian DEFAULT SYSUTCDATETIME(),
        trang_thai NVARCHAR(20) NOT NULL CONSTRAINT df_dang_ky_trang_thai DEFAULT N'DA_DANG_KY',
        thoi_gian_huy DATETIME2 NULL,
        ly_do_huy NVARCHAR(255) NULL,
        CONSTRAINT pk_dang_ky_hoc_phan PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_dang_ky_sv_lop UNIQUE (sinh_vien_id, lop_hoc_phan_id),
        CONSTRAINT ck_dang_ky_trang_thai CHECK (trang_thai IN (N'DA_DANG_KY', N'DA_HUY')),
        CONSTRAINT ck_dang_ky_thoi_gian_huy CHECK (
            (trang_thai = N'DA_DANG_KY' AND thoi_gian_huy IS NULL)
            OR (trang_thai = N'DA_HUY' AND thoi_gian_huy IS NOT NULL)
        ),
        CONSTRAINT fk_dang_ky_sv FOREIGN KEY (sinh_vien_id)
            REFERENCES dbo.sinh_vien (id) ON DELETE NO ACTION ON UPDATE NO ACTION,
        CONSTRAINT fk_dang_ky_lop FOREIGN KEY (lop_hoc_phan_id)
            REFERENCES dbo.lop_hoc_phan (id) ON DELETE NO ACTION ON UPDATE NO ACTION
    );
END
GO

-- Bang diem 3 thanh phan va trang thai duyet cho tung luot dang ky (diem tong ket = 0.2*CC + 0.3*GK + 0.5*CK)
IF OBJECT_ID(N'dbo.ket_qua_hoc_tap', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ket_qua_hoc_tap (
        id BIGINT IDENTITY(1,1) NOT NULL,
        dang_ky_id BIGINT NOT NULL,
        diem_chuyen_can DECIMAL(4,2) NOT NULL,
        diem_giua_ky DECIMAL(4,2) NOT NULL,
        diem_cuoi_ky DECIMAL(4,2) NOT NULL,
        nguoi_nhap_id BIGINT NULL,
        ngay_cap_nhat DATETIME2 NOT NULL CONSTRAINT df_ket_qua_ngay_cap_nhat DEFAULT SYSUTCDATETIME(),
        trang_thai_duyet NVARCHAR(20) NOT NULL CONSTRAINT df_ket_qua_trang_thai_duyet DEFAULT N'DA_DUYET',
        nguoi_duyet_id BIGINT NULL,
        ngay_duyet DATETIME2 NULL,
        ghi_chu NVARCHAR(255) NULL,
        CONSTRAINT pk_ket_qua_hoc_tap PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_ket_qua_dang_ky UNIQUE (dang_ky_id),
        CONSTRAINT ck_ket_qua_diem_cc CHECK (diem_chuyen_can BETWEEN 0.00 AND 10.00),
        CONSTRAINT ck_ket_qua_diem_gk CHECK (diem_giua_ky BETWEEN 0.00 AND 10.00),
        CONSTRAINT ck_ket_qua_diem_ck CHECK (diem_cuoi_ky BETWEEN 0.00 AND 10.00),
        CONSTRAINT ck_ket_qua_trang_thai_duyet CHECK (trang_thai_duyet IN (N'CHO_DUYET', N'DA_DUYET', N'TU_CHOI')),
        CONSTRAINT fk_ket_qua_dang_ky FOREIGN KEY (dang_ky_id)
            REFERENCES dbo.dang_ky_hoc_phan (id) ON DELETE CASCADE ON UPDATE NO ACTION,
        CONSTRAINT fk_ket_qua_nguoi_nhap FOREIGN KEY (nguoi_nhap_id)
            REFERENCES dbo.tai_khoan (id) ON DELETE SET NULL ON UPDATE NO ACTION,
        CONSTRAINT fk_ket_qua_nguoi_duyet FOREIGN KEY (nguoi_duyet_id)
            REFERENCES dbo.tai_khoan (id) ON DELETE NO ACTION ON UPDATE NO ACTION
    );
END
GO

-- Bang quy doi thang diem chu va diem he 4
IF OBJECT_ID(N'dbo.thang_diem', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.thang_diem (
        id BIGINT IDENTITY(1,1) NOT NULL,
        diem_chu NVARCHAR(5) NOT NULL,
        diem_toi_thieu DECIMAL(4,2) NOT NULL,
        diem_toi_da DECIMAL(4,2) NOT NULL,
        diem_he_4 DECIMAL(3,2) NOT NULL,
        dat_mon BIT NOT NULL,
        CONSTRAINT pk_thang_diem PRIMARY KEY CLUSTERED (id),
        CONSTRAINT uq_thang_diem_chu UNIQUE (diem_chu),
        CONSTRAINT ck_thang_diem_toi_thieu CHECK (diem_toi_thieu BETWEEN 0.00 AND 10.00),
        CONSTRAINT ck_thang_diem_toi_da CHECK (diem_toi_da BETWEEN 0.00 AND 10.00),
        CONSTRAINT ck_thang_diem_khoang CHECK (diem_toi_da >= diem_toi_thieu),
        CONSTRAINT ck_thang_diem_he_4 CHECK (diem_he_4 BETWEEN 0.00 AND 4.00)
    );
END
GO

-- Bang nhat ky kiem toan ghi nhan thao tac nghiep vu va phuc vu do hieu nang
IF OBJECT_ID(N'dbo.nhat_ky_kiem_toan', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.nhat_ky_kiem_toan (
        id BIGINT IDENTITY(1,1) NOT NULL,
        tai_khoan_id BIGINT NULL,
        bang_tac_dong NVARCHAR(64) NOT NULL,
        ban_ghi_id BIGINT NULL,
        loai_hanh_dong NVARCHAR(30) NOT NULL,
        trang_thai NVARCHAR(20) NOT NULL CONSTRAINT df_nhat_ky_trang_thai DEFAULT N'THANH_CONG',
        du_lieu_cu NVARCHAR(MAX) NULL,
        du_lieu_moi NVARCHAR(MAX) NULL,
        dia_chi_ip NVARCHAR(45) NULL,
        thoi_gian_thuc_hien DATETIME2 NOT NULL CONSTRAINT df_nhat_ky_thoi_gian DEFAULT SYSUTCDATETIME(),
        CONSTRAINT pk_nhat_ky_kiem_toan PRIMARY KEY CLUSTERED (id),
        CONSTRAINT ck_nhat_ky_loai_hanh_dong CHECK (
            loai_hanh_dong IN (N'THEM', N'SUA', N'XOA', N'DANG_KY', N'HUY_DANG_KY', N'NHAP_DIEM', N'DANG_NHAP')
        ),
        CONSTRAINT ck_nhat_ky_trang_thai CHECK (trang_thai IN (N'THANH_CONG', N'THAT_BAI')),
        CONSTRAINT fk_nhat_ky_tai_khoan FOREIGN KEY (tai_khoan_id)
            REFERENCES dbo.tai_khoan (id) ON DELETE SET NULL ON UPDATE NO ACTION
    );
END
GO
