import os
from dotenv import load_dotenv

BASE_DIR = os.path.dirname(os.path.abspath(__file__))

load_dotenv(os.path.join(BASE_DIR, '.env'))

GOOGLE_API_KEY = os.environ.get('GOOGLE_API_KEY', '')

DAILY_RUN_TIME = '10:00'

APPS_DIR = os.path.join(BASE_DIR, 'apps')
REPORTS_DIR = os.path.join(BASE_DIR, 'reports')
LOGS_DIR = os.path.join(BASE_DIR, 'logs')
HISTORY_FILE = os.path.join(BASE_DIR, 'history.json')

TOPIC_MODEL = 'gemini-2.5-flash'
CLAUDE_MODEL = os.environ.get('CLAUDE_MODEL', 'claude-sonnet-4-6')

ADMOB_APP_ID = 'ca-app-pub-3940256099942544~3347511713'
ADMOB_BANNER_AD_UNIT = 'ca-app-pub-3940256099942544/6300978111'

CATEGORY_POOL = [
    'Productivity', 'Health', 'Finance', 'Education',
    'Entertainment', 'Utility', 'Travel', 'Food', 'Fitness', 'Social'
]
