from django.db import migrations, models
import django.db.models.deletion
from django.db.models import Q


# Bo sung cot va rang buoc cho quy trinh giang vien nhap diem -> phong dao tao duyet vao CSDL
DS_SQL_DUYET_DIEM = [
    """
    IF COL_LENGTH(N'dbo.ket_qua_hoc_tap', N'trang_thai_duyet') IS NULL
        ALTER TABLE dbo.ket_qua_hoc_tap
            ADD trang_thai_duyet NVARCHAR(20) NOT NULL
                CONSTRAINT df_ket_qua_trang_thai_duyet DEFAULT N'DA_DUYET';
    """,
    """
    IF COL_LENGTH(N'dbo.ket_qua_hoc_tap', N'nguoi_duyet_id') IS NULL
        ALTER TABLE dbo.ket_qua_hoc_tap
            ADD nguoi_duyet_id BIGINT NULL,
                ngay_duyet DATETIME2 NULL;
    """,
    """
    IF OBJECT_ID(N'dbo.ck_ket_qua_trang_thai_duyet', N'C') IS NULL
        ALTER TABLE dbo.ket_qua_hoc_tap
            ADD CONSTRAINT ck_ket_qua_trang_thai_duyet
                CHECK (trang_thai_duyet IN (N'CHO_DUYET', N'DA_DUYET', N'TU_CHOI'));
    """,
    """
    IF OBJECT_ID(N'dbo.fk_ket_qua_nguoi_duyet', N'F') IS NULL
        ALTER TABLE dbo.ket_qua_hoc_tap
            ADD CONSTRAINT fk_ket_qua_nguoi_duyet FOREIGN KEY (nguoi_duyet_id)
                REFERENCES dbo.tai_khoan (id) ON DELETE NO ACTION ON UPDATE NO ACTION;
    """,
]


class Migration(migrations.Migration):
    dependencies = [
        ("dang_ky", "0003_diem_ba_thanh_phan_utt"),
    ]

    operations = [
        migrations.SeparateDatabaseAndState(
            database_operations=[
                migrations.RunSQL(sql=DS_SQL_DUYET_DIEM, reverse_sql=migrations.RunSQL.noop),
            ],
            state_operations=[
                migrations.AddField(
                    model_name="ketquahoctap",
                    name="trang_thai_duyet",
                    field=models.CharField(db_default="DA_DUYET", default="DA_DUYET", max_length=20),
                ),
                migrations.AddField(
                    model_name="ketquahoctap",
                    name="nguoi_duyet",
                    field=models.ForeignKey(
                        blank=True,
                        db_column="nguoi_duyet_id",
                        null=True,
                        on_delete=django.db.models.deletion.PROTECT,
                        related_name="ds_ket_qua_da_duyet",
                        to="dang_ky.taikhoan",
                    ),
                ),
                migrations.AddField(
                    model_name="ketquahoctap",
                    name="ngay_duyet",
                    field=models.DateTimeField(blank=True, null=True),
                ),
                migrations.AddConstraint(
                    model_name="ketquahoctap",
                    constraint=models.CheckConstraint(
                        condition=Q(trang_thai_duyet__in=["CHO_DUYET", "DA_DUYET", "TU_CHOI"]),
                        name="ck_ket_qua_trang_thai_duyet",
                    ),
                ),
            ],
        ),
    ]
