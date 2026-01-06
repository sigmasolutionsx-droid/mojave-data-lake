# Reddit Collector for Mojave Data Lake

import praw
import psycopg2
from datetime import datetime
import time
import os
from dotenv import load_dotenv

load_dotenv()

# Configuration
REDDIT_CLIENT_ID = os.getenv('REDDIT_CLIENT_ID')
REDDIT_CLIENT_SECRET = os.getenv('REDDIT_CLIENT_SECRET')
DATABASE_URL = os.getenv('DATABASE_URL')

# Subreddits to monitor
SUBREDDITS = [
    'productivity', 'Entrepreneur', 'startups', 'fitness',
    'personalfinance', 'HomeImprovement', 'technology',
    'SaaS', 'sidehustle', 'WorkOnline'
]

# Initialize Reddit client
reddit = praw.Reddit(
    client_id=REDDIT_CLIENT_ID,
    client_secret=REDDIT_CLIENT_SECRET,
    user_agent='MojaveDataLake/1.0'
)

# Database connection
db = psycopg2.connect(DATABASE_URL)
cursor = db.cursor()

def collect_subreddit(subreddit_name):
    """Collect posts from a subreddit and store in data lake"""
    print(f"📡 Collecting r/{subreddit_name}...")
    
    subreddit = reddit.subreddit(subreddit_name)
    collected = 0
    errors = 0
    start_time = time.time()
    
    try:
        for post in subreddit.hot(limit=100):
            try:
                # Insert into universal_signals table
                cursor.execute("""
                    INSERT INTO universal_signals (
                        source_type, source_name, platform_id, source_url,
                        content, title, author, community,
                        engagement_score, posted_at, collected_at
                    )
                    VALUES (
                        'reddit', %s, %s, %s, %s, %s, %s, %s, %s, %s, NOW()
                    )
                    ON CONFLICT (platform_id, source_type) DO NOTHING
                    RETURNING id
                """, (
                    f'r/{subreddit_name}',          # source_name
                    post.id,                         # platform_id
                    f'https://reddit.com{post.permalink}',  # source_url
                    f"{post.title}\n\n{post.selftext[:1000] if post.selftext else ''}",  # content
                    post.title,                      # title
                    str(post.author) if post.author else 'deleted',  # author
                    subreddit_name,                  # community
                    post.score + post.num_comments,  # engagement_score
                    datetime.fromtimestamp(post.created_utc)  # posted_at
                ))
                
                if cursor.fetchone():
                    collected += 1
                    
            except Exception as e:
                errors += 1
                print(f"  ✗ Error on post {post.id}: {e}")
                continue
        
        db.commit()
        
        # Update collector stats
        elapsed_ms = int((time.time() - start_time) * 1000)
        cursor.execute("""
            CALL update_collector_stats(
                'reddit-collector', 'reddit', %s, %s, %s, NULL
            )
        """, (collected, errors, elapsed_ms))
        db.commit()
        
        print(f"  ✓ Collected {collected} new posts from r/{subreddit_name}")
        return collected
        
    except Exception as e:
        print(f"  ✗ Failed r/{subreddit_name}: {e}")
        return 0

def main():
    """Main collection loop"""
    print("🚀 Mojave Data Lake - Reddit Collector")
    print(f"📊 Monitoring {len(SUBREDDITS)} subreddits")
    print(f"🗄️  Database: Connected")
    print("")
    
    cycle = 0
    
    while True:
        cycle += 1
        print(f"🔄 Cycle {cycle} - {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
        
        total_collected = 0
        
        for subreddit_name in SUBREDDITS:
            try:
                count = collect_subreddit(subreddit_name)
                total_collected += count
                time.sleep(2)  # Rate limiting (Reddit: 60 req/min)
                
            except Exception as e:
                print(f"  ✗ Collector error on r/{subreddit_name}: {e}")
                continue
        
        print(f"\n✅ Cycle {cycle} complete: {total_collected} new posts added to lake")
        print(f"⏳ Sleeping 10 minutes until next cycle...")
        print("─" * 60)
        
        time.sleep(600)  # 10 minutes

if __name__ == '__main__':
    try:
        main()
    except KeyboardInterrupt:
        print("\n🛑 Shutting down Reddit collector...")
        cursor.close()
        db.close()
    except Exception as e:
        print(f"❌ Fatal error: {e}")
        cursor.close()
        db.close()
        raise
