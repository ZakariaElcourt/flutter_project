"""Protect completed Pomodoros against duplicate synchronization."""
from alembic import op
import sqlalchemy as sa

revision = "e9af832bd761"
down_revision = "d91bc872a310"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "focus_receipts",
        sa.Column("user_id", sa.Integer, sa.ForeignKey("users.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("end_ms", sa.Integer, primary_key=True),
        if_not_exists=True,
    )


def downgrade():
    op.drop_table("focus_receipts")
