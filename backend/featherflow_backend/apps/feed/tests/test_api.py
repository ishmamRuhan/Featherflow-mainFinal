"""Feed app tests"""

from django.contrib.auth import get_user_model
from rest_framework.test import APITestCase, APIClient
from rest_framework import status
from datetime import date
from featherflow_backend.apps.farm.models import Farm, Shed, Batch
from featherflow_backend.apps.feed.models import FeedType

User = get_user_model()


class FeedManagementAPITestCase(APITestCase):
    """Tests for feed management endpoints"""

    def setUp(self):
        self.client = APIClient()
        self.user = User.objects.create_user(
            email='farmer@test.com',
            password='testpass123',
            role='farmer'
        )
        self.farm = Farm.objects.create(
            name='Feed Test Farm',
            owner=self.user,
            created_by=self.user,
        )
        self.shed = Shed.objects.create(
            farm=self.farm,
            name='Shed A',
            shed_number='SHED-001',
            capacity=1000,
            created_by=self.user,
        )
        self.batch = Batch.objects.create(
            shed=self.shed,
            batch_number='BATCH-001',
            bird_type='broiler',
            total_birds=200,
            initial_birds=200,
            start_date=date.today(),
            created_by=self.user,
        )
        self.client.force_authenticate(user=self.user)

    def test_create_feed_type(self):
        response = self.client.post('/api/v1/feed/feed-types/', {
            'name': 'Starter Mash',
            'description': 'High protein starter feed',
            'manufacturer': 'FeatherForm',
            'protein_content': '21.50',
            'energy_kcal_per_kg': '2800.00',
        }, format='json')

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['data']['name'], 'Starter Mash')

    def test_create_feed_schedule(self):
        feed_type = FeedType.objects.create(
            name='Grower Pellet',
            created_by=self.user,
        )

        response = self.client.post('/api/v1/feed/feed-schedules/', {
            'farm': str(self.farm.id),
            'batch': str(self.batch.id),
            'feed_type': str(feed_type.id),
            'amount_kg': '15.00',
            'frequency_per_day': 3,
            'scheduled_date': date.today().isoformat(),
        }, format='json')

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['data']['feed_type_name'], 'Grower Pellet')

    def test_create_feed_stock(self):
        feed_type = FeedType.objects.create(
            name='Layer Crumble',
            created_by=self.user,
        )

        response = self.client.post('/api/v1/feed/feed-stocks/', {
            'farm': str(self.farm.id),
            'feed_type': str(feed_type.id),
            'quantity_kg': '120.50',
            'unit_price': '45.00',
            'received_date': date.today().isoformat(),
        }, format='json')

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['data']['feed_type_name'], 'Layer Crumble')

    def test_create_purchase_order(self):
        feed_type = FeedType.objects.create(
            name='Finisher Pellets',
            created_by=self.user,
        )

        response = self.client.post('/api/v1/feed/purchase-orders/', {
            'farm': str(self.farm.id),
            'feed_type': str(feed_type.id),
            'quantity_kg': '200.00',
            'unit_price': '50.00',
            'supplier_name': 'Local Feed Supplier',
            'ordered_at': date.today().isoformat(),
        }, format='json')

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['data']['feed_type_name'], 'Finisher Pellets')
        self.assertEqual(response.data['data']['total_cost'], '10000.00')

    def test_create_consumption_log(self):
        feed_type = FeedType.objects.create(
            name='Layer Mash',
            created_by=self.user,
        )

        response = self.client.post('/api/v1/feed/consumption-logs/', {
            'batch': str(self.batch.id),
            'feed_type': str(feed_type.id),
            'date': date.today().isoformat(),
            'consumed_kg': '25.50',
        }, format='json')

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['data']['feed_type_name'], 'Layer Mash')
