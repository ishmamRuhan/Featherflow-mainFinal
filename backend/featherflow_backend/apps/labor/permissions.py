"""Labor management permissions"""

from rest_framework import permissions


class IsFarmOwnerOrAdmin(permissions.BasePermission):
    def has_object_permission(self, request, view, obj):
        if request.user.role == 'admin':
            return True
        if hasattr(obj, 'farm'):
            return obj.farm.owner == request.user
        if hasattr(obj, 'worker'):
            return obj.worker.farm.owner == request.user
        return False


class CanManageLabor(permissions.BasePermission):
    def has_permission(self, request, view):
        if request.method in permissions.SAFE_METHODS:
            return True
        return request.user.role in ['farmer', 'admin']
