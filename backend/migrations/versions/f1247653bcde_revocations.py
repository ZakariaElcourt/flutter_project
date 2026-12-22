"""Per-session logout."""
from alembic import op
import sqlalchemy as sa

revision = "f1247653bcde"
down_revision = "e9af832bd761"


def upgrade():
    op.create_table("revoked_tokens",
                    sa.Column("token_id", sa.String(), primary_key=True),
                    sa.Column("expires", sa.Integer(), nullable=False),
                    if_not_exists=True)
    op.create_index("ix_revoked_tokens_expires", "revoked_tokens", ["expires"], if_not_exists=True)


def downgrade():
    op.drop_table("revoked_tokens")
