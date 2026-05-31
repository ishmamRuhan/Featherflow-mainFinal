"""Farm app permissions"""

from rest_framework import permissions
from featherflow_backend.apps.auth_app.authentication import RoleBasedPermission


class IsOwnerOrAdmin(permissions.BasePermission):
    """Check if user is farm owner or admin"""
    
    def has_object_permission(self, request, view, obj):
        # Admins have full access
        if request.user.role == 'admin':
            return True
        
        # Check ownership
        if hasattr(obj, 'owner'):
            return obj.owner == request.user
        
        # For nested objects, check farm ownership
        if hasattr(obj, 'farm'):
            return obj.farm.owner == request.user
        
        if hasattr(obj, 'shed'):
            return obj.shed.farm.owner == request.user
        
        if hasattr(obj, 'batch'):
            return obj.batch.shed.farm.owner == request.user
        
        return False


class CanCreateFarm(permissions.BasePermission):
    """Check if user can create farms"""
    
    def has_permission(self, request, view):
        if request.method not in permissions.SAFE_METHODS:
            # Only farmers and admins can create farms
            return request.user.role in ['farmer', 'admin']
        return True


class CanAccessFarmData(permissions.BasePermission):
    """Check if user can access farm data"""
    
    def has_permission(self, request, view):
        if request.method not in permissions.SAFE_METHODS:
            return RoleBasedPermission.has_permission(request.user, 'edit_farm')
        return True
