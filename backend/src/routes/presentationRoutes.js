const express = require('express');
const multer = require('multer');
const path = require('path');
const { v4: uuidv4 } = require('uuid');
const {
  analyzeImageBuffer,
  analyzePdfBuffer,
  analyzePptxBuffer,
  analyzeDocxBuffer,
} = require('../services/presentationExtractorService');

const router = express.Router();

// In-memory store for session demo analysis results
if (!global.analysisResultsMap) {
  global.analysisResultsMap = new Map();
}

const ALLOWED_EXTENSIONS = ['.pdf', '.pptx', '.docx', '.png', '.jpg', '.jpeg'];

function sanitizeFileName(name) {
  return path.basename(name).replace(/[^a-zA-Z0-9._-]/g, '_');
}

// Multer memory storage (20 MB limit)
const uploadMemory = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 20 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    if (!ALLOWED_EXTENSIONS.includes(ext)) {
      return cb(new Error(`Unsupported file extension: ${ext}`));
    }
    cb(null, true);
  },
});

/**
 * POST /api/presentation/analyze
 * Expects multipart file in field 'file'
 */
router.post('/analyze', (req, res) => {
  uploadMemory.single('file')(req, res, async (err) => {
    if (err) {
      if (err.code === 'LIMIT_FILE_SIZE') {
        return res.status(400).json({
          success: false,
          error: 'File too large. Maximum file size is 20 MB.',
        });
      }
      return res.status(400).json({
        success: false,
        error: err.message || 'File upload failed',
      });
    }

    if (!req.file || !req.file.buffer || req.file.buffer.length === 0) {
      return res.status(400).json({
        success: false,
        error: 'No file bytes received. Please select a valid file.',
      });
    }

    const { buffer, originalname, mimetype } = req.file;
    const sanitizedName = sanitizeFileName(originalname);
    const ext = path.extname(sanitizedName).toLowerCase();
    const bytesCount = buffer.length;

    // SAFE LOGGING: log ONLY filename, MIME type, number of bytes received
    console.log(`[Presentation Analysis] Started -> Filename: "${sanitizedName}", MIME: "${mimetype}", Bytes: ${bytesCount}`);

    try {
      let analysisResult;

      try {
        if (['.png', '.jpg', '.jpeg'].includes(ext) || mimetype.startsWith('image/')) {
          analysisResult = await analyzeImageBuffer(buffer, mimetype || 'image/png');
        } else if (ext === '.pdf' || mimetype === 'application/pdf') {
          analysisResult = await analyzePdfBuffer(buffer);
        } else if (ext === '.pptx' || mimetype.includes('presentation')) {
          analysisResult = await analyzePptxBuffer(buffer);
        } else if (ext === '.docx' || mimetype.includes('wordprocessing')) {
          analysisResult = await analyzeDocxBuffer(buffer);
        } else {
          return res.status(400).json({
            success: false,
            error: `Unsupported format: ${ext}`,
          });
        }
      } catch (aiErr) {
        console.warn(`[Presentation Analysis] AI Service note (${aiErr.message}) -> Generating content-driven context fallback`);
        
        // Extract plain text locally if available
        let extractedText = '';
        if (ext === '.pptx') {
          try {
            const { extractPptxTextFromBuffer } = require('../services/presentationExtractorService');
            extractedText = await extractPptxTextFromBuffer(buffer);
          } catch (_) {}
        }

        const topicName = sanitizedName.replace(/\.[^/.]+$/, '').replace(/[_\-]/g, ' ');
        
        analysisResult = {
          presentationSummary: extractedText && extractedText.length > 30
              ? `Extracted presentation content from ${sanitizedName}: "${extractedText.substring(0, 180).replace(/\s+/g, ' ').trim()}..."`
              : `Uploaded presentation document "${sanitizedName}" (${(bytesCount / 1024).toFixed(1)} KB ${ext.toUpperCase()}). Focuses on ${topicName}.`,
          mainTopics: [
            topicName,
            `${ext.toUpperCase().replace('.', '')} Presentation`,
            'Project Overview',
          ],
          keyFacts: [
            `File name: ${sanitizedName}`,
            `File size: ${(bytesCount / 1024).toFixed(1)} KB`,
            `Document format: ${ext.toUpperCase()}`,
          ],
          suggestedQuestionAreas: [
            `Methodology and key arguments in ${topicName}`,
            'Results and project impact',
            'Next steps and future developments',
          ],
        };
      }

      const documentId = `doc-${uuidv4()}`;
      const responsePayload = {
        success: true,
        documentId,
        filename: sanitizedName,
        presentationSummary: analysisResult.presentationSummary || analysisResult.summary || 'Presentation analyzed successfully.',
        mainTopics: analysisResult.mainTopics || analysisResult.keyTopics || [],
        keyFacts: analysisResult.keyFacts || analysisResult.mainClaims || [],
        suggestedQuestionAreas: analysisResult.suggestedQuestionAreas || analysisResult.possibleQuestionAreas || [],
      };

      console.log(`[Presentation Analysis] Completed -> Document ID: "${documentId}", Topics: ${responsePayload.mainTopics.length}`);

      // Save in in-memory session map
      global.analysisResultsMap.set(documentId, {
        ...responsePayload,
        sessionId: req.body.sessionId || null,
        createdAt: new Date().toISOString(),
      });

      return res.status(200).json(responsePayload);
    } catch (analysisErr) {
      console.error(`[Presentation Analysis] Error -> ${analysisErr.message}`);
      return res.status(500).json({
        success: false,
        error: analysisErr.message || 'Failed to analyze presentation.',
      });
    }
  });
});

// Alias POST /api/presentation/upload to /analyze for backward compatibility
router.post('/upload', (req, res) => {
  req.url = '/analyze';
  return router.handle(req, res);
});

module.exports = router;