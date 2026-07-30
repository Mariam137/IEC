const express = require('express');
const cors = require('cors');
const dotenv = require('dotenv');
const path = require('path');
const fs = require('fs');
const { WebSocketServer } = require('ws');
const { createClient } = require('@deepgram/sdk');

// Load environment variables from .env file
dotenv.config({ path: path.join(__dirname, '../.env') });

// Verify required API keys exist
if (!process.env.DEEPGRAM_API_KEY) {
  console.warn('WARNING: DEEPGRAM_API_KEY is not set. Transcription will not work.');
}
if (!process.env.OPENROUTER_API_KEY) {
  console.warn('WARNING: OPENROUTER_API_KEY is not set. Presentation upload will not work.');
}

// Import routes
const transcriptionRoutes = require('./routes/transcriptionRoutes');
const presentationRoutes = require('./routes/presentationRoutes');

// Create uploads directory if it doesn't exist
const uploadsDir = path.join(__dirname, '../uploads');
if (!fs.existsSync(uploadsDir)) {
  fs.mkdirSync(uploadsDir, { recursive: true });
}

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(express.json({ limit: '100mb' }));
app.use(express.urlencoded({ limit: '100mb', extended: true }));

// Health check endpoint
app.get('/health', (req, res) => {
  res.status(200).json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime()
  });
});

// Routes
app.use('/api', transcriptionRoutes);
app.use('/api/presentation', presentationRoutes);

// Error handling middleware
app.use(require('./middleware/errorHandler'));

// Create HTTP server and WebSocket server
const server = require('http').createServer(app);
const wss = new WebSocketServer({ server: server, path: '/live-transcribe' });

wss.on('connection', (ws, request) => {
  console.log('Flutter WebSocket connected');

  // Extract language from query parameter
  const urlParams = new URLSearchParams(request.url.split('?')[1]);
  const languageParam = urlParams.get('language') || 'english';
  
  // Map language parameter to Deepgram language code
  const languageMap = {
    'english': 'en',
    'arabic': 'ar-AE'
  };
  const deepgramLanguage = languageMap[languageParam] || 'en';

  console.log(`Deepgram WebSocket connecting with language: ${deepgramLanguage}`);

  // Create Deepgram client
  const deepgram = createClient(process.env.DEEPGRAM_API_KEY);

  // Open a connection to Deepgram
  const deepgramConnection = deepgram.listen.live({
    model: 'nova-3',
    language: deepgramLanguage,
    encoding: 'linear16',
    sample_rate: 16000,
    channels: 1,
    interim_results: true,
    punctuate: true,
    smart_format: true,
    endpointing: 300
  });

  deepgramConnection.on('open', () => {
    console.log('Deepgram WebSocket connected');
  });

  deepgramConnection.on('close', () => {
    console.log('Deepgram WebSocket closed');
  });

  deepgramConnection.on('error', (error) => {
    console.error('Deepgram error:', error);
    ws.send(JSON.stringify({ type: 'error', message: error.message }));
  });

  deepgramConnection.on('transcriptReceived', (data) => {
    console.log('Deepgram result type:', typeof data);
    try {
      const parsedData = typeof data === 'string' ? JSON.parse(data) : data;
      ws.send(JSON.stringify(parsedData));
    } catch (e) {
      console.error('Error processing Deepgram result:', e);
    }
  });

  // Handle messages from Flutter (audio chunks)
  ws.on('message', (message) => {
    // Log number of audio bytes received without logging the actual audio content
    if (Buffer.isBuffer(message)) {
      console.log(`Received ${message.length} audio bytes from Flutter`);
      // Forward the audio data to Deepgram
      if (deepgramConnection.getReadyState() === deepgramConnection.OPEN) {
        deepgramConnection.send(message);
      }
    }
  });

  // Handle Flutter WebSocket disconnection
  ws.on('close', () => {
    console.log('Flutter WebSocket disconnected');
    // Close the Deepgram connection
    if (deepgramConnection.getReadyState() === deepgramConnection.OPEN) {
      deepgramConnection.finish();
    }
  });

  // Handle Flutter WebSocket errors
  ws.on('error', (error) => {
    console.error('Flutter WebSocket error:', error);
    // Close the Deepgram connection
    if (deepgramConnection.getReadyState() === deepgramConnection.OPEN) {
      deepgramConnection.finish();
    }
  });
});

// Start server on all interfaces (0.0.0.0) so devices on LAN (like Android phone) can connect
server.listen(PORT, '0.0.0.0', () => {
  console.log(`Server running on port ${PORT} (0.0.0.0)`);
  console.log(`Health check: http://localhost:${PORT}/health`);
  console.log(`Live transcription WebSocket: ws://localhost:${PORT}/live-transcribe`);
});