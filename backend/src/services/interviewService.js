/**
 * StageLoop AI interviewer service.
 * Sends the user's recognized answer to Kimi K3 via OpenRouter and returns
 * one relevant follow-up question. The API key never leaves this process.
 */

const OPENROUTER_URL = 'https://openrouter.ai/api/v1/chat/completions';
const MODEL = 'moonshotai/kimi-k3';

// Reasonable input limits to keep prompts small and costs bounded
const MAX_ANSWER_CHARS = 2000;
const MAX_QUESTION_CHARS = 300;
const MAX_PREV_TURNS = 10;
const MAX_TURN_CHARS = 800;
const REQUEST_TIMEOUT_MS = 30000;

const SYSTEM_PROMPT = `You are StageLoop, an adaptive interview coach.

Your job is to understand the user's actual answer and ask exactly one relevant follow-up question.

Rules:
- Read the current question and latest answer carefully.
- Use previous interview turns for context.
- Identify the main topic, example, experience, decision, challenge, or result mentioned by the user.
- Ask a follow-up directly connected to something the user actually said.
- Never invent facts, qualifications, experiences, projects, or names.
- If the answer is vague, ask for one concrete example.
- If the answer describes a project, ask about the user's role, decisions, challenges, results, or lessons.
- If the answer describes a challenge, ask how they handled it.
- If the answer includes a result, ask how it was measured.
- Do not repeat previous questions.
- Do not ask a random generic question when the answer contains a usable topic.
- Ask only one question.
- Keep the question under 30 words.
- Keep feedback under 35 words.
- Return JSON only.`;

const RESPONSE_SCHEMA_HINT = `Return exactly this JSON shape:
{
  "understanding": "One-sentence summary of what the user said",
  "detectedTopics": ["topic 1", "topic 2"],
  "answerRelevant": true,
  "nextQuestion": "One relevant follow-up question",
  "briefFeedback": "One concise coaching observation",
  "shouldEnd": false
}`;

/**
 * Build the user prompt from the interview context.
 */
function buildUserPrompt({ scenario, targetRole, language, currentQuestion, latestAnswer, previousTurns }) {
  const history = (previousTurns || [])
    .slice(-MAX_PREV_TURNS)
    .map((t, i) => {
      const q = String(t.question || '').slice(0, MAX_QUESTION_CHARS);
      const a = String(t.answer || '').slice(0, MAX_TURN_CHARS);
      return `Turn ${i + 1}\nQ: ${q}\nA: ${a}`;
    })
    .join('\n\n');

  return `Scenario: ${scenario || 'job_interview'}
Target role: ${targetRole || 'not specified'}
Language: ${language || 'english'}

Previous turns:
${history || '(none)'}

Current question: ${String(currentQuestion).slice(0, MAX_QUESTION_CHARS)}

Latest answer: ${String(latestAnswer).slice(0, MAX_ANSWER_CHARS)}

${RESPONSE_SCHEMA_HINT}`;
}

/**
 * Extract and parse the JSON object from the model's reply text.
 */
function parseModelJson(content) {
  if (!content || typeof content !== 'string') return null;
  let text = content.trim();
  // Strip markdown code fences if present
  if (text.startsWith('```')) {
    text = text.replace(/^```(json)?\s*/i, '').replace(/```\s*$/, '').trim();
  }
  // Find the first { ... } block
  const start = text.indexOf('{');
  const end = text.lastIndexOf('}');
  if (start === -1 || end === -1 || end <= start) return null;
  try {
    return JSON.parse(text.slice(start, end + 1));
  } catch {
    return null;
  }
}

/**
 * Call Kimi K3 via OpenRouter with the interview context.
 * Returns the normalized AI response object.
 * Throws an Error with a `code` property for handled failure modes.
 */
async function getNextQuestion(context) {
  const apiKey = process.env.OPENROUTER_API_KEY;
  if (!apiKey) {
    const err = new Error('OPENROUTER_API_KEY is not configured on the server');
    err.code = 'MISSING_API_KEY';
    throw err;
  }

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), REQUEST_TIMEOUT_MS);

  let response;
  try {
    response = await fetch(OPENROUTER_URL, {
      method: 'POST',
      signal: controller.signal,
      headers: {
        'Authorization': `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
        'HTTP-Referer': 'https://stageloop.app',
        'X-Title': 'StageLoop',
      },
      body: JSON.stringify({
        model: MODEL,
        temperature: 0.3,
        max_tokens: 500,
        messages: [
          { role: 'system', content: SYSTEM_PROMPT },
          { role: 'user', content: buildUserPrompt(context) },
        ],
      }),
    });
  } catch (e) {
    clearTimeout(timeout);
    if (e.name === 'AbortError') {
      const err = new Error('AI request timed out');
      err.code = 'TIMEOUT';
      throw err;
    }
    const err = new Error(`AI request failed: ${e.message}`);
    err.code = 'NETWORK_ERROR';
    throw err;
  }
  clearTimeout(timeout);

  if (response.status === 401 || response.status === 403) {
    const err = new Error('OpenRouter authentication failed');
    err.code = 'AUTH_ERROR';
    throw err;
  }
  if (response.status === 429) {
    const err = new Error('OpenRouter rate limit exceeded');
    err.code = 'RATE_LIMIT';
    throw err;
  }
  if (!response.ok) {
    const err = new Error(`OpenRouter error (HTTP ${response.status})`);
    err.code = 'UPSTREAM_ERROR';
    throw err;
  }

  const data = await response.json();
  const content = data?.choices?.[0]?.message?.content;
  const parsed = parseModelJson(content);

  if (!parsed) {
    const err = new Error('AI returned invalid JSON');
    err.code = 'INVALID_AI_JSON';
    throw err;
  }

  const nextQuestion = typeof parsed.nextQuestion === 'string'
    ? parsed.nextQuestion.trim()
    : '';
  if (!nextQuestion) {
    const err = new Error('AI returned an empty follow-up question');
    err.code = 'EMPTY_QUESTION';
    throw err;
  }

  return {
    understanding: String(parsed.understanding || '').slice(0, 300),
    detectedTopics: Array.isArray(parsed.detectedTopics)
      ? parsed.detectedTopics.map(String).slice(0, 8)
      : [],
    answerRelevant: parsed.answerRelevant !== false,
    nextQuestion: nextQuestion.slice(0, 300),
    briefFeedback: String(parsed.briefFeedback || '').slice(0, 300),
    shouldEnd: parsed.shouldEnd === true,
  };
}

module.exports = { getNextQuestion };
