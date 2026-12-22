"""Add revision workspace without modifying existing academic records."""
from alembic import op
import sqlalchemy as sa

revision = "d91bc872a310"
down_revision = "c4e8f1a2b3d6"
branch_labels = None
depends_on = None


def link(name, table):
    return sa.Column(name, sa.Integer, sa.ForeignKey(table + ".id", ondelete="CASCADE"), nullable=False)


def create(name, *fields):
    op.create_table(name, sa.Column("id", sa.Integer, primary_key=True),
                    link("user_id", "users"), *fields, if_not_exists=True)
    op.create_index(f"ix_{name}_user_id", name, ["user_id"], if_not_exists=True)


def upgrade():
    create("semesters", sa.Column("title", sa.String(100), nullable=False),
           sa.Column("start", sa.Date, nullable=False), sa.Column("end", sa.Date, nullable=False))
    create("exams", link("semester_id", "semesters"), link("module_id", "modules"),
           sa.Column("title", sa.String(100), nullable=False), sa.Column("day", sa.Date, nullable=False))
    create("practice_decks", link("module_id", "modules"),
           sa.Column("title", sa.String(255), nullable=False), sa.Column("cards", sa.JSON, nullable=False))
    create("practice_attempts", link("deck_id", "practice_decks"),
           sa.Column("day", sa.Date, nullable=False), sa.Column("mode", sa.String(12), nullable=False),
           sa.Column("correct", sa.Integer, nullable=False), sa.Column("total", sa.Integer, nullable=False))


def downgrade():
    for table in ("practice_attempts", "practice_decks", "exams", "semesters"):
        op.drop_table(table)
