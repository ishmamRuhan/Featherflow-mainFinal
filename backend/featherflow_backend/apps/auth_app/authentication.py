"""Firebase and JWT authentication"""

try:
    import firebase_admin
    from firebase_admin import auth, credentials
    FIREBASE_AVAILABLE = True
except ImportError:
    FIREBASE_AVAILABLE = False

from rest_framework.authentication import TokenAuthentication
from rest_framework.exceptions import AuthenticationFailed
from django.conf import settings
from django.contrib.auth import get_user_model
from featherflow_backend.apps.auth_app.models import FirebaseTokenCache
import hashlib

User = get_user_model()


class FirebaseAuthentication(TokenAuthentication):
    """
    Authenticate using Firebase ID tokens.
    Tokens should be passed via Authorization header: "Authorization: Bearer <firebase_id_token>"
    """
    
    keyword = 'Bearer'
    
    def __init__(self):
        super().__init__()
        if not FIREBASE_AVAILABLE:
            return
        if not firebase_admin._apps:
            try:
                creds = credentials.Certificate(settings.FIREBASE_CONFIG)
                firebase_admin.initialize_app(creds)
            except Exception:
                pass

    def authenticate(self, request):
        if not FIREBASE_AVAILABLE:
            return None
        auth_header = request.META.get('HTTP_AUTHORIZATION', '').split()
        if not auth_header or auth_header[0] != self.keyword:
            return None
        if len(auth_header) != 2:
            raise AuthenticationFailed('Invalid token header.')
        try:
            token = auth_header[1]
            decoded_token = auth.verify_id_token(token)
            firebase_uid = decoded_token.get('uid')
            user, created = User.objects.get_or_create(
                firebase_uid=firebase_uid,
                defaults={
                    'email': decoded_token.get('email', ''),
                    'first_name': decoded_token.get('name', '').split()[0] if decoded_token.get('name') else '',
                    'last_name': decoded_token.get('name', '').split()[1] if len(decoded_token.get('name', '').split()) > 1 else '',
                    'is_email_verified': decoded_token.get('email_verified', False),
                    'is_active': True,
                }
            )
            if not user.email and decoded_token.get('email'):
                user.email = decoded_token.get('email')
                user.save()
            token_hash = hashlib.sha256(token.encode()).hexdigest()
            FirebaseTokenCache.objects.update_or_create(
                user=user,
                defaults={'firebase_uid': firebase_uid, 'token_hash': token_hash}
            )
            return (user, token)
        except Exception:
            return None


class RoleBasedPermission:
    """Check if user has required permission based on role"""
    
    @staticmethod
    def has_permission(user, permission_code):
        """Check if user's role has the given permission"""
        from featherflow_backend.apps.auth_app.models import RolePermission
        
        return RolePermission.objects.filter(
            role=user.role,
            permission=permission_code
        ).exists()
    
    @staticmethod
    def has_any_permission(user, permission_codes):
        """Check if user has any of the given permissions"""
        from featherflow_backend.apps.auth_app.models import RolePermission
        
        return RolePermission.objects.filter(
            role=user.role,
            permission__in=permission_codes
        ).exists()
    
    @staticmethod
    def has_all_permissions(user, permission_codes):
        """Check if user has all given permissions"""
        from featherflow_backend.apps.auth_app.models import RolePermission
        
        required_count = len(permission_codes)
        actual_count = RolePermission.objects.filter(
            role=user.role,
            permission__in=permission_codes
        ).count()
        
        return actual_count == required_count
