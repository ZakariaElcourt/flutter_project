"""Configuration locale des tests; la clé n'est jamais utilisée hors test."""

import os
import tempfile

os.environ["APP_ENV"] = "test"
os.environ["JWT_SECRET_KEY"] = "test-only-secret-key-never-use-in-production"
os.environ["UPLOADS_DIR"] = tempfile.mkdtemp(prefix="ai-learning-test-uploads-")
