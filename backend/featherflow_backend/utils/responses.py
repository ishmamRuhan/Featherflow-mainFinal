"""Response utilities for consistent API envelope"""

from rest_framework.response import Response
from rest_framework import status


class APIResponse:
    """Utility class for consistent API responses"""
    
    @staticmethod
    def success(data=None, message='Success', status_code=status.HTTP_200_OK):
        """
        Return a successful response in standard envelope format
        
        {
            "success": true,
            "data": {...},
            "message": "...",
            "errors": null
        }
        """
        return Response(
            {
                'success': True,
                'data': data,
                'message': message,
                'errors': None,
            },
            status=status_code
        )
    
    @staticmethod
    def error(message, errors=None, status_code=status.HTTP_400_BAD_REQUEST):
        """
        Return an error response in standard envelope format
        
        {
            "success": false,
            "data": null,
            "message": "...",
            "errors": {...}
        }
        """
        return Response(
            {
                'success': False,
                'data': None,
                'message': message,
                'errors': errors or {},
            },
            status=status_code
        )
    
    @staticmethod
    def created(data, message='Resource created', status_code=status.HTTP_201_CREATED):
        """Return a creation response"""
        return APIResponse.success(data, message, status_code)
    
    @staticmethod
    def no_content(message='Resource deleted'):
        """Return a no content response"""
        return Response(
            {
                'success': True,
                'data': None,
                'message': message,
                'errors': None,
            },
            status=status.HTTP_204_NO_CONTENT
        )
