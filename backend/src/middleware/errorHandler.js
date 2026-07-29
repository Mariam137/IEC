/**
 * Centralized error handler middleware
 */
const errorHandler = (err, req, res, next) => {
  console.error(err.stack); // Log error for debugging (server-side only)

  // Handle Multer errors (file upload errors)
  if (err.code === 'LIMIT_FILE_TYPES' || err.message.includes('Invalid file type')) {
    return res.status(400).json({
      success: false,
      error: 'Invalid file type. Only MP4, M4A, MP3, WAV, and WebM files are allowed.'
    });
  } else if (err.code === 'LIMIT_FILE_SIZE') {
    return res.status(400).json({
      success: false,
      error: 'File too large. Maximum file size is 100MB.'
    });
  }

  // Identify specific error types and return appropriate responses
  if (err.message.includes('Deepgram authentication failed')) {
    return res.status(401).json({
      success: false,
      error: 'Deepgram authentication failed. Please check your API key.'
    });
  } else if (err.message.includes('Deepgram rate limit exceeded')) {
    return res.status(429).json({
      success: false,
      error: 'Deepgram rate limit exceeded. Please try again later.'
    });
  } else if (err.message.includes('Invalid request to Deepgram API')) {
    return res.status(400).json({
      success: false,
      error: err.message
    });
  } else if (err.message.includes('Empty transcription')) {
    return res.status(200).json({
      success: true,
      languageMode: req.body.languageMode || 'english',
      fullText: '',
      durationSeconds: 0,
      segments: [],
      words: []
    });
  } else if (err.message.includes('No transcription')) {
    return res.status(500).json({
      success: false,
      error: err.message
    });
  }

  // Default error response
  res.status(500).json({
    success: false,
    error: 'Internal server error occurred during transcription'
  });
};

module.exports = errorHandler;