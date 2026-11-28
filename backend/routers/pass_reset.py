import secrets
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from database import get_db
from models.user import User

from schemas.pass_reset import (
    ForgotPasswordRequest,
    ForgotPasswordResponse,
    ResetPasswordRequest,
    ResetPasswordResponse
)

from crud.pass_reset import (
    create_otp,
    get_latest_otp,
    update_otp_attempts
)

from services.pass_reset import send_otp_email
from security.passhash import hash_password, verify_password


router = APIRouter(
    prefix="/auth",
    tags=["Password Reset"]
)



@router.post(
    "/forgot-password",
    response_model=ForgotPasswordResponse
)
async def forgot_password(
    request: ForgotPasswordRequest,
    db: Session = Depends(get_db)
):

    user = db.query(User).filter(
        User.email == request.email,
        User.provider == "Normal"
    ).first()


    if not user:
        return {
            "message": "If the email is registered, an OTP has been sent."
        }


    otp = f"{secrets.randbelow(1000000):06d}"

    otp_hash = hash_password(otp)

    expiry_time = (
    datetime.now(timezone.utc).replace(tzinfo=None)
    + timedelta(minutes=5)
)

    create_otp(
        db,
        user.id,
        otp_hash,
        expiry_time
    )

    try:
        await send_otp_email(
            user.email,
            otp
        )

    except Exception:
     raise HTTPException(
            status_code=500,
            detail="Unable to send OTP email. Please try again."
        )

    return {
        "message": "If the email is registered, an OTP has been sent."
    }


@router.post(
    "/reset-password",
    response_model=ResetPasswordResponse
)
def reset_password(
    request: ResetPasswordRequest,
    db: Session = Depends(get_db)
):
    
    user = db.query(User).filter(
    User.email == request.email,
    User.provider == "Normal"
    ).first()

    if not user:
        raise HTTPException(
            status_code=400,
            detail="Invalid email or OTP. Please check your details."
        )

    otp_rec = get_latest_otp(
        db,
        user.id
    )

    if not otp_rec:
        raise HTTPException(
            status_code=400,
            detail="Invalid or expired OTP."
        )

    current_time = datetime.now(timezone.utc).replace(tzinfo=None)
    if current_time > otp_rec.expires_at:
        otp_rec.is_used = True
        db.commit()

        raise HTTPException(
            status_code=400,
            detail="Invalid or expired OTP."
        )

    if otp_rec.attempts >= 5:
        otp_rec.is_used = True
        db.commit()

        raise HTTPException(
            status_code=400,
            detail="Maximum OTP attempts exceeded."
        )

    if not verify_password(
        request.otp,
        otp_rec.otp_hash
    ):

        update_otp_attempts(
            db,
            otp_rec
        )

        raise HTTPException(
            status_code=400,
            detail="Invalid or expired OTP."
        )

    user.hashed_password = hash_password(
        request.new_password
    )

    otp_rec.is_used = True

    db.commit()

    return {
        "message": "Password reset successfully."
    }