import os
from email.message import EmailMessage

import aiosmtplib
from dotenv import load_dotenv

load_dotenv()


async def send_otp_email(receiver_email: str, otp: str):

    smtp_email = os.getenv("SMTP_EMAIL")
    smtp_password = os.getenv("SMTP_PASSWORD")

    if not smtp_email or not smtp_password:
        raise ValueError("SMTP credentials are not configured.")

    message = EmailMessage()

    message["From"] = smtp_email
    message["To"] = receiver_email
    message["Subject"] = "NovaChat - Password Reset OTP"

    message.set_content(
        f"""
Hello,

Your NovaChat password reset OTP is: {otp}

This OTP is valid for 5 minutes.

If you did not request a password reset, please ignore this email.

Regards,
NovaChat Team
"""
    )

    await aiosmtplib.send(
        message,
        hostname="smtp.gmail.com",
        port=587,
        start_tls=True,
        username=smtp_email,
        password=smtp_password
    )