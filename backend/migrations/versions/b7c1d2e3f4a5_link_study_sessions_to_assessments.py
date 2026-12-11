"""link study sessions to assessments

Revision ID: b7c1d2e3f4a5
Revises: a91d2c7f5e10
Create Date: 2026-12-10 12:00:00.000000

"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = "b7c1d2e3f4a5"
down_revision: Union[str, Sequence[str], None] = "a91d2c7f5e10"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Relie la séance de révision créée automatiquement à son évaluation."""
    with op.batch_alter_table("study_sessions", schema=None) as batch_op:
        batch_op.add_column(
            sa.Column("assessment_id", sa.Integer(), nullable=True)
        )
        batch_op.create_foreign_key(
            "fk_study_sessions_assessment_id",
            "assessments",
            ["assessment_id"],
            ["id"],
            ondelete="CASCADE",
        )
        batch_op.create_unique_constraint(
            "uq_study_sessions_assessment_id",
            ["assessment_id"],
        )


def downgrade() -> None:
    """Retire le lien entre séances et évaluations."""
    with op.batch_alter_table("study_sessions", schema=None) as batch_op:
        batch_op.drop_constraint(
            "uq_study_sessions_assessment_id",
            type_="unique",
        )
        batch_op.drop_constraint(
            "fk_study_sessions_assessment_id",
            type_="foreignkey",
        )
        batch_op.drop_column("assessment_id")
