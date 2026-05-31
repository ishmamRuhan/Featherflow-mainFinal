"""Custom exception handlers"""

from rest_framework.views import exception_handler
from rest_framework.response import Response
from rest_framework import status


def custom_exception_handler(exc, context):
    """
    Custom exception handler that returns our standard API envelope format:
    {
        "success": false,
        "data": null,
        "message": "Error message",
        "errors": {
            "field": ["error details"]
        }
    }
    """
    response = exception_handler(exc, context)
    
    if response is not None:
        # Construct custom response envelope
        custom_response_data = {
            'success': False,
            'data': None,
            'message': 'An error occurred',
            'errors': response.data if isinstance(response.data, dict) else {'detail': response.data}
        }
        
        # Try to get a meaningful message
        if isinstance(response.data, dict):
            if 'detail' in response.data:
                custom_response_data['message'] = str(response.data['detail'])
            else:
                # Get the first error message
                for key, value in response.data.items():
                    if isinstance(value, list) and value:
                        custom_response_data['message'] = str(value[0])
                        break
        
        response.data = custom_response_data
    
    return response


class APIException(Exception):
    """Base API exception"""
    
    def __init__(self, message, code=None, status_code=None, errors=None):
        self.message = message
        self.code = code or 'error'
        self.status_code = status_code or status.HTTP_400_BAD_REQUEST
        self.errors = errors or {}
        super().__init__(self.message)
    
    def to_dict(self):
        return {
            'success': False,
            'data': None,
            'message': self.message,
            'errors': self.errors,
        }


class ValidationError(APIException):
    """Validation error"""
    
    def __init__(self, message, errors=None):
        super().__init__(
            message=message,
            code='validation_error',
            status_code=status.HTTP_400_BAD_REQUEST,
            errors=errors or {}
        )


class AuthenticationError(APIException):
    """Authentication error"""
    
    def __init__(self, message='Authentication failed'):
        super().__init__(
            message=message,
            code='authentication_error',
            status_code=status.HTTP_401_UNAUTHORIZED
        )


class PermissionError(APIException):
    """Permission denied error"""
    
    def __init__(self, message='Permission denied'):
        super().__init__(
            message=message,
            code='permission_denied',
            status_code=status.HTTP_403_FORBIDDEN
        )


class NotFoundError(APIException):
    """Resource not found error"""
    
    def __init__(self, message='Resource not found'):
        super().__init__(
            message=message,
            code='not_found',
            status_code=status.HTTP_404_NOT_FOUND
        )


class RateLimitError(APIException):
    """Rate limit exceeded error"""
    
    def __init__(self, message='Rate limit exceeded'):
        super().__init__(
            message=message,
            code='rate_limit_exceeded',
            status_code=status.HTTP_429_TOO_MANY_REQUESTS
        )
