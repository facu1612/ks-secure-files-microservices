import os
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    aws_region: str = os.getenv("AWS_REGION", "us-west-2")
    aws_bucket: str = os.getenv("BUCKET_NAME", "fpesoa-testing-uploads")
    presigned_url_expiration: int = int(
        os.getenv("PRESIGNED_URL_EXPIRATION", "300")
    )
    aws_profile: str | None = os.getenv("AWS_PROFILE")
    cognito_user_pool_id: str = os.getenv("COGNITO_USER_POOL_ID")
    cognito_client_id: str = os.getenv("COGNITO_CLIENT_ID")

settings = Settings()