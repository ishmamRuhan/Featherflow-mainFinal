"""Auth app serializers"""

from rest_framework import serializers
from featherflow_backend.apps.auth_app.models import User, RolePermission


class UserRegistrationSerializer(serializers.ModelSerializer):
    """Serializer for user registration"""
    
    password = serializers.CharField(write_only=True, min_length=8)
    password_confirm = serializers.CharField(write_only=True, min_length=8)
    
    class Meta:
        model = User
        fields = [
            'id', 'email', 'first_name', 'last_name', 'phone_number',
            'role', 'password', 'password_confirm', 'created_at'
        ]
        read_only_fields = ['id', 'created_at']
    
    def validate(self, data):
        if data['password'] != data.pop('password_confirm'):
            raise serializers.ValidationError({'password': 'Passwords do not match'})
        return data
    
    def create(self, validated_data):
        password = validated_data.pop('password')
        user = User(**validated_data)
        user.set_password(password)
        user.save()
        return user


class UserLoginSerializer(serializers.Serializer):
    """Serializer for user login"""
    
    firebase_uid = serializers.CharField(required=True)
    email = serializers.EmailField(required=True)
    first_name = serializers.CharField(required=False, allow_blank=True)
    last_name = serializers.CharField(required=False, allow_blank=True)
    role = serializers.ChoiceField(choices=User.ROLE_CHOICES, required=False, default='farmer')


class UserSerializer(serializers.ModelSerializer):
    """Serializer for user details"""
    
    permissions = serializers.SerializerMethodField()
    
    class Meta:
        model = User
        fields = [
            'id', 'email', 'first_name', 'last_name', 'phone_number',
            'profile_picture_url', 'bio', 'role', 'is_email_verified',
            'is_phone_verified', 'is_suspended', 'preferred_language',
            'created_at', 'updated_at', 'permissions'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at', 'is_suspended']
    
    def get_permissions(self, obj):
        """Get all permissions for user's role"""
        permissions = RolePermission.objects.filter(role=obj.role).values_list('permission', flat=True)
        return list(permissions)


class UserUpdateSerializer(serializers.ModelSerializer):
    """Serializer for updating user profile"""
    
    class Meta:
        model = User
        fields = [
            'first_name', 'last_name', 'phone_number', 'bio',
            'profile_picture_url', 'preferred_language'
        ]


class RolePermissionSerializer(serializers.ModelSerializer):
    """Serializer for role permissions"""
    
    class Meta:
        model = RolePermission
        fields = ['id', 'role', 'permission', 'created_at']
        read_only_fields = ['id', 'created_at']


class RolePermissionBulkSerializer(serializers.Serializer):
    """Serializer for bulk creating role permissions"""
    
    role = serializers.ChoiceField(choices=User.ROLE_CHOICES)
    permissions = serializers.ListField(
        child=serializers.ChoiceField(choices=RolePermission.PERMISSION_CHOICES)
    )
