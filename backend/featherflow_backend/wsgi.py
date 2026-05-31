"""Featherflow Backend - WSGI"""

import os
from django.core.wsgi import get_wsgi_application

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'featherflow_backend.settings.dev')

application = get_wsgi_application()
