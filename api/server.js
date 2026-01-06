// Mojave Data Lake API Server
// Exposes data lake via REST API

const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const compression = require('compression');
const rateLimit = require('express-rate-limit');
const { createClient } = require('@supabase/supabase-js');

require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

// Database connection
const supabase = createClient(
  process.env.SUPABASE_URL || process.env.DATABASE_URL.replace('postgresql://', 'https://'),
  process.env.SUPABASE_KEY || 'public-anon-key'
);

// Middleware
app.use(helmet());
app.use(cors());
app.use(compression());
app.use(express.json());

// Rate limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100 // limit each IP to 100 requests per windowMs
});
app.use('/api/', limiter);

// ==========================================
// ROUTES
// ==========================================

// Health check
app.get('/health', (req, res) => {
  res.json({ 
    status: 'ok', 
    lake: 'filling',
    timestamp: new Date().toISOString()
  });
});

// Stats
app.get('/api/stats', async (req, res) => {
  try {
    // Total signals
    const { count: totalSignals } = await supabase
      .from('universal_signals')
      .select('*', { count: 'exact', head: true });
    
    // Signals today
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    
    const { count: signalsToday } = await supabase
      .from('universal_signals')
      .select('*', { count: 'exact', head: true })
      .gte('collected_at', today.toISOString());
    
    // Data sources
    const { data: sources } = await supabase
      .from('universal_signals')
      .select('source_type')
      .limit(1000);
    
    const uniqueSources = new Set(sources.map(s => s.source_type));
    
    // Collector status
    const { data: collectors } = await supabase
      .from('collector_stats')
      .select('*')
      .eq('status', 'running');
    
    res.json({
      total_signals: totalSignals,
      signals_today: signalsToday,
      data_sources: uniqueSources.size,
      collectors_active: collectors?.length || 0,
      timestamp: new Date().toISOString()
    });
    
  } catch (error) {
    console.error('Stats error:', error);
    res.status(500).json({ error: 'Failed to fetch stats' });
  }
});

// Get signals
app.get('/api/signals', async (req, res) => {
  try {
    const {
      source_type,
      keywords,
      has_pain_point,
      has_trend_signal,
      min_engagement,
      limit = 50,
      offset = 0
    } = req.query;
    
    let query = supabase
      .from('universal_signals')
      .select('*')
      .order('posted_at', { ascending: false })
      .range(offset, offset + parseInt(limit) - 1);
    
    if (source_type) {
      query = query.eq('source_type', source_type);
    }
    
    if (keywords) {
      const keywordArray = keywords.split(',');
      query = query.overlaps('keywords', keywordArray);
    }
    
    if (has_pain_point === 'true') {
      query = query.eq('has_pain_point', true);
    }
    
    if (has_trend_signal === 'true') {
      query = query.eq('has_trend_signal', true);
    }
    
    if (min_engagement) {
      query = query.gte('engagement_score', parseInt(min_engagement));
    }
    
    const { data, error } = await query;
    
    if (error) throw error;
    
    res.json({
      success: true,
      count: data.length,
      data
    });
    
  } catch (error) {
    console.error('Signals error:', error);
    res.status(500).json({ error: 'Failed to fetch signals' });
  }
});

// Get trending topics
app.get('/api/trends', async (req, res) => {
  try {
    const { category, limit = 50 } = req.query;
    
    let query = supabase
      .from('trending_topics')
      .select('*')
      .limit(parseInt(limit));
    
    if (category) {
      query = query.eq('category', category);
    }
    
    const { data, error } = await query;
    
    if (error) throw error;
    
    res.json({
      success: true,
      count: data.length,
      data
    });
    
  } catch (error) {
    console.error('Trends error:', error);
    res.status(500).json({ error: 'Failed to fetch trends' });
  }
});

// Get pain points
app.get('/api/pain-points', async (req, res) => {
  try {
    const { 
      category, 
      min_intensity = 0,
      limit = 50 
    } = req.query;
    
    let query = supabase
      .from('universal_signals')
      .select('*')
      .eq('has_pain_point', true)
      .gte('pain_intensity', parseInt(min_intensity))
      .order('pain_intensity', { ascending: false })
      .limit(parseInt(limit));
    
    if (category) {
      query = query.contains('market_categories', [category]);
    }
    
    const { data, error } = await query;
    
    if (error) throw error;
    
    res.json({
      success: true,
      count: data.length,
      data
    });
    
  } catch (error) {
    console.error('Pain points error:', error);
    res.status(500).json({ error: 'Failed to fetch pain points' });
  }
});

// Get opportunities
app.get('/api/opportunities', async (req, res) => {
  try {
    const { 
      min_score = 70,
      category,
      limit = 50 
    } = req.query;
    
    let query = supabase
      .from('universal_signals')
      .select('*')
      .gte('opportunity_score', parseInt(min_score))
      .order('opportunity_score', { ascending: false })
      .limit(parseInt(limit));
    
    if (category) {
      query = query.contains('market_categories', [category]);
    }
    
    const { data, error } = await query;
    
    if (error) throw error;
    
    res.json({
      success: true,
      count: data.length,
      data
    });
    
  } catch (error) {
    console.error('Opportunities error:', error);
    res.status(500).json({ error: 'Failed to fetch opportunities' });
  }
});

// Search signals
app.get('/api/search', async (req, res) => {
  try {
    const { q, limit = 50 } = req.query;
    
    if (!q) {
      return res.status(400).json({ error: 'Query parameter required' });
    }
    
    // Full-text search
    const { data, error } = await supabase
      .from('universal_signals')
      .select('*')
      .textSearch('content', q)
      .limit(parseInt(limit));
    
    if (error) throw error;
    
    res.json({
      success: true,
      query: q,
      count: data.length,
      data
    });
    
  } catch (error) {
    console.error('Search error:', error);
    res.status(500).json({ error: 'Failed to search' });
  }
});

// Get collector status
app.get('/api/collectors', async (req, res) => {
  try {
    const { data, error } = await supabase
      .from('collector_stats')
      .select('*')
      .order('last_run_at', { ascending: false });
    
    if (error) throw error;
    
    res.json({
      success: true,
      count: data.length,
      data
    });
    
  } catch (error) {
    console.error('Collectors error:', error);
    res.status(500).json({ error: 'Failed to fetch collector status' });
  }
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({ error: 'Endpoint not found' });
});

// Error handler
app.use((err, req, res, next) => {
  console.error('Server error:', err);
  res.status(500).json({ error: 'Internal server error' });
});

// Start server
app.listen(PORT, () => {
  console.log('🌴 Mojave Data Lake API');
  console.log(`🚀 Server running on port ${PORT}`);
  console.log(`🗄️  Database: Connected`);
  console.log('');
  console.log('Endpoints:');
  console.log('  GET  /health');
  console.log('  GET  /api/stats');
  console.log('  GET  /api/signals');
  console.log('  GET  /api/trends');
  console.log('  GET  /api/pain-points');
  console.log('  GET  /api/opportunities');
  console.log('  GET  /api/search');
  console.log('  GET  /api/collectors');
  console.log('');
});
