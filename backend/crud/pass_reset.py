from sqlalchemy.orm import Session
from sqlalchemy import desc
from models.pass_reset import PasswordResetOTP


def create_otp(db: Session, user_id: int, otp_hash: str, expires_at):

    otp_record = PasswordResetOTP(
        user_id=user_id,
        otp_hash=otp_hash,
        expires_at=expires_at
    )

    db.add(otp_record)
    db.commit()
    db.refresh(otp_record)

    return otp_record


def get_latest_otp(db: Session, user_id: int):

    return (
        db.query(PasswordResetOTP)
        .filter(
            PasswordResetOTP.user_id == user_id,
            PasswordResetOTP.is_used == False
        )
        .order_by(desc(PasswordResetOTP.created_at))
        .first()
    )


def update_otp_attempts(db: Session, otp_record):

    otp_record.attempts += 1

    db.commit()
    db.refresh(otp_record)

    return otp_record


def mark_otp_used(db: Session, otp_record):

    otp_record.is_used = True

    db.commit()
    db.refresh(otp_record)

    return otp_record