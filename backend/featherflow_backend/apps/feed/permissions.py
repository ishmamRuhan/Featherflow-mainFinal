"""Feed management permissions"""

from rest_framework import permissions
from featherflow_backend.apps.auth_app.authentication import RoleBasedPermission


class IsFarmOwnerOrAdmin(permissions.BasePermission):
    """Grant access if the user owns the farm or is an admin."""

    def has_object_permission(self, request, view, obj):
        if request.user.role == 'admin':
            return True

        if hasattr(obj, 'farm'):
            return obj.farm.owner == request.user

        if hasattr(obj, 'batch'):
            return obj.batch.shed.farm.owner == request.user

        if hasattr(obj, 'owner'):
            return obj.owner == request.user

        return False


class CanManageFeedData(permissions.BasePermission):
    """Permission for creating or updating feed records."""

    def has_permission(self, request, view):
        if request.method in permissions.SAFE_METHODS:
            return True
        return request.user.role in ['farmer', 'admin']


class CanAccessFeedData(permissions.BasePermission):
    """Permission to access feed data based on user role and permissions."""

    def has_permission(self, request, view):
        if request.method in permissions.SAFE_METHODS:
            return True
        return RoleBasedPermission.has_permission(request.user, 'manage_feed')
