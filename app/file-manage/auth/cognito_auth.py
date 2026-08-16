import requests
from jose import jwt
from fastapi import Depends, HTTPException
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials

from core.config import settings

security = HTTPBearer()

JWKS_URL = (
    f"https://cognito-idp.{settings.aws_region}.amazonaws.com/"
    f"{settings.cognito_user_pool_id}/.well-known/jwks.json"
)

jwks = requests.get(JWKS_URL).json()


def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(security),
):
    token = credentials.credentials

    try:
        payload = jwt.decode(
            token,
            jwks,
            algorithms=["RS256"],
            audience=settings.cognito_client_id,
        )

        return {
            "user_id": payload["sub"],
            "username": payload.get("username"),
            "email": payload.get("email"),
        }

    except Exception:
        raise HTTPException(
            status_code=401,
            detail="Invalid or expired token",
        )