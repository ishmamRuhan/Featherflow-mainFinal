"""Firebase service layer for Firestore and FCM"""

import os
import logging

logger = logging.getLogger(__name__)

_db = None
_messaging = None
_initialized = False


def _init_firebase():
    global _db, _messaging, _initialized
    if _initialized:
        return

    cred_path = os.environ.get('FIREBASE_CREDENTIALS_PATH', '')
    if not cred_path or not os.path.isfile(cred_path):
        _initialized = True
        return

    try:
        import firebase_admin
        from firebase_admin import credentials, firestore, messaging

        if not firebase_admin._apps:
            cred = credentials.Certificate(cred_path)
            firebase_admin.initialize_app(cred)

        _db = firestore.client()
        _messaging = messaging
        logger.info('Firebase initialized')
    except Exception as exc:
        logger.warning('Firebase init failed: %s', exc)

    _initialized = True


_init_firebase()


class ChatService:
    _PATH = 'chat_messages/{conv_id}/messages'

    @staticmethod
    def send_message(conv_id, sender_id, role, content):
        if _db is None:
            return None
        try:
            col = _db.collection(f'chat_messages/{conv_id}/messages')
            from google.cloud.firestore_v1 import SERVER_TIMESTAMP
            doc_ref = col.add({
                'sender_id': sender_id,
                'role': role,
                'content': content,
                'created_at': SERVER_TIMESTAMP,
            })
            return doc_ref[1].id
        except Exception as exc:
            logger.warning('ChatService.send_message failed: %s', exc)
            return None

    @staticmethod
    def get_messages(conv_id, limit=50):
        if _db is None:
            return []
        try:
            col = _db.collection(f'chat_messages/{conv_id}/messages')
            docs = col.order_by('created_at').limit_to_last(limit).get()
            return [{'id': d.id, **d.to_dict()} for d in docs]
        except Exception as exc:
            logger.warning('ChatService.get_messages failed: %s', exc)
            return []


class NotificationService:
    @staticmethod
    def send_push(fcm_token, title, body, data=None):
        if _messaging is None or not fcm_token:
            return None
        try:
            from firebase_admin.messaging import Message, Notification
            msg = Message(
                notification=Notification(title=title, body=body),
                data={str(k): str(v) for k, v in (data or {}).items()},
                token=fcm_token,
            )
            return _messaging.send(msg)
        except Exception as exc:
            logger.warning('NotificationService.send_push failed: %s', exc)
            return None

    @staticmethod
    def save_notification(user_id, title, body, notif_type, resource_id=None):
        if _db is None:
            return None
        try:
            from google.cloud.firestore_v1 import SERVER_TIMESTAMP
            col = _db.collection(f'notifications/{user_id}')
            doc_ref = col.add({
                'title': title,
                'body': body,
                'type': notif_type,
                'resource_id': resource_id,
                'read': False,
                'created_at': SERVER_TIMESTAMP,
            })
            return doc_ref[1].id
        except Exception as exc:
            logger.warning('NotificationService.save_notification failed: %s', exc)
            return None


class DeliveryTrackingService:
    @staticmethod
    def update_location(order_id, rider_id, lat, lng):
        if _db is None:
            return
        try:
            from google.cloud.firestore_v1 import SERVER_TIMESTAMP
            _db.collection('delivery_tracking').document(str(order_id)).set({
                'rider_id': rider_id,
                'lat': lat,
                'lng': lng,
                'updated_at': SERVER_TIMESTAMP,
            }, merge=True)
        except Exception as exc:
            logger.warning('DeliveryTrackingService.update_location failed: %s', exc)

    @staticmethod
    def get_location(order_id):
        if _db is None:
            return None
        try:
            doc = _db.collection('delivery_tracking').document(str(order_id)).get()
            return doc.to_dict() if doc.exists else None
        except Exception as exc:
            logger.warning('DeliveryTrackingService.get_location failed: %s', exc)
            return None


class ScanStatusService:
    @staticmethod
    def update_status(scan_id, status, result=None):
        if _db is None:
            return
        try:
            from google.cloud.firestore_v1 import SERVER_TIMESTAMP
            payload = {'status': status, 'updated_at': SERVER_TIMESTAMP}
            if result is not None:
                payload['result'] = result
            _db.collection('scan_status').document(str(scan_id)).set(payload, merge=True)
        except Exception as exc:
            logger.warning('ScanStatusService.update_status failed: %s', exc)
