from fastapi import APIRouter, Depends
from domain.models import User, UserLogin, ConfirmUser
from services.auth_service import AuthService

router = APIRouter()
auth_service = AuthService()

@router.get("/health")
async def root():
    return {"status_code": 200}

@router.post("/signup")

def signup(user:User):
    return auth_service.register_user(user)

@router.post("/login")
def login(user_login: UserLogin):
    return auth_service.login_user(user_login)

@router.post("/confirm")
def confirm(user: ConfirmUser):
    return auth_service.confirm_user(user.username, user.code)
   
    
