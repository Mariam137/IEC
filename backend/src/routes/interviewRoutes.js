const express = require('express');
const { getNextQuestion } = require('../services/interviewService');

const router = express.Router();

const MIN_ANSWER_WORDS = 3;
const MAX_ANSWER_CHARS = 2000;
const MAX_QUESTION_CHARS = 300;
const MAX_PREV_TURNS = 10;

/**
 * POST /api/interview/next-question
 * Body: { sessionId, scenario, targetRole, language, currentQuestion,
 *         latestAnswer, previousTurns: [{question, answer}] }
 */
router.post('/next-question', async (req, res) => {
  try {
    const body = req.body || {};
    const {
      scenario,
      targetRole,
      language,
      currentQuestion,
      latestAnswer,
      previousTurns,
    } = body;

    // --- Validation ---
    if (typeof currentQuestion !== 'string' || currentQuestion.trim() === '') {
      return res.status(400).json({
        success: false,
        code: 'INVALID_REQUEST',
        message: 'currentQuestion must be a non-empty string',
      });
    }
    if (typeof latestAnswer !== 'string' || latestAnswer.trim() === '') {
      return res.status(400).json({
        success: false,
        code: 'EMPTY_ANSWER',
        message: 'latestAnswer must be a non-empty string',
      });
    }
    if (previousTurns !== undefined && !Array.isArray(previousTurns)) {
      return res.status(400).json({
        success: false,
        code: 'INVALID_REQUEST',
        message: 'previousTurns must be an array',
      });
    }

    const trimmedAnswer = latestAnswer.trim();
    const wordCount = trimmedAnswer.split(/\s+/).filter(Boolean).length;
    if (wordCount < MIN_ANSWER_WORDS) {
      return res.status(400).json({
        success: false,
        code: 'ANSWER_TOO_SHORT',
        message: `Answer must contain at least ${MIN_ANSWER_WORDS} words`,
      });
    }

    // --- Normalize / bound the payload ---
    const context = {
      scenario: String(scenario || 'job_interview').slice(0, 100),
      targetRole: String(targetRole || '').slice(0, 200),
      language: String(language || 'english').slice(0, 50),
      currentQuestion: currentQuestion.trim().slice(0, MAX_QUESTION_CHARS),
      latestAnswer: trimmedAnswer.slice(0, MAX_ANSWER_CHARS),
      previousTurns: (previousTurns || [])
        .slice(-MAX_PREV_TURNS)
        .filter((t) => t && typeof t === 'object')
        .map((t) => ({
          question: String(t.question || '').slice(0, MAX_QUESTION_CHARS),
          answer: String(t.answer || '').slice(0, MAX_ANSWER_CHARS),
        })),
    };

    // --- Call Kimi ---
    const result = await getNextQuestion(context);

    return res.status(200).json({
      success: true,
      ...result,
    });
  } catch (error) {
    const statusByCode = {
      MISSING_API_KEY: 500,
      AUTH_ERROR: 502,
      RATE_LIMIT: 429,
      TIMEOUT: 504,
      NETWORK_ERROR: 502,
      UPSTREAM_ERROR: 502,
      INVALID_AI_JSON: 502,
      EMPTY_QUESTION: 502,
    };
    const status = statusByCode[error.code] || 500;
    console.error(`[interview] next-question failed (${error.code}): ${error.message}`);
    return res.status(status).json({
      success: false,
      code: error.code || 'INTERNAL_ERROR',
      message: error.message || 'Failed to generate the next question',
    });
  }
});

module.exports = router;
