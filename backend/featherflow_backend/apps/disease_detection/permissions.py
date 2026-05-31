"""Disease detection permissions"""

from rest_framework import permissions


class CanManageDiseaseData(permissions.BasePermission):
    """Farmer, doctor, and admin can manage disease data."""

    def has_permission(self, request, view):
        if request.method in permissions.SAFE_METHODS:
            return True
        return request.user.role in ['farmer', 'doctor', 'admin']

    def has_object_permission(self, request, view, obj):
        if request.user.role == 'admin':
            return True
        if request.method in permissions.SAFE_METHODS:
            return True
        if hasattr(obj, 'farm'):
            return obj.farm.owner == request.user
        if hasattr(obj, 'scan'):
            return obj.scan.farm.owner == request.user
        return False
