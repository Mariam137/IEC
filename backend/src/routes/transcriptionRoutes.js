const express = require('express');
const multer = require('multer');
const path = require('path');
const fs = require('fs');
const { transcribeAudio } = require('../services/deepgramService');

const router = express.Router();

// Configure multer for file uploads
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, 'uploads/');
  },
  filename: (req, file, cb) => {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    cb(null, file.fieldname + '-' + uniqueSuffix + path.extname(file.originalname));
  }
});

const upload = multer({
  storage: storage,
  limits: {
    fileSize: 100 * 1024 * 1024 // 100MB limit
  },
  fileFilter: (req, file, cb) => {
    // Allowed file types
    const allowedTypes = /mp4|m4a|mp3|wav|webm/;
    const extname = allowedTypes.test(path.extname(file.originalname).toLowerCase());
    const mimetype = allowedTypes.test(file.mimetype);

    if (mimetype && extname) {
      return cb(null, true);
    } else {
      return cb(new Error('Invalid file type. Only MP4, M4A, MP3, WAV, and WebM files are allowed.'));
    }
  }
});

// Transcription endpoint
router.post('/transcribe', (req, res, next) => {
  upload.single('file')(req, res, (err) => {
    if (err) {
      // Handle Multer errors (including fileFilter errors)
      if (err.message && err.message.includes('Invalid file type')) {
        return res.status(400).json({
          success: false,
          error: err.message
        });
      } else if (err.code === 'LIMIT_FILE_SIZE') {
        return res.status(400).json({
          success: false,
          error: 'File too large. Maximum file size is 100MB.'
        });
      } else {
        // Pass other errors to the error handler
        return next(err);
      }
    }

    // If no error from multer, proceed with the route
    (async () => {
      try {
        // Check if file was uploaded
        if (!req.file) {
          return res.status(400).json({
            success: false,
            error: 'No file uploaded. Please provide a file in the "file" field.'
          });
        }

        // Validate language mode
        let languageMode = req.body.languageMode || 'english';
        if (!['english', 'arabic'].includes(languageMode)) {
          // Clean up the uploaded file
          fs.unlinkSync(req.file.path);
          return res.status(400).json({
            success: false,
            error: 'Invalid language mode. Supported values are: english, arabic'
          });
        }

        try {
          // Perform transcription
          const result = await transcribeAudio(req.file.path, languageMode);

          // Clean up the uploaded file after successful transcription
          fs.unlinkSync(req.file.path);

          res.json(result);
        } catch (error) {
          // Clean up the uploaded file in case of error
          if (fs.existsSync(req.file.path)) {
            fs.unlinkSync(req.file.path);
          }

          // Pass error to error handler
          return next(error);
        }
      } catch (error) {
        // Handle other errors
        if (req.file && fs.existsSync(req.file.path)) {
          // Clean up the uploaded file in case of error
          fs.unlinkSync(req.file.path);
        }

        return next(error);
      }
    })();
  });
});

module.exports = router;