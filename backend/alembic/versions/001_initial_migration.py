"""Initial migration - create all tables

Revision ID: 001
Revises: 
Create Date: 2026-05-15

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision = '001'
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    # Create users table
    op.create_table(
        'users',
        sa.Column('id', sa.Integer(), nullable=False),
        sa.Column('full_name', sa.String(length=255), nullable=False),
        sa.Column('email', sa.String(length=255), nullable=False),
        sa.Column('hashed_password', sa.String(length=255), nullable=False),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default='true'),
        sa.Column('timezone', sa.String(length=50), nullable=False, server_default='UTC'),
        sa.Column('created_at', sa.DateTime(), nullable=False, server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(), nullable=False, server_default=sa.text('now()')),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index('ix_users_id', 'users', ['id'])
    op.create_index('ix_users_email', 'users', ['email'], unique=True)
    
    # Create medications table
    op.create_table(
        'medications',
        sa.Column('id', sa.Integer(), nullable=False),
        sa.Column('user_id', sa.Integer(), nullable=False),
        sa.Column('name', sa.String(length=255), nullable=False),
        sa.Column('dosage', sa.String(length=100), nullable=False),
        sa.Column('form', sa.String(length=100), nullable=True),
        sa.Column('instructions', sa.Text(), nullable=True),
        sa.Column('start_date', sa.Date(), nullable=False),
        sa.Column('end_date', sa.Date(), nullable=True),
        sa.Column('frequency_type', sa.Enum('DAILY', 'WEEKLY', 'CUSTOM', 'AS_NEEDED', name='frequencytype'), nullable=False, server_default='DAILY'),
        sa.Column('frequency_interval', sa.Integer(), nullable=False, server_default='1'),
        sa.Column('created_at', sa.DateTime(), nullable=False, server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(), nullable=False, server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index('ix_medications_id', 'medications', ['id'])
    op.create_index('ix_medications_user_id', 'medications', ['user_id'])
    
    # Create reminders table
    op.create_table(
        'reminders',
        sa.Column('id', sa.Integer(), nullable=False),
        sa.Column('medication_id', sa.Integer(), nullable=False),
        sa.Column('reminder_time', sa.String(length=5), nullable=False),
        sa.Column('days_of_week', postgresql.JSON(astext_type=sa.Text()), nullable=True),
        sa.Column('enabled', sa.Boolean(), nullable=False, server_default='true'),
        sa.Column('last_triggered_at', sa.DateTime(), nullable=True),
        sa.Column('next_trigger_at', sa.DateTime(), nullable=True),
        sa.Column('created_at', sa.DateTime(), nullable=False, server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(), nullable=False, server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['medication_id'], ['medications.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index('ix_reminders_id', 'reminders', ['id'])
    op.create_index('ix_reminders_medication_id', 'reminders', ['medication_id'])
    op.create_index('ix_reminders_next_trigger_at', 'reminders', ['next_trigger_at'])
    
    # Create interaction_warnings table
    op.create_table(
        'interaction_warnings',
        sa.Column('id', sa.Integer(), nullable=False),
        sa.Column('user_id', sa.Integer(), nullable=False),
        sa.Column('medication_a', sa.String(length=255), nullable=False),
        sa.Column('medication_b', sa.String(length=255), nullable=False),
        sa.Column('severity', sa.Enum('LOW', 'MODERATE', 'HIGH', 'UNKNOWN', name='severitylevel'), nullable=False, server_default='UNKNOWN'),
        sa.Column('message', sa.Text(), nullable=False),
        sa.Column('source', sa.String(length=100), nullable=True),
        sa.Column('raw_payload', postgresql.JSON(astext_type=sa.Text()), nullable=True),
        sa.Column('checked_at', sa.DateTime(), nullable=False, server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index('ix_interaction_warnings_id', 'interaction_warnings', ['id'])
    op.create_index('ix_interaction_warnings_user_id', 'interaction_warnings', ['user_id'])
    op.create_index('ix_interaction_warnings_checked_at', 'interaction_warnings', ['checked_at'])
    
    # Create medication_logs table
    op.create_table(
        'medication_logs',
        sa.Column('id', sa.Integer(), nullable=False),
        sa.Column('user_id', sa.Integer(), nullable=False),
        sa.Column('medication_id', sa.Integer(), nullable=False),
        sa.Column('scheduled_time', sa.DateTime(), nullable=False),
        sa.Column('action', sa.Enum('TAKEN', 'SKIPPED', 'DELAYED', name='logaction'), nullable=False),
        sa.Column('action_time', sa.DateTime(), nullable=False, server_default=sa.text('now()')),
        sa.Column('notes', sa.Text(), nullable=True),
        sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['medication_id'], ['medications.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index('ix_medication_logs_id', 'medication_logs', ['id'])
    op.create_index('ix_medication_logs_user_id', 'medication_logs', ['user_id'])
    op.create_index('ix_medication_logs_medication_id', 'medication_logs', ['medication_id'])
    op.create_index('ix_medication_logs_scheduled_time', 'medication_logs', ['scheduled_time'])


def downgrade() -> None:
    op.drop_table('medication_logs')
    op.drop_table('interaction_warnings')
    op.drop_table('reminders')
    op.drop_table('medications')
    op.drop_table('users')
    
    # Drop enums
    op.execute('DROP TYPE IF EXISTS logaction')
    op.execute('DROP TYPE IF EXISTS severitylevel')
    op.execute('DROP TYPE IF EXISTS frequencytype')
