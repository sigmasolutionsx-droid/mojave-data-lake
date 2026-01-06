# 🏜️ Mojave Data Lake

**Universal Market Intelligence Data Infrastructure**

The Mojave Data Lake is a standalone data collection and analysis system that ingests market signals from any source and provides unified analytics.

## What This Is

A **data infrastructure** that:
- Collects signals from Reddit, TikTok, Google Trends, Instagram, YouTube, and more
- Normalizes all data into universal format
- Provides AI-powered analysis
- Exposes unified API for consumption

## What This Is NOT

- ❌ Not a UI application (that's Amatuedda, Scout Faire, etc.)
- ❌ Not user-facing
- ❌ Not a SaaS product

## Purpose

**Separate the data layer from the application layer.**

```
┌─────────────────────────────────────────┐
│        MOJAVE DATA LAKE                 │
│     (Data Infrastructure)                │
│                                          │
│  ┌────────────────────────────────┐   │
│  │  Collectors (Ingest)           │   │
│  │  - Reddit Collector             │   │
│  │  - TikTok Collector             │   │
│  │  - Trends Collector             │   │
│  │  - Instagram Collector          │   │
│  │  - (20+ more collectors)        │   │
│  └────────────────────────────────┘   │
│                ↓                        │
│  ┌────────────────────────────────┐   │
│  │  PostgreSQL Data Lake          │   │
│  │  (Universal signal storage)     │   │
│  └────────────────────────────────┘   │
│                ↓                        │
│  ┌────────────────────────────────┐   │
│  │  Analyzers (Process)           │   │
│  │  - AI Sentiment Analysis        │   │
│  │  - Opportunity Scoring          │   │
│  │  - Trend Detection              │   │
│  └────────────────────────────────┘   │
│                ↓                        │
│  ┌────────────────────────────────┐   │
│  │  REST API (Expose)             │   │
│  │  - Query signals                │   │
│  │  - Get trends                   │   │
│  │  - Find opportunities           │   │
│  └────────────────────────────────┘   │
└─────────────────────────────────────────┘
                 ↓
    ┌───────────────────────────┐
    │  APPLICATIONS             │
    │  (Consume via API)        │
    │                           │
    │  - Amatuedda (current)   │
    │  - Scout Faire            │
    │  - Future Product #1      │
    │  - Future Product #2      │
    └───────────────────────────┘
```

## Architecture

### Collectors (Independent Services)
Each collector is a standalone service that scrapes one data source:
- `collectors/reddit/` - Reddit collector
- `collectors/tiktok/` - TikTok collector
- `collectors/trends/` - Google Trends collector
- `collectors/instagram/` - Instagram collector
- `collectors/youtube/` - YouTube collector
- (Add more as needed)

### Database (PostgreSQL)
- Universal schema for all signals
- Optimized indexes for fast queries
- Pre-built views for common analytics

### Analyzers (Background Workers)
- AI sentiment analysis
- Opportunity scoring
- Trend detection
- Cross-platform correlation

### API (Express Server)
- RESTful endpoints
- Query signals by source, date, keyword
- Get trending topics
- Find pain points and opportunities

## Tech Stack

**Collectors:**
- Python (PRAW for Reddit, TikTok-Api, etc.)
- Node.js (for web scraping)

**Database:**
- PostgreSQL 14+
- Hosted on Supabase or Railway

**Analyzers:**
- Node.js + Groq AI
- Background job processing

**API:**
- Node.js + Express
- JWT authentication
- Rate limiting

## Project Structure

```
mojave-data-lake/
├── collectors/          # Data collectors (one per source)
│   ├── reddit/
│   ├── tiktok/
│   ├── trends/
│   └── ...
├── database/            # Database schema and migrations
│   ├── schema.sql
│   └── migrations/
├── analyzers/           # AI analysis workers
│   ├── sentiment/
│   ├── opportunity/
│   └── trends/
├── api/                 # REST API server
│   ├── routes/
│   ├── middleware/
│   └── server.js
├── shared/              # Shared utilities
│   └── db.js
└── docs/                # Documentation
```

## Deployment

Each component deploys independently to Railway:

**Collectors:** 6 services (~$5/month each)
**Database:** PostgreSQL (~$5/month)
**Analyzers:** 3 services (~$5/month each)
**API:** 1 service (~$5/month)

**Total:** ~$60/month for complete infrastructure

## Why Separate?

### Current Setup (Amatuedda)
```
Amatuedda (monolith):
├─ UI
├─ API
├─ Scraping logic
├─ Analysis logic
└─ Database

Problem: Everything coupled together
```

### Future Setup (Separated)
```
Mojave Data Lake:
├─ Collectors
├─ Database
├─ Analyzers
└─ API (just data)

Amatuedda (lightweight):
├─ UI
└─ Calls Mojave API

Scout Faire (new product):
├─ UI
└─ Calls Mojave API

Future Products:
└─ All call Mojave API
```

**Benefits:**
1. Build new products faster (just UI + API calls)
2. Scale data infrastructure independently
3. Share costs across products
4. One data layer, many applications

## Migration Strategy

**Phase 1: Build Mojave (Now → 2 months)**
- Deploy collectors
- Fill database
- Build API
- Keep Amatuedda running unchanged

**Phase 2: Parallel Run (2-4 months)**
- Amatuedda uses own database
- Mojave Data Lake fills up
- Test Mojave API thoroughly
- Verify data quality

**Phase 3: Gradual Migration (4-6 months)**
- Point Amatuedda to Mojave API for new features
- Keep old features on old database
- Slowly shift over

**Phase 4: Full Migration (6+ months)**
- Amatuedda fully on Mojave API
- Launch Scout Faire on Mojave API
- Decommission old scraping code

## Getting Started

See [SETUP.md](./SETUP.md) for detailed setup instructions.

## License

Proprietary - All Rights Reserved
