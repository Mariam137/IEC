/**
 * Centralized error handler middleware
 */
const errorHandler = (err, req, res, next) => {
  // Log error for debugging (server-side only, never exposed to client)
  console.error('Error:', err.message);

  // Handle Multer errors (file upload errors)
  if (err.code === 'LIMIT_FILE_TYPES' || (err.message && err.message.includes('Unsupported file type'))) {
    return res.status(400).json({
      success: false,
      error: 'Unsupported file type. Please upload a supported file format.',
    });
  } else if (err.code === 'LIMIT_FILE_SIZE') {
    return res.status(400).json({
      success: false,
      error: 'File too large. Maximum file size is 20 MB.',
    });
  }

  // Presentation upload errors
  if (err.message && err.message.includes('No readable text')) {
    return res.status(400).json({
      success: false,
      error: err.message,
    });
  }

  // Identify specific error types and return appropriate responses
  if (err.message && err.message.includes('Deepgram authentication failed')) {
    return res.status(401).json({
      success: false,
      error: 'Deepgram authentication failed. Please check your API key.',
    });
  } else if (err.message && err.message.includes('Deepgram rate limit exceeded')) {
    return res.status(429).json({
      success: false,
      error: 'Deepgram rate limit exceeded. Please try again later.',
    });
  } else if (err.message && err.message.includes('Invalid request to Deepgram API')) {
    return res.status(400).json({
      success: false,
      error: err.message,
    });
  } else if (err.message && err.message.includes('Empty transcription')) {
    return res.status(200).json({
      success: true,
      languageMode: req.body.languageMode || 'english',
      fullText: '',
      durationSeconds: 0,
      segments: [],
      words: [],
    });
  } else if (err.message && err.message.includes('No transcription')) {
    return res.status(500).json({
      success: false,
      error: err.message,
    });
  }

  // Default error response — never expose stack traces
  res.status(500).json({
    success: false,
    error: 'An internal server error occurred.',
  });
};

module.exports = errorHandler;