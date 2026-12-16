from django.db import migrations


# Truyen danh sach cau lenh de Django khong cat nho khoi DECLARE/EXEC qua sqlparse.split
DS_SQL_BO_SUNG_RANG_BUOC = [
    """
    DECLARE @sql_thuc_thi NVARCHAR(MAX) = N'';

    SELECT @sql_thuc_thi = @sql_thuc_thi
        + N'ALTER TABLE dbo.' + QUOTENAME(OBJECT_NAME(fk.parent_object_id))
        + N' DROP CONSTRAINT ' + QUOTENAME(fk.name) + N';' + CHAR(10)
    FROM sys.foreign_keys AS fk
    INNER JOIN sys.foreign_key_columns AS fkc
        ON fk.object_id = fkc.constraint_object_id
    INNER JOIN sys.columns AS col
        ON fkc.parent_object_id = col.object_id
       AND fkc.parent_column_id = col.column_id
    WHERE (OBJECT_NAME(fk.parent_object_id) = N'sinh_vien' AND col.name = N'tai_khoan_id')
       OR (OBJECT_NAME(fk.parent_object_id) = N'giang_vien' AND col.name = N'tai_khoan_id')
       OR (OBJECT_NAME(fk.parent_object_id) = N'lich_hoc' AND col.name = N'lop_hoc_phan_id')
       OR (OBJECT_NAME(fk.parent_object_id) = N'ket_qua_hoc_tap' AND col.name IN (N'dang_ky_id', N'nguoi_nhap_id'))
       OR (OBJECT_NAME(fk.parent_object_id) = N'nhat_ky_kiem_toan' AND col.name = N'tai_khoan_id');

    IF LEN(@sql_thuc_thi) > 0
    BEGIN
        EXEC(@sql_thuc_thi);
    END;
    """,
    """
    ALTER TABLE dbo.sinh_vien
        ADD CONSTRAINT fk_sinh_vien_tai_khoan FOREIGN KEY (tai_khoan_id)
        REFERENCES dbo.tai_khoan (id) ON DELETE CASCADE ON UPDATE NO ACTION;
    """,
    """
    ALTER TABLE dbo.giang_vien
        ADD CONSTRAINT fk_giang_vien_tai_khoan FOREIGN KEY (tai_khoan_id)
        REFERENCES dbo.tai_khoan (id) ON DELETE CASCADE ON UPDATE NO ACTION;
    """,
    """
    ALTER TABLE dbo.lich_hoc
        ADD CONSTRAINT fk_lich_hoc_lop FOREIGN KEY (lop_hoc_phan_id)
        REFERENCES dbo.lop_hoc_phan (id) ON DELETE CASCADE ON UPDATE NO ACTION;
    """,
    """
    ALTER TABLE dbo.ket_qua_hoc_tap
        ADD CONSTRAINT fk_ket_qua_dang_ky FOREIGN KEY (dang_ky_id)
        REFERENCES dbo.dang_ky_hoc_phan (id) ON DELETE CASCADE ON UPDATE NO ACTION;
    """,
    """
    ALTER TABLE dbo.ket_qua_hoc_tap
        ADD CONSTRAINT fk_ket_qua_nguoi_nhap FOREIGN KEY (nguoi_nhap_id)
        REFERENCES dbo.tai_khoan (id) ON DELETE SET NULL ON UPDATE NO ACTION;
    """,
    """
    ALTER TABLE dbo.nhat_ky_kiem_toan
        ADD CONSTRAINT fk_nhat_ky_tai_khoan FOREIGN KEY (tai_khoan_id)
        REFERENCES dbo.tai_khoan (id) ON DELETE SET NULL ON UPDATE NO ACTION;
    """,
    """
    IF NOT EXISTS (
        SELECT 1 FROM sys.default_constraints dc
        INNER JOIN sys.columns c ON dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id
        WHERE dc.parent_object_id = OBJECT_ID(N'dbo.khoa') AND c.name = N'ngay_tao'
    )
        ALTER TABLE dbo.khoa ADD CONSTRAINT df_khoa_ngay_tao DEFAULT SYSUTCDATETIME() FOR ngay_tao;
    """,
    """
    IF NOT EXISTS (
        SELECT 1 FROM sys.default_constraints dc
        INNER JOIN sys.columns c ON dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id
        WHERE dc.parent_object_id = OBJECT_ID(N'dbo.tai_khoan') AND c.name = N'ngay_tao'
    )
        ALTER TABLE dbo.tai_khoan ADD CONSTRAINT df_tai_khoan_ngay_tao DEFAULT SYSUTCDATETIME() FOR ngay_tao;
    """,
    """
    IF NOT EXISTS (
        SELECT 1 FROM sys.default_constraints dc
        INNER JOIN sys.columns c ON dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id
        WHERE dc.parent_object_id = OBJECT_ID(N'dbo.lop_hoc_phan') AND c.name = N'ngay_tao'
    )
        ALTER TABLE dbo.lop_hoc_phan ADD CONSTRAINT df_lop_hoc_phan_ngay_tao DEFAULT SYSUTCDATETIME() FOR ngay_tao;
    """,
    """
    IF NOT EXISTS (
        SELECT 1 FROM sys.default_constraints dc
        INNER JOIN sys.columns c ON dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id
        WHERE dc.parent_object_id = OBJECT_ID(N'dbo.dang_ky_hoc_phan') AND c.name = N'thoi_gian_dang_ky'
    )
        ALTER TABLE dbo.dang_ky_hoc_phan ADD CONSTRAINT df_dang_ky_thoi_gian DEFAULT SYSUTCDATETIME() FOR thoi_gian_dang_ky;
    """,
    """
    IF NOT EXISTS (
        SELECT 1 FROM sys.default_constraints dc
        INNER JOIN sys.columns c ON dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id
        WHERE dc.parent_object_id = OBJECT_ID(N'dbo.ket_qua_hoc_tap') AND c.name = N'ngay_cap_nhat'
    )
        ALTER TABLE dbo.ket_qua_hoc_tap ADD CONSTRAINT df_ket_qua_ngay_cap_nhat DEFAULT SYSUTCDATETIME() FOR ngay_cap_nhat;
    """,
    """
    IF NOT EXISTS (
        SELECT 1 FROM sys.default_constraints dc
        INNER JOIN sys.columns c ON dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id
        WHERE dc.parent_object_id = OBJECT_ID(N'dbo.nhat_ky_kiem_toan') AND c.name = N'thoi_gian_thuc_hien'
    )
        ALTER TABLE dbo.nhat_ky_kiem_toan ADD CONSTRAINT df_nhat_ky_thoi_gian DEFAULT SYSUTCDATETIME() FOR thoi_gian_thuc_hien;
    """,
]


class Migration(migrations.Migration):
    dependencies = [
        ("dang_ky", "0001_initial"),
    ]

    operations = [
        migrations.RunSQL(sql=DS_SQL_BO_SUNG_RANG_BUOC, reverse_sql=migrations.RunSQL.noop),
    ]
