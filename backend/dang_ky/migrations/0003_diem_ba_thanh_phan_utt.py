from decimal import Decimal
from django.db import migrations, models
from django.db.models import Q


# Chuyen bang ket_qua_hoc_tap sang 3 cot diem thanh phan an toan tren ca DB da co du lieu va DB moi
DS_SQL_CHUYEN_DOI_DIEM = [
    """
    IF COL_LENGTH(N'dbo.ket_qua_hoc_tap', N'diem_chuyen_can') IS NULL
        ALTER TABLE dbo.ket_qua_hoc_tap
            ADD diem_chuyen_can DECIMAL(4,2) NULL,
                diem_giua_ky DECIMAL(4,2) NULL,
                diem_cuoi_ky DECIMAL(4,2) NULL;
    """,
    """
    IF OBJECT_ID(N'dbo.trg_kiem_toan_ket_qua_hoc_tap', N'TR') IS NOT NULL
        DISABLE TRIGGER dbo.trg_kiem_toan_ket_qua_hoc_tap ON dbo.ket_qua_hoc_tap;
    """,
    """
    IF COL_LENGTH(N'dbo.ket_qua_hoc_tap', N'diem_qua_trinh') IS NOT NULL
    BEGIN
        EXEC(N'
            UPDATE dbo.ket_qua_hoc_tap
            SET diem_chuyen_can = COALESCE(
                    diem_chuyen_can,
                    CAST(CASE WHEN diem_qua_trinh + 0.50 <= 10.00 THEN diem_qua_trinh + 0.50 ELSE 10.00 END AS DECIMAL(4,2))
                ),
                diem_giua_ky = COALESCE(diem_giua_ky, diem_qua_trinh),
                diem_cuoi_ky = COALESCE(diem_cuoi_ky, diem_thi);
        ');
    END;
    """,
    """
    IF EXISTS (SELECT 1 FROM dbo.ket_qua_hoc_tap WHERE diem_chuyen_can IS NULL OR diem_giua_ky IS NULL OR diem_cuoi_ky IS NULL)
    BEGIN
        UPDATE dbo.ket_qua_hoc_tap
        SET diem_chuyen_can = COALESCE(diem_chuyen_can, 0.00),
            diem_giua_ky = COALESCE(diem_giua_ky, 0.00),
            diem_cuoi_ky = COALESCE(diem_cuoi_ky, 0.00);
    END;
    """,
    """
    ALTER TABLE dbo.ket_qua_hoc_tap ALTER COLUMN diem_chuyen_can DECIMAL(4,2) NOT NULL;
    """,
    """
    ALTER TABLE dbo.ket_qua_hoc_tap ALTER COLUMN diem_giua_ky DECIMAL(4,2) NOT NULL;
    """,
    """
    ALTER TABLE dbo.ket_qua_hoc_tap ALTER COLUMN diem_cuoi_ky DECIMAL(4,2) NOT NULL;
    """,
    """
    IF OBJECT_ID(N'dbo.ck_ket_qua_diem_cc', N'C') IS NULL
        ALTER TABLE dbo.ket_qua_hoc_tap ADD CONSTRAINT ck_ket_qua_diem_cc CHECK (diem_chuyen_can BETWEEN 0.00 AND 10.00);
    """,
    """
    IF OBJECT_ID(N'dbo.ck_ket_qua_diem_gk', N'C') IS NULL
        ALTER TABLE dbo.ket_qua_hoc_tap ADD CONSTRAINT ck_ket_qua_diem_gk CHECK (diem_giua_ky BETWEEN 0.00 AND 10.00);
    """,
    """
    IF OBJECT_ID(N'dbo.ck_ket_qua_diem_ck', N'C') IS NULL
        ALTER TABLE dbo.ket_qua_hoc_tap ADD CONSTRAINT ck_ket_qua_diem_ck CHECK (diem_cuoi_ky BETWEEN 0.00 AND 10.00);
    """,
    """
    DECLARE @sql_drop NVARCHAR(MAX) = N'';
    SELECT @sql_drop = @sql_drop
        + N'ALTER TABLE dbo.ket_qua_hoc_tap DROP CONSTRAINT ' + QUOTENAME(cc.name) + N';' + CHAR(10)
    FROM sys.check_constraints cc
    WHERE cc.parent_object_id = OBJECT_ID(N'dbo.ket_qua_hoc_tap')
      AND (
          cc.name IN (N'ck_ket_qua_diem_qt', N'ck_ket_qua_diem_thi')
          OR cc.definition LIKE N'%diem_qua_trinh%'
          OR cc.definition LIKE N'%diem_thi%'
      );
    IF LEN(@sql_drop) > 0
        EXEC(@sql_drop);
    """,
    """
    IF COL_LENGTH(N'dbo.ket_qua_hoc_tap', N'diem_qua_trinh') IS NOT NULL
        ALTER TABLE dbo.ket_qua_hoc_tap DROP COLUMN diem_qua_trinh;
    """,
    """
    IF COL_LENGTH(N'dbo.ket_qua_hoc_tap', N'diem_thi') IS NOT NULL
        ALTER TABLE dbo.ket_qua_hoc_tap DROP COLUMN diem_thi;
    """,
]


class Migration(migrations.Migration):
    dependencies = [
        ("dang_ky", "0002_rang_buoc_toan_ven_sql"),
    ]

    operations = [
        migrations.SeparateDatabaseAndState(
            database_operations=[
                migrations.RunSQL(sql=DS_SQL_CHUYEN_DOI_DIEM, reverse_sql=migrations.RunSQL.noop),
            ],
            state_operations=[
                migrations.RemoveConstraint(model_name="ketquahoctap", name="ck_ket_qua_diem_qt"),
                migrations.RemoveConstraint(model_name="ketquahoctap", name="ck_ket_qua_diem_thi"),
                migrations.RemoveField(model_name="ketquahoctap", name="diem_qua_trinh"),
                migrations.RemoveField(model_name="ketquahoctap", name="diem_thi"),
                migrations.AddField(
                    model_name="ketquahoctap",
                    name="diem_chuyen_can",
                    field=models.DecimalField(decimal_places=2, default=Decimal("0.00"), max_digits=4),
                    preserve_default=False,
                ),
                migrations.AddField(
                    model_name="ketquahoctap",
                    name="diem_giua_ky",
                    field=models.DecimalField(decimal_places=2, default=Decimal("0.00"), max_digits=4),
                    preserve_default=False,
                ),
                migrations.AddField(
                    model_name="ketquahoctap",
                    name="diem_cuoi_ky",
                    field=models.DecimalField(decimal_places=2, default=Decimal("0.00"), max_digits=4),
                    preserve_default=False,
                ),
                migrations.AddConstraint(
                    model_name="ketquahoctap",
                    constraint=models.CheckConstraint(
                        condition=Q(diem_chuyen_can__gte=Decimal("0.00"), diem_chuyen_can__lte=Decimal("10.00")),
                        name="ck_ket_qua_diem_cc",
                    ),
                ),
                migrations.AddConstraint(
                    model_name="ketquahoctap",
                    constraint=models.CheckConstraint(
                        condition=Q(diem_giua_ky__gte=Decimal("0.00"), diem_giua_ky__lte=Decimal("10.00")),
                        name="ck_ket_qua_diem_gk",
                    ),
                ),
                migrations.AddConstraint(
                    model_name="ketquahoctap",
                    constraint=models.CheckConstraint(
                        condition=Q(diem_cuoi_ky__gte=Decimal("0.00"), diem_cuoi_ky__lte=Decimal("10.00")),
                        name="ck_ket_qua_diem_ck",
                    ),
                ),
            ],
        ),
    ]
