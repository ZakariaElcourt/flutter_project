"""Restore study time from historical assessments."""

from alembic import op


revision = "c4e8f1a2b3d6"
down_revision = "b7c1d2e3f4a5"
branch_labels = None
depends_on = None


def upgrade() -> None:
    # Repair linked sessions edited before their module and date were locked.
    op.execute(
        """
        UPDATE study_sessions AS session
        SET module_id = assessment.module_id,
            session_date = assessment.assessment_date,
            duration_minutes = assessment.study_duration
        FROM assessments AS assessment
        WHERE session.assessment_id = assessment.id
          AND assessment.study_duration > 0
        """
    )
    op.execute(
        """
        INSERT INTO study_sessions (
            module_id, user_id, title, assessment_id, session_date,
            duration_minutes, created_at
        )
        SELECT assessment.module_id, assessment.user_id,
               'Révision — ' || assessment.title, assessment.id,
               assessment.assessment_date, assessment.study_duration,
               assessment.created_at
        FROM assessments AS assessment
        WHERE assessment.study_duration > 0
          AND NOT EXISTS (
              SELECT 1 FROM study_sessions AS session
              WHERE session.assessment_id = assessment.id
          )
        """
    )


def downgrade() -> None:
    # Keep restored study time: these sessions may have been edited since upgrade.
    pass
