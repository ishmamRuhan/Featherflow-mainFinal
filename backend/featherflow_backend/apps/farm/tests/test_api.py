"""Farm app tests"""

import pytest
from django.contrib.auth import get_user_model
from rest_framework.test import APITestCase, APIClient
from rest_framework import status
from featherflow_backend.apps.farm.models import Farm, Shed, Batch, MortalityLog
from datetime import date, timedelta

User = get_user_model()


class FarmAPITestCase(APITestCase):
    """Test cases for Farm API"""
    
    def setUp(self):
        """Set up test data"""
        self.client = APIClient()
        
        # Create test user
        self.user = User.objects.create_user(
            email='farmer@test.com',
            password='testpass123',
            first_name='John',
            last_name='Doe',
            role='farmer'
        )
        
        # Create another user (for permission tests)
        self.other_user = User.objects.create_user(
            email='other@test.com',
            password='testpass123',
            first_name='Jane',
            last_name='Smith',
            role='farmer'
        )
        
        # Create test farm
        self.farm = Farm.objects.create(
            name='Test Farm',
            owner=self.user,
            address='123 Farm Lane',
            city='Dhaka',
            total_area=5000.00,
            type_of_farm='smallholder',
            created_by=self.user,
        )
        
        # Create test shed
        self.shed = Shed.objects.create(
            farm=self.farm,
            name='Shed A',
            shed_number='SHED-001',
            capacity=5000,
            created_by=self.user,
        )
        
        # Create test batch
        self.batch = Batch.objects.create(
            shed=self.shed,
            batch_number='BATCH-2024-001',
            bird_type='broiler',
            total_birds=5000,
            initial_birds=5000,
            start_date=date.today(),
            status='active',
            created_by=self.user,
        )
    
    def test_create_farm(self):
        """Test creating a farm"""
        self.client.force_authenticate(user=self.user)
        
        data = {
            'name': 'New Farm',
            'description': 'Test farm',
            'address': '456 Farm Road',
            'city': 'Chittagong',
            'total_area': 10000.00,
            'type_of_farm': 'commercial',
        }
        
        response = self.client.post('/api/v1/farm/farms/', data, format='json')
        
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['success'], True)
        self.assertEqual(response.data['data']['name'], 'New Farm')
    
    def test_list_farms(self):
        """Test listing farms"""
        self.client.force_authenticate(user=self.user)
        
        response = self.client.get('/api/v1/farm/farms/')
        
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['success'], True)
        self.assertGreaterEqual(len(response.data['data']['results']), 1)
    
    def test_get_farm_detail(self):
        """Test getting farm details"""
        self.client.force_authenticate(user=self.user)
        
        response = self.client.get(f'/api/v1/farm/farms/{self.farm.id}/')
        
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['success'], True)
        self.assertEqual(response.data['data']['name'], 'Test Farm')
    
    def test_update_farm(self):
        """Test updating a farm"""
        self.client.force_authenticate(user=self.user)
        
        data = {'name': 'Updated Farm Name'}
        response = self.client.patch(f'/api/v1/farm/farms/{self.farm.id}/', data, format='json')
        
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['data']['name'], 'Updated Farm Name')
    
    def test_farm_permissions(self):
        """Test that users can only access their own farms"""
        self.client.force_authenticate(user=self.other_user)
        
        response = self.client.get(f'/api/v1/farm/farms/{self.farm.id}/')
        
        # Other user shouldn't be able to view this farm
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
    
    def test_get_farm_statistics(self):
        """Test farm statistics endpoint"""
        self.client.force_authenticate(user=self.user)
        
        response = self.client.get(f'/api/v1/farm/farms/{self.farm.id}/statistics/')
        
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn('total_sheds', response.data['data'])
        self.assertIn('total_capacity', response.data['data'])
    
    def test_unauthenticated_access(self):
        """Test that unauthenticated users cannot access API"""
        response = self.client.get('/api/v1/farm/farms/')
        
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


class ShedAPITestCase(APITestCase):
    """Test cases for Shed API"""
    
    def setUp(self):
        """Set up test data"""
        self.client = APIClient()
        
        self.user = User.objects.create_user(
            email='farmer@test.com',
            password='testpass123',
            role='farmer'
        )
        
        self.farm = Farm.objects.create(
            name='Test Farm',
            owner=self.user,
            created_by=self.user,
        )
    
    def test_create_shed(self):
        """Test creating a shed"""
        self.client.force_authenticate(user=self.user)
        
        data = {
            'farm': self.farm.id,
            'name': 'Shed B',
            'shed_number': 'SHED-002',
            'capacity': 5000,
        }
        
        response = self.client.post('/api/v1/farm/sheds/', data, format='json')
        
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['data']['name'], 'Shed B')
    
    def test_list_sheds(self):
        """Test listing sheds"""
        self.client.force_authenticate(user=self.user)
        
        Shed.objects.create(
            farm=self.farm,
            name='Shed A',
            shed_number='SHED-001',
            capacity=5000,
            created_by=self.user,
        )
        
        response = self.client.get('/api/v1/farm/sheds/')
        
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertGreaterEqual(len(response.data['data']['results']), 1)


class BatchAPITestCase(APITestCase):
    """Test cases for Batch API"""
    
    def setUp(self):
        """Set up test data"""
        self.client = APIClient()
        
        self.user = User.objects.create_user(
            email='farmer@test.com',
            password='testpass123',
            role='farmer'
        )
        
        self.farm = Farm.objects.create(
            name='Test Farm',
            owner=self.user,
            created_by=self.user,
        )
        
        self.shed = Shed.objects.create(
            farm=self.farm,
            name='Shed A',
            shed_number='SHED-001',
            capacity=5000,
            created_by=self.user,
        )
    
    def test_create_batch(self):
        """Test creating a batch"""
        self.client.force_authenticate(user=self.user)
        
        data = {
            'shed': self.shed.id,
            'batch_number': 'BATCH-2024-001',
            'bird_type': 'broiler',
            'total_birds': 5000,
            'initial_birds': 5000,
            'start_date': date.today().isoformat(),
        }
        
        response = self.client.post('/api/v1/farm/batches/', data, format='json')
        
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['data']['batch_number'], 'BATCH-2024-001')
    
    def test_list_batches(self):
        """Test listing batches"""
        self.client.force_authenticate(user=self.user)
        
        Batch.objects.create(
            shed=self.shed,
            batch_number='BATCH-2024-001',
            bird_type='broiler',
            total_birds=5000,
            initial_birds=5000,
            start_date=date.today(),
            created_by=self.user,
        )
        
        response = self.client.get('/api/v1/farm/batches/')
        
        self.assertEqual(response.status_code, status.HTTP_200_OK)


class MortalityLogAPITestCase(APITestCase):
    """Test cases for Mortality Log API"""
    
    def setUp(self):
        """Set up test data"""
        self.client = APIClient()
        
        self.user = User.objects.create_user(
            email='farmer@test.com',
            password='testpass123',
            role='farmer'
        )
        
        self.farm = Farm.objects.create(
            name='Test Farm',
            owner=self.user,
            created_by=self.user,
        )
        
        self.shed = Shed.objects.create(
            farm=self.farm,
            name='Shed A',
            shed_number='SHED-001',
            capacity=5000,
            created_by=self.user,
        )
        
        self.batch = Batch.objects.create(
            shed=self.shed,
            batch_number='BATCH-2024-001',
            bird_type='broiler',
            total_birds=5000,
            initial_birds=5000,
            start_date=date.today(),
            created_by=self.user,
        )
    
    def test_create_mortality_log(self):
        """Test creating a mortality log"""
        self.client.force_authenticate(user=self.user)
        
        data = {
            'batch': self.batch.id,
            'date': date.today().isoformat(),
            'count': 50,
            'cause': 'disease',
            'description': 'Suspected Newcastle disease',
        }
        
        response = self.client.post('/api/v1/farm/mortality-logs/', data, format='json')
        
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['data']['count'], 50)
    
    def test_list_mortality_logs(self):
        """Test listing mortality logs"""
        self.client.force_authenticate(user=self.user)
        
        MortalityLog.objects.create(
            batch=self.batch,
            date=date.today(),
            count=25,
            cause='disease',
            recorded_by=self.user,
            created_by=self.user,
        )
        
        response = self.client.get('/api/v1/farm/mortality-logs/')
        
        self.assertEqual(response.status_code, status.HTTP_200_OK)
