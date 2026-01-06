# 🚀 Mojave Data Lake - Complete Setup Guide

## Quick Start (30 Minutes)

Get the data lake running with first collector in 30 minutes.

---

## Step 1: Create Database (5 minutes)

### Option A: Supabase (Recommended)

```bash
1. Go to https://app.supabase.com
2. Click "New Project"
3. Name: "mojave-data-lake"
4. Database Password: (save this!)
5. Region: Choose closest to you
6. Click "Create Project"
7. Wait ~2 minutes for provisioning
```

### Option B: Railway PostgreSQL

```bash
1. Go to https://railway.app
2. New Project → Add PostgreSQL
3. Wait for deployment
4. Copy connection string
```

### Run Schema

```bash
1. Supabase: SQL Editor → New Query
2. Copy contents of database/schema.sql
3. Paste and Run
4. Verify: Should see "🌴 OASIS CREATED! 🌴"
```

### Save Connection String

```bash
# Format:
postgresql://postgres:[PASSWORD]@[HOST]:5432/postgres

# Example:
postgresql://postgres:abc123@db.xyz.supabase.co:5432/postgres
```

---

## Step 2: Deploy First Collector (10 minutes)

### Reddit Collector

**Why start with Reddit?**
- FREE API
- Easy setup
- Rich data (complaints + discussions)
- 4,000+ posts per day

### Get Reddit Credentials

```bash
1. Go to https://www.reddit.com/prefs/apps
2. Click "Create App" or "Create Another App"
3. Fill in:
   - Name: Mojave Data Lake
   - Type: script
   - Redirect URI: http://localhost:8080
4. Click "Create"
5. Copy:
   - Client ID (under app name)
   - Secret (labeled "secret")
```

### Deploy to Railway

```bash
# 1. In Railway dashboard
New Service → GitHub Repo

# 2. Connect your mojave-data-lake repo

# 3. Service Settings:
- Name: reddit-collector
- Root Directory: collectors/reddit
- Start Command: python3 main.py

# 4. Add Environment Variables:
REDDIT_CLIENT_ID=your_client_id
REDDIT_CLIENT_SECRET=your_client_secret
DATABASE_URL=postgresql://postgres:...

# 5. Deploy
```

### Verify It's Working

```bash
# Check Railway logs:
✅ Reddit Collector starting...
✅ Monitoring 10 subreddits
✅ Cycle 1 complete: 47 new posts

# Check database:
SELECT COUNT(*) FROM universal_signals;
-- Should return: > 0 after 10 minutes
```

---

## Step 3: Deploy API (10 minutes)

### Deploy to Railway

```bash
# 1. New Service → GitHub Repo
# 2. Service Settings:
- Name: mojave-api
- Root Directory: api
- Start Command: npm start

# 3. Environment Variables:
DATABASE_URL=postgresql://...
JWT_SECRET=your_random_secret_here
PORT=3000

# 4. Deploy
```

### Get API URL

```bash
# Railway will give you:
https://mojave-api.up.railway.app

# Test it:
curl https://mojave-api.up.railway.app/health
# Should return: {"status":"ok","lake":"filling"}
```

### Test Queries

```bash
# Get recent signals
curl https://mojave-api.up.railway.app/api/signals?limit=10

# Get trending topics
curl https://mojave-api.up.railway.app/api/trends

# Get pain points
curl https://mojave-api.up.railway.app/api/pain-points
```

---

## Step 4: Add More Collectors (5 minutes each)

### TikTok Collector

```bash
# Railway: New Service
- Name: tiktok-collector
- Root Directory: collectors/tiktok
- Start Command: python3 main.py
- Environment: DATABASE_URL

Deploy and verify logs.
```

### Google Trends Collector

```bash
# Railway: New Service
- Name: trends-collector
- Root Directory: collectors/trends
- Start Command: python3 main.py
- Environment: DATABASE_URL

Deploy and verify logs.
```

### Instagram Collector

```bash
# Railway: New Service
- Name: instagram-collector
- Root Directory: collectors/instagram
- Start Command: node index.js
- Environment: DATABASE_URL

Deploy and verify logs.
```

---

## Current Services Running

After setup, you'll have:

```
✅ Database (Supabase/Railway) - $0-5/month
✅ reddit-collector - $5/month
✅ mojave-api - $5/month

Optional (add later):
⏸️  tiktok-collector - $5/month
⏸️  trends-collector - $5/month
⏸️  instagram-collector - $5/month

Total: $10-15/month to start
```

---

## Directory Structure

Your repo should look like this:

```
mojave-data-lake/
├── README.md
├── SETUP.md (this file)
│
├── database/
│   └── schema.sql (the fixed schema)
│
├── collectors/
│   ├── reddit/
│   │   ├── main.py
│   │   ├── requirements.txt
│   │   └── railway.toml
│   │
│   ├── tiktok/
│   │   ├── main.py
│   │   ├── requirements.txt
│   │   └── railway.toml
│   │
│   ├── trends/
│   │   ├── main.py
│   │   ├── requirements.txt
│   │   └── railway.toml
│   │
│   └── instagram/
│       ├── index.js
│       ├── package.json
│       └── railway.toml
│
└── api/
    ├── server.js
    ├── package.json
    ├── routes/
    │   ├── signals.js
    │   ├── trends.js
    │   └── pain-points.js
    └── railway.toml
```

---

## Monitoring

### Database Dashboard

```sql
-- How much data?
SELECT 
    COUNT(*) as total_signals,
    COUNT(DISTINCT source_type) as data_sources,
    MAX(posted_at) as newest_signal,
    MIN(collected_at) as first_collected
FROM universal_signals;

-- Which collectors working?
SELECT * FROM collector_stats ORDER BY last_run_at DESC;

-- What's trending?
SELECT * FROM trending_topics LIMIT 10;
```

### Railway Logs

```bash
# Check each collector:
- reddit-collector logs: Should see "Cycle N complete"
- tiktok-collector logs: Should see "Collected N videos"
- API logs: Should see "Server running on port 3000"
```

### API Health

```bash
# Health check
curl https://your-api.up.railway.app/health

# Stats endpoint
curl https://your-api.up.railway.app/api/stats
```

---

## Next Steps

### Week 1:
- ✅ Get Reddit collector running
- ✅ Get API running
- ✅ Verify data flowing

### Week 2:
- Add TikTok collector
- Add Trends collector
- Monitor data quality

### Week 3:
- Add Instagram collector
- Add YouTube collector
- Start building analyzers

### Week 4:
- Deploy sentiment analyzer
- Deploy opportunity scorer
- Test API with Amatuedda

### Month 2:
- Add 5+ more collectors
- Build comprehensive API
- Start migrating Amatuedda features

---

## Troubleshooting

### Collector Not Collecting

```bash
# Check Railway logs for errors
# Common issues:

1. Missing environment variables
   → Add DATABASE_URL, API keys

2. Database connection failed
   → Verify DATABASE_URL format
   → Check database is running

3. API rate limits
   → Reduce scraping frequency
   → Add delays between requests
```

### Database Connection Issues

```bash
# Test connection string:
psql "postgresql://postgres:password@host:5432/postgres"

# If fails:
- Check password is correct
- Check host is reachable
- Check IP whitelist (Supabase)
```

### API Not Responding

```bash
# Check Railway logs:
- Port binding correct?
- Environment variables set?
- Database connection working?

# Test locally first:
cd api
npm install
DATABASE_URL=postgresql://... npm start
```

---

## Cost Breakdown

### Free Tier (Testing)
```
Supabase Free: $0/month
Railway Free: $5 credit/month
Total: $0-5/month
Limits: 500MB database, 512MB RAM per service
```

### Production (Full Scale)
```
Database: $5/month (Railway) or $25/month (Supabase Pro)
6 Collectors: $30/month ($5 each)
1 API: $5/month
3 Analyzers: $15/month ($5 each)
Total: $55-75/month
```

### Recommendation
Start with 2 collectors + API = $15/month, add more as needed.

---

## API Documentation

### Endpoints

**Health Check**
```bash
GET /health
Response: {"status": "ok", "lake": "filling"}
```

**Get Signals**
```bash
GET /api/signals?source_type=reddit&limit=50
GET /api/signals?keywords=productivity,apps
GET /api/signals?has_pain_point=true
```

**Get Trends**
```bash
GET /api/trends
GET /api/trends?category=productivity
```

**Get Pain Points**
```bash
GET /api/pain-points
GET /api/pain-points?min_intensity=70
```

**Stats**
```bash
GET /api/stats
Response: {
  total_signals: 49253,
  data_sources: 3,
  collectors_active: 3,
  signals_today: 4821
}
```

See `api/README.md` for full API documentation.

---

## Support

Questions? Issues?

1. Check logs in Railway dashboard
2. Verify environment variables
3. Test database connection
4. Review collector code

---

## What's Next?

Once collectors are running:
1. Data accumulates automatically
2. Build more collectors (20+ available)
3. Add analyzers for AI insights
4. Point Amatuedda to Mojave API
5. Launch new products on same data

**The lake keeps filling while you build!** 🌊
