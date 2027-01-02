"""Gửi một SMS xác thực qua điện thoại Android đã liên kết với TextBee."""
import json
from http.client import HTTPException, HTTPSConnection

from flask import current_app


def send_otp(phone, code):
    """Chỉ xác nhận TextBee đã nhận yêu cầu, không suy đoán trạng thái giao SMS."""
    config = current_app.config
    payload = {
        'recipients': [phone],
        'message': (f'Ma OTP cua ban la {code}. '
                    f'Ma co hieu luc trong {config["OTP_TTL_SECONDS"] // 60} phut. '
                    'Vui long khong chia se ma nay cho bat ky ai.'),
    }
    if config['TEXTBEE_DEVICE_ID']:
        payload['deviceId'] = config['TEXTBEE_DEVICE_ID']
    slot = config['TEXTBEE_SIM']
    if slot:
        if len(slot) != 1 or slot not in '12345678':
            current_app.logger.error('Invalid TEXTBEE_SIM')
            return False
        payload['sim'] = int(slot)

    connection = HTTPSConnection('api.textbee.dev', timeout=8)
    try:
        connection.request('POST', '/api/v1/gateway/send-sms', json.dumps(payload),
                           {'Content-Type': 'application/json', 'x-api-key': config['TEXTBEE_API_KEY']})
        response = connection.getresponse()
        if response.status != 200:
            current_app.logger.warning('TextBee HTTP %d', response.status)
            return False
        result = json.loads(response.read(16384))
        data = result.get('data') if isinstance(result, dict) else None
        return (isinstance(data, dict) and data.get('success') is True
                and bool(data.get('smsBatchId')) and data.get('recipientCount') == 1)
    except (HTTPException, OSError, ValueError):
        # Provider errors may contain the request body or credentials.
        current_app.logger.warning('TextBee request failed or returned invalid data')
        return False
    finally:
        connection.close()
