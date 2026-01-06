-- ========================================
-- AMATUEDDA DATA LAKE - PostgreSQL Schema (FIXED)
-- Universal Signal Storage System
-- Version: 1.1 - Desert → Oasis Edition 🏜️→🌴
-- ========================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ========================================
-- CORE TABLE: Universal Signals
-- ========================================

CREATE TABLE universal_signals (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- SOURCE IDENTIFICATION
    source_type TEXT NOT NULL,
    source_name TEXT NOT NULL,
    platform_id TEXT NOT NULL,
    source_url TEXT,
    
    -- CONTENT
    content TEXT NOT NULL,
    title TEXT,
    author TEXT,
    community TEXT,
    
    -- ENGAGEMENT METRICS
    engagement_score INTEGER DEFAULT 0,
    reach_estimate INTEGER,
    velocity_score DECIMAL(5,3),
    virality_coefficient DECIMAL(5,3),
    
    -- CLASSIFICATION (AI)
    signal_types TEXT[],
    sentiment TEXT,
    sentiment_score DECIMAL(3,2),
    urgency_level TEXT,
    market_categories TEXT[],
    keywords TEXT[],
    emotions JSONB,
    
    -- BUSINESS INTELLIGENCE
    opportunity_score INTEGER,
    competition_level TEXT,
    monetization_potential INTEGER,
    market_size_estimate TEXT,
    
    -- PAIN POINT ANALYSIS
    has_pain_point BOOLEAN DEFAULT FALSE,
    pain_intensity INTEGER,
    pain_frequency TEXT,
    
    -- TREND ANALYSIS
    has_trend_signal BOOLEAN DEFAULT FALSE,
    trend_velocity TEXT,
    trend_longevity TEXT,
    
    -- TIMESTAMPS
    posted_at TIMESTAMPTZ,
    collected_at TIMESTAMPTZ DEFAULT NOW(),
    analyzed_at TIMESTAMPTZ,
    
    -- RAW DATA
    raw_data JSONB,
    
    -- METADATA
    collector_version TEXT,
    analyzer_version TEXT,
    
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- CONSTRAINTS
    CONSTRAINT unique_signal UNIQUE(platform_id, source_type),
    CONSTRAINT valid_sentiment CHECK (sentiment IN ('positive', 'negative', 'neutral')),
    CONSTRAINT valid_urgency CHECK (urgency_level IN ('high', 'medium', 'low')),
    CONSTRAINT valid_competition CHECK (competition_level IN ('low', 'medium', 'high')),
    CONSTRAINT valid_scores CHECK (
        (opportunity_score IS NULL OR opportunity_score BETWEEN 0 AND 100) AND
        (monetization_potential IS NULL OR monetization_potential BETWEEN 0 AND 100) AND
        (pain_intensity IS NULL OR pain_intensity BETWEEN 0 AND 100)
    )
);

COMMENT ON TABLE universal_signals IS 'The Amatuedda Data Lake - Universal storage for all market intelligence signals';

-- ========================================
-- INDEXES
-- ========================================

CREATE INDEX idx_signals_source_type ON universal_signals(source_type);
CREATE INDEX idx_signals_source_name ON universal_signals(source_name);
CREATE INDEX idx_signals_posted_at ON universal_signals(posted_at DESC);
CREATE INDEX idx_signals_collected_at ON universal_signals(collected_at DESC);

CREATE INDEX idx_signals_signal_types ON universal_signals USING GIN(signal_types);
CREATE INDEX idx_signals_market_categories ON universal_signals USING GIN(market_categories);
CREATE INDEX idx_signals_keywords ON universal_signals USING GIN(keywords);
CREATE INDEX idx_signals_sentiment ON universal_signals(sentiment);

CREATE INDEX idx_signals_pain_points ON universal_signals(has_pain_point) WHERE has_pain_point = true;
CREATE INDEX idx_signals_trends ON universal_signals(has_trend_signal) WHERE has_trend_signal = true;
CREATE INDEX idx_signals_unanalyzed ON universal_signals(analyzed_at) WHERE analyzed_at IS NULL;

CREATE INDEX idx_signals_opportunity ON universal_signals(opportunity_score DESC NULLS LAST);
CREATE INDEX idx_signals_engagement ON universal_signals(engagement_score DESC);
CREATE INDEX idx_signals_velocity ON universal_signals(velocity_score DESC NULLS LAST);

CREATE INDEX idx_signals_trends_recent ON universal_signals(has_trend_signal, posted_at DESC) 
    WHERE has_trend_signal = true;
CREATE INDEX idx_signals_pain_recent ON universal_signals(has_pain_point, posted_at DESC) 
    WHERE has_pain_point = true;
CREATE INDEX idx_signals_high_opportunity ON universal_signals(opportunity_score DESC, posted_at DESC)
    WHERE opportunity_score >= 70;

CREATE INDEX idx_signals_content_search ON universal_signals USING GIN(to_tsvector('english', content));
CREATE INDEX idx_signals_title_search ON universal_signals USING GIN(to_tsvector('english', COALESCE(title, '')));

-- ========================================
-- AUTO-UPDATE TRIGGER
-- ========================================

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_universal_signals_updated_at
    BEFORE UPDATE ON universal_signals
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ========================================
-- VIEWS
-- ========================================

-- Trending Topics (Last 7 Days)
CREATE OR REPLACE VIEW trending_topics AS
SELECT 
    unnest(market_categories) as category,
    COUNT(*) as signal_count,
    AVG(engagement_score) as avg_engagement,
    AVG(velocity_score) as avg_velocity,
    MAX(posted_at) as latest_signal
FROM universal_signals
WHERE 
    has_trend_signal = true
    AND posted_at >= NOW() - INTERVAL '7 days'
GROUP BY category
ORDER BY signal_count DESC, avg_velocity DESC
LIMIT 100;

-- Top Pain Points (Last 30 Days)
CREATE OR REPLACE VIEW top_pain_points AS
SELECT 
    unnest(market_categories) as category,
    COUNT(*) as complaint_count,
    AVG(pain_intensity) as avg_intensity,
    AVG(opportunity_score) as avg_opportunity,
    MAX(posted_at) as latest_complaint
FROM universal_signals
WHERE 
    has_pain_point = true
    AND posted_at >= NOW() - INTERVAL '30 days'
GROUP BY category
ORDER BY complaint_count DESC, avg_intensity DESC
LIMIT 100;

-- Cross-Platform Signals (High Confidence)
CREATE OR REPLACE VIEW cross_platform_signals AS
SELECT 
    unnest(keywords) as keyword,
    array_agg(DISTINCT source_type) as platforms,
    COUNT(DISTINCT source_type) as platform_count,
    SUM(engagement_score) as total_engagement,
    AVG(opportunity_score) as avg_opportunity,
    MAX(posted_at) as latest_mention
FROM universal_signals
WHERE posted_at >= NOW() - INTERVAL '7 days'
GROUP BY keyword
HAVING COUNT(DISTINCT source_type) >= 3
ORDER BY platform_count DESC, total_engagement DESC
LIMIT 100;

-- Unanalyzed Queue
CREATE OR REPLACE VIEW unanalyzed_signals AS
SELECT 
    id,
    source_type,
    source_name,
    content,
    title,
    engagement_score,
    posted_at,
    collected_at
FROM universal_signals
WHERE analyzed_at IS NULL
ORDER BY 
    engagement_score DESC,
    collected_at ASC
LIMIT 1000;

-- ========================================
-- MATERIALIZED VIEWS
-- ========================================

-- Daily Opportunities
CREATE MATERIALIZED VIEW daily_opportunities AS
SELECT 
    unnest(market_categories) as category,
    signal_types,
    COUNT(*) as signal_count,
    AVG(opportunity_score) as avg_opportunity,
    AVG(engagement_score) as avg_engagement,
    array_agg(DISTINCT source_type) as sources,
    MAX(posted_at) as latest_signal,
    CURRENT_DATE as snapshot_date
FROM universal_signals
WHERE 
    opportunity_score >= 70
    AND posted_at >= NOW() - INTERVAL '7 days'
GROUP BY category, signal_types
ORDER BY avg_opportunity DESC, signal_count DESC;

CREATE INDEX idx_daily_opportunities_category ON daily_opportunities(category);
CREATE INDEX idx_daily_opportunities_date ON daily_opportunities(snapshot_date);

-- Weekly Market Intelligence (FIXED)
CREATE MATERIALIZED VIEW weekly_market_intel AS
SELECT 
    unnest(market_categories) as category,
    
    -- Trend signals
    COUNT(*) FILTER (WHERE has_trend_signal) as trending_count,
    AVG(velocity_score) FILTER (WHERE has_trend_signal) as avg_trend_velocity,
    
    -- Pain signals
    COUNT(*) FILTER (WHERE has_pain_point) as pain_count,
    AVG(pain_intensity) FILTER (WHERE has_pain_point) as avg_pain_intensity,
    
    -- Opportunity signals
    AVG(opportunity_score) as avg_opportunity,
    (COUNT(*) FILTER (WHERE competition_level = 'low')::DECIMAL / NULLIF(COUNT(*), 0) * 100) as pct_low_competition,
    
    -- Overall metrics
    COUNT(*) as total_signals,
    array_agg(DISTINCT source_type) as data_sources,
    
    date_trunc('week', NOW()) as week_start
FROM universal_signals
WHERE posted_at >= NOW() - INTERVAL '7 days'
GROUP BY category
ORDER BY total_signals DESC;

CREATE INDEX idx_weekly_intel_category ON weekly_market_intel(category);

-- ========================================
-- SUPPORTING TABLES
-- ========================================

-- Collector Stats
CREATE TABLE collector_stats (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    collector_name TEXT NOT NULL,
    source_type TEXT NOT NULL,
    
    signals_collected INTEGER DEFAULT 0,
    errors_count INTEGER DEFAULT 0,
    last_run_at TIMESTAMPTZ,
    last_success_at TIMESTAMPTZ,
    last_error TEXT,
    
    avg_collection_time_ms INTEGER,
    success_rate DECIMAL(5,2),
    
    status TEXT DEFAULT 'running',
    
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    CONSTRAINT unique_collector UNIQUE(collector_name, source_type),
    CONSTRAINT valid_collector_status CHECK (status IN ('running', 'stopped', 'error'))
);

CREATE INDEX idx_collector_stats_name ON collector_stats(collector_name);
CREATE INDEX idx_collector_stats_status ON collector_stats(status);

-- Analysis Queue
CREATE TABLE analysis_queue (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    signal_id UUID REFERENCES universal_signals(id) ON DELETE CASCADE,
    
    priority INTEGER DEFAULT 5,
    status TEXT DEFAULT 'pending',
    attempts INTEGER DEFAULT 0,
    max_attempts INTEGER DEFAULT 3,
    
    analyzer_name TEXT,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    error_message TEXT,
    
    created_at TIMESTAMPTZ DEFAULT NOW(),
    
    CONSTRAINT valid_priority CHECK (priority BETWEEN 1 AND 10),
    CONSTRAINT valid_queue_status CHECK (status IN ('pending', 'processing', 'completed', 'failed'))
);

CREATE INDEX idx_analysis_queue_status ON analysis_queue(status, priority DESC);
CREATE INDEX idx_analysis_queue_signal ON analysis_queue(signal_id);

-- ========================================
-- UTILITY FUNCTIONS
-- ========================================

-- Get Trending Keywords
CREATE OR REPLACE FUNCTION get_trending_keywords(days INTEGER DEFAULT 7, min_mentions INTEGER DEFAULT 5)
RETURNS TABLE (
    keyword TEXT,
    mention_count BIGINT,
    avg_engagement NUMERIC,
    platforms TEXT[]
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        unnest(keywords) as keyword,
        COUNT(*) as mention_count,
        AVG(engagement_score)::NUMERIC as avg_engagement,
        array_agg(DISTINCT source_type) as platforms
    FROM universal_signals
    WHERE posted_at >= NOW() - (days || ' days')::INTERVAL
    GROUP BY keyword
    HAVING COUNT(*) >= min_mentions
    ORDER BY mention_count DESC, avg_engagement DESC
    LIMIT 100;
END;
$$ LANGUAGE plpgsql;

-- Get Cross-Platform Opportunities
CREATE OR REPLACE FUNCTION get_cross_platform_opportunities(min_platforms INTEGER DEFAULT 3)
RETURNS TABLE (
    topic TEXT,
    platform_count BIGINT,
    total_engagement BIGINT,
    avg_opportunity NUMERIC,
    platforms TEXT[]
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        unnest(keywords) as topic,
        COUNT(DISTINCT source_type) as platform_count,
        SUM(engagement_score) as total_engagement,
        AVG(opportunity_score)::NUMERIC as avg_opportunity,
        array_agg(DISTINCT source_type) as platforms
    FROM universal_signals
    WHERE 
        posted_at >= NOW() - INTERVAL '7 days'
        AND opportunity_score >= 70
    GROUP BY topic
    HAVING COUNT(DISTINCT source_type) >= min_platforms
    ORDER BY platform_count DESC, avg_opportunity DESC
    LIMIT 50;
END;
$$ LANGUAGE plpgsql;

-- Calculate Signal Velocity
CREATE OR REPLACE FUNCTION calculate_signal_velocity(
    p_keywords TEXT[],
    p_days_recent INTEGER DEFAULT 7,
    p_days_baseline INTEGER DEFAULT 30
)
RETURNS DECIMAL AS $$
DECLARE
    recent_count INTEGER;
    baseline_count INTEGER;
    velocity DECIMAL;
BEGIN
    SELECT COUNT(*) INTO recent_count
    FROM universal_signals
    WHERE keywords && p_keywords
    AND posted_at >= NOW() - (p_days_recent || ' days')::INTERVAL;
    
    SELECT COUNT(*) INTO baseline_count
    FROM universal_signals
    WHERE keywords && p_keywords
    AND posted_at >= NOW() - (p_days_baseline || ' days')::INTERVAL
    AND posted_at < NOW() - (p_days_recent || ' days')::INTERVAL;
    
    IF baseline_count > 0 THEN
        velocity := (recent_count::DECIMAL - baseline_count::DECIMAL) / baseline_count::DECIMAL;
    ELSE
        velocity := 1.0;
    END IF;
    
    RETURN ROUND(velocity, 3);
END;
$$ LANGUAGE plpgsql;

-- ========================================
-- MAINTENANCE PROCEDURES
-- ========================================

-- Refresh Materialized Views
CREATE OR REPLACE PROCEDURE refresh_analytics_views()
LANGUAGE plpgsql
AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY daily_opportunities;
    REFRESH MATERIALIZED VIEW CONCURRENTLY weekly_market_intel;
    RAISE NOTICE 'Materialized views refreshed at %', NOW();
END;
$$;

-- Archive Old Signals
CREATE OR REPLACE PROCEDURE archive_old_signals(days_to_keep INTEGER DEFAULT 180)
LANGUAGE plpgsql
AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    WITH deleted AS (
        DELETE FROM universal_signals
        WHERE 
            posted_at < NOW() - (days_to_keep || ' days')::INTERVAL
            AND analyzed_at IS NOT NULL
        RETURNING id
    )
    SELECT COUNT(*) INTO deleted_count FROM deleted;
    
    RAISE NOTICE 'Archived % signals older than % days', deleted_count, days_to_keep;
END;
$$;

-- Update Collector Stats
CREATE OR REPLACE PROCEDURE update_collector_stats(
    p_collector_name TEXT,
    p_source_type TEXT,
    p_signals_collected INTEGER,
    p_errors_count INTEGER DEFAULT 0,
    p_collection_time_ms INTEGER DEFAULT NULL,
    p_last_error TEXT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO collector_stats (
        collector_name,
        source_type,
        signals_collected,
        errors_count,
        last_run_at,
        last_success_at,
        last_error,
        avg_collection_time_ms
    )
    VALUES (
        p_collector_name,
        p_source_type,
        p_signals_collected,
        p_errors_count,
        NOW(),
        CASE WHEN p_errors_count = 0 THEN NOW() ELSE NULL END,
        p_last_error,
        p_collection_time_ms
    )
    ON CONFLICT (collector_name, source_type) 
    DO UPDATE SET
        signals_collected = collector_stats.signals_collected + EXCLUDED.signals_collected,
        errors_count = collector_stats.errors_count + EXCLUDED.errors_count,
        last_run_at = EXCLUDED.last_run_at,
        last_success_at = COALESCE(EXCLUDED.last_success_at, collector_stats.last_success_at),
        last_error = COALESCE(EXCLUDED.last_error, collector_stats.last_error),
        avg_collection_time_ms = COALESCE(EXCLUDED.avg_collection_time_ms, collector_stats.avg_collection_time_ms),
        updated_at = NOW();
END;
$$;

-- ========================================
-- COMPLETION MESSAGE
-- ========================================

DO $$ 
BEGIN
    RAISE NOTICE '========================================';
    RAISE NOTICE '🌴 OASIS CREATED! 🌴';
    RAISE NOTICE '========================================';
    RAISE NOTICE 'The Amatuedda Data Lake is ready!';
    RAISE NOTICE 'Wyoming Sponge water can now flow into the Mojave!';
    RAISE NOTICE '';
    RAISE NOTICE 'Schema: ✅ Created';
    RAISE NOTICE 'Indexes: ✅ Built';
    RAISE NOTICE 'Views: ✅ Ready';
    RAISE NOTICE 'Functions: ✅ Loaded';
    RAISE NOTICE '';
    RAISE NOTICE 'Next: Connect your collectors and watch the lake fill! 💧';
    RAISE NOTICE '========================================';
END $$;

-- Quick verification
SELECT 
    'universal_signals' as table_name,
    COUNT(*) as row_count,
    pg_size_pretty(pg_total_relation_size('universal_signals')) as total_size
FROM universal_signals;
