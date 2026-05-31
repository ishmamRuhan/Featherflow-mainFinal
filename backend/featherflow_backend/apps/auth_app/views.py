"""Auth app viewsets"""

from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated, AllowAny
from django.contrib.auth import get_user_model
from featherflow_backend.apps.auth_app.serializers import (
    UserSerializer, UserRegistrationSerializer, UserLoginSerializer,
    UserUpdateSerializer, RolePermissionSerializer
)
from featherflow_backend.apps.auth_app.models import RolePermission
from featherflow_backend.utils.responses import APIResponse

User = get_user_model()


class UserViewSet(viewsets.ModelViewSet):
    """ViewSet for user management"""
    
    serializer_class = UserSerializer
    permission_classes = [IsAuthenticated]
    filterset_fields = ['role', 'is_active', 'is_email_verified']
    search_fields = ['email', 'first_name', 'last_name', 'phone_number']
    ordering_fields = ['created_at', 'first_name', 'email']
    ordering = ['-created_at']
    
    def get_queryset(self):
        """Return users based on permissions"""
        user = self.request.user
        
        # Admins can see all users
        if user.role == 'admin':
            return User.objects.all()
        
        # Others can only see themselves
        return User.objects.filter(id=user.id)
    
    def get_serializer_class(self):
        if self.action == 'create':
            return UserRegistrationSerializer
        elif self.action in ['update', 'partial_update']:
            return UserUpdateSerializer
        return UserSerializer
    
    @action(detail=False, methods=['post'], permission_classes=[AllowAny])
    def register(self, request):
        """Register a new user"""
        serializer = UserRegistrationSerializer(data=request.data)
        if serializer.is_valid():
            user = serializer.save()
            return APIResponse.created(
                UserSerializer(user).data,
                'User registered successfully'
            )
        return APIResponse.error('Registration failed', serializer.errors)
    
    @action(detail=False, methods=['post'], permission_classes=[AllowAny])
    def login(self, request):
        """Login with Firebase token"""
        serializer = UserLoginSerializer(data=request.data)
        if serializer.is_valid():
            firebase_uid = serializer.validated_data['firebase_uid']
            email = serializer.validated_data['email']
            
            try:
                user, created = User.objects.get_or_create(
                    firebase_uid=firebase_uid,
                    defaults={
                        'email': email,
                        'first_name': serializer.validated_data.get('first_name', ''),
                        'last_name': serializer.validated_data.get('last_name', ''),
                        'role': serializer.validated_data.get('role', 'farmer'),
                        'is_email_verified': True,
                        'is_active': True,
                    }
                )
                
                # Update user if it already existed
                if not created:
                    if serializer.validated_data.get('first_name'):
                        user.first_name = serializer.validated_data['first_name']
                    if serializer.validated_data.get('last_name'):
                        user.last_name = serializer.validated_data['last_name']
                    user.save()
                
                # Update last login
                user.update_last_login(request.META.get('REMOTE_ADDR'))
                
                return APIResponse.success(
                    UserSerializer(user).data,
                    'Login successful'
                )
            except Exception as e:
                return APIResponse.error(f'Login failed: {str(e)}')
        
        return APIResponse.error('Invalid login data', serializer.errors)
    
    @action(detail=False, methods=['get'], permission_classes=[IsAuthenticated])
    def me(self, request):
        """Get current user details"""
        return APIResponse.success(UserSerializer(request.user).data)
    
    @action(detail=True, methods=['put', 'patch'], permission_classes=[IsAuthenticated])
    def update_profile(self, request, pk=None):
        """Update user profile"""
        user = self.get_object()
        
        # Users can only update their own profile
        if user != request.user and request.user.role != 'admin':
            return APIResponse.error(
                'You can only update your own profile',
                status_code=status.HTTP_403_FORBIDDEN
            )
        
        serializer = UserUpdateSerializer(user, data=request.data, partial=True)
        if serializer.is_valid():
            serializer.save()
            return APIResponse.success(
                UserSerializer(user).data,
                'Profile updated successfully'
            )
        return APIResponse.error('Update failed', serializer.errors)
    
    @action(detail=True, methods=['post'], permission_classes=[IsAuthenticated])
    def suspend(self, request, pk=None):
        """Suspend a user (admin only)"""
        if request.user.role != 'admin':
            return APIResponse.error(
                'Only admins can suspend users',
                status_code=status.HTTP_403_FORBIDDEN
            )
        
        user = self.get_object()
        reason = request.data.get('reason', '')
        user.suspend(reason)
        
        return APIResponse.success(
            UserSerializer(user).data,
            'User suspended'
        )
    
    @action(detail=False, methods=['post'], permission_classes=[IsAuthenticated])
    def fcm_token(self, request):
        """Save FCM push token for the current user"""
        token = request.data.get('fcm_token', '').strip()
        if not token:
            return APIResponse.error('fcm_token is required')
        request.user.fcm_token = token
        request.user.save(update_fields=['fcm_token'])
        return APIResponse.success({'fcm_token': token}, 'FCM token saved')

    @action(detail=True, methods=['post'], permission_classes=[IsAuthenticated])
    def unsuspend(self, request, pk=None):
        """Unsuspend a user (admin only)"""
        if request.user.role != 'admin':
            return APIResponse.error(
                'Only admins can unsuspend users',
                status_code=status.HTTP_403_FORBIDDEN
            )
        
        user = self.get_object()
        user.unsuspend()
        
        return APIResponse.success(
            UserSerializer(user).data,
            'User unsuspended'
        )


class RolePermissionViewSet(viewsets.ModelViewSet):
    """ViewSet for managing role permissions"""
    
    queryset = RolePermission.objects.all()
    serializer_class = RolePermissionSerializer
    permission_classes = [IsAuthenticated]
    filterset_fields = ['role']
    
    def get_permissions(self):
        """Only admins can manage permissions"""
        if self.action in ['list', 'retrieve']:
            return [IsAuthenticated()]
        if self.request.user.is_authenticated and self.request.user.role != 'admin':
            from rest_framework.permissions import BasePermission
            class AdminOnly(BasePermission):
                def has_permission(self, request, view):
                    return request.user.is_authenticated and request.user.role == 'admin'
            return [AdminOnly()]
        return [IsAuthenticated()]
    
    @action(detail=False, methods=['post'], permission_classes=[IsAuthenticated])
    def bulk_create(self, request):
        """Bulk create permissions for a role"""
        if request.user.role != 'admin':
            return APIResponse.error(
                'Only admins can create permissions',
                status_code=status.HTTP_403_FORBIDDEN
            )
        
        role = request.data.get('role')
        permissions = request.data.get('permissions', [])
        
        if not role or not permissions:
            return APIResponse.error('Role and permissions required')
        
        created_permissions = []
        for permission in permissions:
            perm_obj, created = RolePermission.objects.get_or_create(
                role=role,
                permission=permission
            )
            if created:
                created_permissions.append(RolePermissionSerializer(perm_obj).data)
        
        return APIResponse.success(
            created_permissions,
            f'Created {len(created_permissions)} permissions'
        )
