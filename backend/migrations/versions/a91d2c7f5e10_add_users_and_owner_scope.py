"""add authentication users and nullable ownership links

Revision ID: a91d2c7f5e10
Revises: 3342bcc42beb
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = "a91d2c7f5e10"
down_revision: Union[str, Sequence[str], None] = "3342bcc42beb"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


_NAMING_CONVENTION = {
    "uq": "uq_%(table_name)s_%(column_0_name)s",
}


def upgrade() -> None:
    """Add auth and ownership without assigning legacy rows to an account."""
    connection = op.get_bind()
    connection.execute(sa.text("PRAGMA foreign_keys=OFF"))
    try:
        _upgrade_schema()
    finally:
        connection.execute(sa.text("PRAGMA foreign_keys=ON"))


def _upgrade_schema() -> None:
    op.create_table(
        "users",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("email", sa.String(length=320), nullable=False),
        sa.Column("hashed_password", sa.String(length=512), nullable=False),
        sa.Column(
            "is_active",
            sa.Boolean(),
            nullable=False,
            server_default=sa.text("1"),
        ),
        sa.Column("created_at", sa.DateTime(), nullable=False),
        sa.Column("updated_at", sa.DateTime(), nullable=False),
        sa.UniqueConstraint("email", name="uq_users_email"),
    )

    with op.batch_alter_table(
        "modules",
        naming_convention=_NAMING_CONVENTION,
    ) as batch_op:
        batch_op.drop_constraint("uq_modules_code", type_="unique")
        batch_op.add_column(sa.Column("user_id", sa.Integer(), nullable=True))
        batch_op.create_foreign_key(
            "fk_modules_user_id_users",
            "users",
            ["user_id"],
            ["id"],
            ondelete="CASCADE",
        )
        batch_op.create_unique_constraint(
            "uq_modules_user_id_code",
            ["user_id", "code"],
        )
        batch_op.create_unique_constraint(
            "uq_modules_id_user_id",
            ["id", "user_id"],
        )
        batch_op.create_index("ix_modules_user_id", ["user_id"])

    with op.batch_alter_table("student_profile") as batch_op:
        batch_op.add_column(sa.Column("user_id", sa.Integer(), nullable=True))
        batch_op.create_foreign_key(
            "fk_student_profile_user_id_users",
            "users",
            ["user_id"],
            ["id"],
            ondelete="CASCADE",
        )
        batch_op.create_unique_constraint(
            "uq_student_profile_user_id",
            ["user_id"],
        )
        batch_op.create_unique_constraint(
            "uq_student_profile_id_user_id",
            ["id", "user_id"],
        )

    with op.batch_alter_table("user_preferences") as batch_op:
        batch_op.add_column(sa.Column("user_id", sa.Integer(), nullable=True))
        batch_op.create_foreign_key(
            "fk_user_preferences_user_id_users",
            "users",
            ["user_id"],
            ["id"],
            ondelete="CASCADE",
        )
        batch_op.create_unique_constraint(
            "uq_user_preferences_user_id",
            ["user_id"],
        )

    with op.batch_alter_table("assessments") as batch_op:
        batch_op.add_column(sa.Column("user_id", sa.Integer(), nullable=True))
        batch_op.create_foreign_key(
            "fk_assessments_user_id_users",
            "users",
            ["user_id"],
            ["id"],
            ondelete="CASCADE",
        )
        batch_op.create_foreign_key(
            "fk_assessments_module_owner",
            "modules",
            ["module_id", "user_id"],
            ["id", "user_id"],
            ondelete="CASCADE",
        )
        batch_op.create_index("ix_assessments_user_id", ["user_id"])

    with op.batch_alter_table("study_sessions") as batch_op:
        batch_op.add_column(sa.Column("user_id", sa.Integer(), nullable=True))
        batch_op.create_foreign_key(
            "fk_study_sessions_user_id_users",
            "users",
            ["user_id"],
            ["id"],
            ondelete="CASCADE",
        )
        batch_op.create_foreign_key(
            "fk_study_sessions_module_owner",
            "modules",
            ["module_id", "user_id"],
            ["id", "user_id"],
            ondelete="CASCADE",
        )
        batch_op.create_index("ix_study_sessions_user_id", ["user_id"])


def downgrade() -> None:
    """Refuse a downgrade that would remove accounts or ownership mappings."""
    connection = op.get_bind()
    connection.execute(sa.text("PRAGMA foreign_keys=OFF"))
    try:
        _downgrade_schema(connection)
    finally:
        connection.execute(sa.text("PRAGMA foreign_keys=ON"))


def _downgrade_schema(connection: sa.Connection) -> None:
    has_users = connection.execute(
        sa.text("SELECT EXISTS (SELECT 1 FROM users)")
    ).scalar_one()
    has_owned_rows = any(
        connection.execute(
            sa.text(
                f"SELECT EXISTS (SELECT 1 FROM {table} WHERE user_id IS NOT NULL)"
            )
        ).scalar_one()
        for table in (
            "student_profile",
            "user_preferences",
            "modules",
            "assessments",
            "study_sessions",
        )
    )
    if has_users or has_owned_rows:
        raise RuntimeError(
            "Downgrade refusé : il supprimerait des comptes ou leurs "
            "associations de propriété."
        )

    with op.batch_alter_table("study_sessions") as batch_op:
        batch_op.drop_index("ix_study_sessions_user_id")
        batch_op.drop_constraint("fk_study_sessions_module_owner", type_="foreignkey")
        batch_op.drop_constraint("fk_study_sessions_user_id_users", type_="foreignkey")
        batch_op.drop_column("user_id")

    with op.batch_alter_table("assessments") as batch_op:
        batch_op.drop_index("ix_assessments_user_id")
        batch_op.drop_constraint("fk_assessments_module_owner", type_="foreignkey")
        batch_op.drop_constraint("fk_assessments_user_id_users", type_="foreignkey")
        batch_op.drop_column("user_id")

    with op.batch_alter_table("user_preferences") as batch_op:
        batch_op.drop_constraint("uq_user_preferences_user_id", type_="unique")
        batch_op.drop_constraint(
            "fk_user_preferences_user_id_users",
            type_="foreignkey",
        )
        batch_op.drop_column("user_id")

    with op.batch_alter_table("student_profile") as batch_op:
        batch_op.drop_constraint("uq_student_profile_id_user_id", type_="unique")
        batch_op.drop_constraint("uq_student_profile_user_id", type_="unique")
        batch_op.drop_constraint(
            "fk_student_profile_user_id_users",
            type_="foreignkey",
        )
        batch_op.drop_column("user_id")

    with op.batch_alter_table(
        "modules",
        naming_convention=_NAMING_CONVENTION,
    ) as batch_op:
        batch_op.drop_index("ix_modules_user_id")
        batch_op.drop_constraint("uq_modules_id_user_id", type_="unique")
        batch_op.drop_constraint("uq_modules_user_id_code", type_="unique")
        batch_op.drop_constraint("fk_modules_user_id_users", type_="foreignkey")
        batch_op.drop_column("user_id")
        batch_op.create_unique_constraint("uq_modules_code", ["code"])

    op.drop_table("users")
