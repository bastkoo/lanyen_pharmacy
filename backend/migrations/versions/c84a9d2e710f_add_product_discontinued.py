"""Thêm trạng thái ngưng sử dụng thuốc, giữ nguyên dữ liệu đang có."""
from alembic import op
import sqlalchemy as sa

revision = 'c84a9d2e710f'
down_revision = 'b7d20a81c649'
branch_labels = None
depends_on = None


def upgrade():
    op.add_column('Thuoc', sa.Column('NgungSuDung', sa.Boolean(), nullable=False,
                                   server_default=sa.false()))


def downgrade():
    op.drop_column('Thuoc', 'NgungSuDung')
